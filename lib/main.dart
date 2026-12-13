
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SunniNoorEKitab());
}

const Color emerald = Color(0xFF075B46);
const Color darkEmerald = Color(0xFF043D31);
const Color gold = Color(0xFFD6AD55);
const Color cream = Color(0xFFF8F5EC);

class Book {
  final String id;
  final String title;
  final String author;
  final String category;
  final String path;
  final int pageCount;

  Book({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    required this.path,
    required this.pageCount,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'category': category,
        'path': path,
        'pageCount': pageCount,
      };

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      author: json['author'] ?? '',
      category: json['category'] ?? 'অন্যান্য',
      path: json['path'] ?? '',
      pageCount: json['pageCount'] ?? 0,
    );
  }
}

class SunniNoorEKitab extends StatelessWidget {
  const SunniNoorEKitab({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'সুন্নি নূরে কিতাব',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: cream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: emerald,
          primary: emerald,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: emerald,
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: const LibraryHome(),
    );
  }
}

class LibraryHome extends StatefulWidget {
  const LibraryHome({super.key});

  @override
  State<LibraryHome> createState() => _LibraryHomeState();
}

class _LibraryHomeState extends State<LibraryHome> {
  final ImagePicker picker = ImagePicker();

  List<Book> books = [];
  Set<String> favorites = {};

  int selectedTab = 0;
  String searchText = '';
  bool loading = true;

  final List<String> categories = [
    'সব বই',
    'কুরআন',
    'হাদিস',
    'আকাইদ',
    'ফিকহ',
    'সীরাত',
    'ইতিহাস',
    'অন্যান্য',
  ];

  @override
  void initState() {
    super.initState();
    loadLibrary();
  }

  Future<Directory> getBookDirectory() async {
    final directory = await getApplicationDocumentsDirectory();
    final bookDirectory = Directory('${directory.path}/sunni_books');

    if (!await bookDirectory.exists()) {
      await bookDirectory.create(recursive: true);
    }

    return bookDirectory;
  }

  Future<void> loadLibrary() async {
    final prefs = await SharedPreferences.getInstance();

    final savedBooks = prefs.getString('sunni_books');
    final savedFavorites = prefs.getStringList('sunni_favorites') ?? [];

    if (savedBooks != null) {
      try {
        final List<dynamic> decoded = jsonDecode(savedBooks);
        books = decoded
            .map((item) => Book.fromJson(item))
            .where((book) => File(book.path).existsSync())
            .toList();
      } catch (_) {
        books = [];
      }
    }

    favorites = savedFavorites.toSet();

    if (mounted) {
      setState(() => loading = false);
    }
  }

  Future<void> saveLibrary() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      'sunni_books',
      jsonEncode(books.map((book) => book.toJson()).toList()),
    );

    await prefs.setStringList(
      'sunni_favorites',
      favorites.toList(),
    );
  }

  List<Book> get visibleBooks {
    return books.where((book) {
      final query = searchText.toLowerCase();

      return book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query) ||
          book.category.toLowerCase().contains(query);
    }).toList();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> addBookMenu() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'লাইব্রেরিতে বই যোগ করুন',
                style: TextStyle(
                  color: emerald,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: emerald,
                  child: Icon(
                    Icons.picture_as_pdf,
                    color: Colors.white,
                  ),
                ),
                title: const Text('PDF দিয়ে বই যোগ করুন'),
                subtitle: const Text('ফোনে থাকা PDF নির্বাচন করুন'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  uploadPdfBook();
                },
              ),
              const Divider(),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: gold,
                  child: Icon(
                    Icons.camera_alt,
                    color: darkEmerald,
                  ),
                ),
                title: const Text('ক্যামেরা দিয়ে বই স্ক্যান করুন'),
                subtitle: const Text('প্রতিটি পৃষ্ঠা ছবি তুলে PDF বানান'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  openScannerForm();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<Map<String, String>?> askBookDetails({
    required String heading,
    bool askPageCount = false,
  }) async {
    final titleController = TextEditingController();
    final authorController = TextEditingController();
    final countController = TextEditingController();

    String category = 'অন্যান্য';

    final result = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: cream,
              title: Text(
                heading,
                style: const TextStyle(color: emerald),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'বইয়ের নাম',
                        prefixIcon: Icon(Icons.menu_book),
                      ),
                    ),
                    TextField(
                      controller: authorController,
                      decoration: const InputDecoration(
                        labelText: 'লেখকের নাম',
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: category,
                      decoration: const InputDecoration(
                        labelText: 'বইয়ের বিভাগ',
                      ),
                      items: categories
                          .where((item) => item != 'সব বই')
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => category = value);
                        }
                      },
                    ),
                    if (askPageCount)
                      TextField(
                        controller: countController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'বইয়ের মোট পৃষ্ঠা',
                          prefixIcon: Icon(Icons.numbers),
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('বাতিল'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: emerald,
                  ),
                  onPressed: () {
                    final title = titleController.text.trim();
                    final author = authorController.text.trim();
                    final count = countController.text.trim();

                    if (title.isEmpty) return;

                    if (askPageCount &&
                        (int.tryParse(count) == null ||
                            int.parse(count) < 1)) {
                      return;
                    }

                    Navigator.pop(dialogContext, {
                      'title': title,
                      'author': author.isEmpty ? 'অজানা' : author,
                      'category': category,
                      'pageCount': count,
                    });
                  },
                  child: const Text('পরবর্তী'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    authorController.dispose();
    countController.dispose();

    return result;
  }

  Future<void> uploadPdfBook() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result == null || result.files.single.path == null) return;

    final details = await askBookDetails(
      heading: 'PDF বইয়ের তথ্য',
    );

    if (details == null) return;

    try {
      final source = File(result.files.single.path!);
      final directory = await getBookDirectory();

      final id = DateTime.now().microsecondsSinceEpoch.toString();
      final destination = File('${directory.path}/$id.pdf');

      await source.copy(destination.path);

      final book = Book(
        id: id,
        title: details['title']!,
        author: details['author']!,
        category: details['category']!,
        path: destination.path,
        pageCount: 0,
      );

      setState(() => books.insert(0, book));
      await saveLibrary();

      showMessage('PDF বই সফলভাবে যোগ হয়েছে।');
    } catch (e) {
      showMessage('বই যোগ করা যায়নি। আবার চেষ্টা করুন।');
    }
  }

  Future<void> openScannerForm() async {
    final details = await askBookDetails(
      heading: 'নতুন বইয়ের তথ্য',
      askPageCount: true,
    );

    if (details == null || !mounted) return;

    final expectedPages = int.parse(details['pageCount']!);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookScanner(
          title: details['title']!,
          author: details['author']!,
          category: details['category']!,
          expectedPages: expectedPages,
          onBookCreated: (book) async {
            setState(() => books.insert(0, book));
            await saveLibrary();
          },
        ),
      ),
    );
  }

  Future<void> toggleFavorite(Book book) async {
    setState(() {
      if (favorites.contains(book.id)) {
        favorites.remove(book.id);
      } else {
        favorites.add(book.id);
      }
    });

    await saveLibrary();
  }

  Future<void> deleteBook(Book book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('বই মুছে ফেলবেন?'),
        content: Text('“${book.title}” বইটি মুছে যাবে।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('না'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('হ্যাঁ, মুছুন'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final file = File(book.path);
      if (await file.exists()) await file.delete();

      setState(() {
        books.removeWhere((item) => item.id == book.id);
        favorites.remove(book.id);
      });

      await saveLibrary();
      showMessage('বই মুছে ফেলা হয়েছে।');
    } catch (_) {
      showMessage('বই মুছতে সমস্যা হয়েছে।');
    }
  }

  void openBook(Book book) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PdfReader(book: book),
      ),
    );
  }

  Widget bookCard(Book book) {
    final isFavorite = favorites.contains(book.id);

    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 6,
      ),
      color: Colors.white,
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: Container(
          width: 52,
          height: 62,
          decoration: BoxDecoration(
            color: emerald,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.menu_book,
            color: gold,
            size: 30,
          ),
        ),
        title: Text(
          book.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: darkEmerald,
          ),
        ),
        subtitle: Text(
          '${book.author}\n${book.category}',
          maxLines: 2,
        ),
        isThreeLine: true,
        onTap: () => openBook(book),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'favorite') toggleFavorite(book);
            if (value == 'delete') deleteBook(book);
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'favorite',
              child: Text(
                isFavorite ? 'পছন্দ থেকে সরান' : 'পছন্দের তালিকায় রাখুন',
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Text('বই মুছুন'),
            ),
          ],
          icon: const Icon(Icons.more_vert),
        ),
      ),
    );
  }

  Widget homePage() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 28, 18, 25),
          decoration: const BoxDecoration(
            color: emerald,
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(28),
            ),
          ),
          child: const Column(
            children: [
              Icon(
                Icons.menu_book_rounded,
                color: gold,
                size: 55,
              ),
              SizedBox(height: 10),
              Text(
                'সুন্নি নূরে কিতাব',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'ইসলামিক ডিজিটাল লাইব্রেরি',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(15),
          child: TextField(
            onChanged: (value) {
              setState(() => searchText = value);
            },
            decoration: InputDecoration(
              hintText: 'বই, লেখক বা বিভাগ খুঁজুন...',
              prefixIcon: const Icon(Icons.search, color: emerald),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'আমার লাইব্রেরি',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: emerald,
                  ),
                ),
              ),
              Text(
                '${books.length} টি বই',
                style: const TextStyle(color: emerald),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : visibleBooks.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.library_books_outlined,
                            color: gold,
                            size: 65,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'এখনো কোনো বই যোগ করা হয়নি',
                            style: TextStyle(color: darkEmerald),
                          ),
                          Text(
                            'নিচের + বোতামে চাপ দিয়ে বই যোগ করুন',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: visibleBooks.length,
                      itemBuilder: (context, index) {
                        return bookCard(visibleBooks[index]);
                      },
                    ),
        ),
      ],
    );
  }

  Widget favoritesPage() {
    final items = books
        .where((book) => favorites.contains(book.id))
        .toList();

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(18),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'আমার পছন্দের বই',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: emerald,
              ),
            ),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(child: Text('এখনো পছন্দের বই নেই'))
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (_, index) => bookCard(items[index]),
                ),
        ),
      ],
    );
  }

  Widget profilePage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircleAvatar(
            radius: 48,
            backgroundColor: emerald,
            child: Icon(
              Icons.person,
              size: 55,
              color: gold,
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'আমার প্রোফাইল',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: emerald,
            ),
          ),
          const SizedBox(height: 12),
          Text('লাইব্রেরিতে বই: ${books.length}'),
          Text('পছন্দের বই: ${favorites.length}'),
          const SizedBox(height: 22),
          const Text(
            'সুন্নি নূরে কিতাব',
            style: TextStyle(color: Colors.grey),
          ),
          const Text(
            'সংস্করণ ১.০.০',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      homePage(),
      favoritesPage(),
      profilePage(),
    ];

    return Scaffold(
      body: SafeArea(child: pages[selectedTab]),
      floatingActionButton: FloatingActionButton(
        backgroundColor: gold,
        foregroundColor: darkEmerald,
        onPressed: addBookMenu,
        child: const Icon(Icons.add, size: 30),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: gold.withValues(alpha: 0.25),
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          setState(() => selectedTab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'হোম',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'পছন্দ',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'প্রোফাইল',
          ),
        ],
      ),
    );
  }
}

// MULTI-PAGE BOOK SCANNER

class BookScanner extends StatefulWidget {
  final String title;
  final String author;
  final String category;
  final int expectedPages;
  final Future<void> Function(Book book) onBookCreated;

  const BookScanner({
    super.key,
    required this.title,
    required this.author,
    required this.category,
    required this.expectedPages,
    required this.onBookCreated,
  });

  @override
  State<BookScanner> createState() => _BookScannerState();
}

class _BookScannerState extends State<BookScanner> {
  final ImagePicker picker = ImagePicker();
  final List<XFile> scannedPages = [];

  bool creatingPdf = false;

  Future<void> capturePage() async {
    if (scannedPages.length >= widget.expectedPages) {
      showMessage('নির্ধারিত সব পৃষ্ঠা স্ক্যান করা হয়েছে।');
      return;
    }

    try {
      final photo = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
        maxWidth: 2200,
        maxHeight: 3000,
      );

      if (photo == null) return;

      setState(() => scannedPages.add(photo));
    } catch (_) {
      showMessage('ক্যামেরা চালু করা যায়নি।');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> removePage(int index) async {
    setState(() => scannedPages.removeAt(index));
  }

  Future<void> makePdf() async {
    if (scannedPages.length != widget.expectedPages) {
      showMessage(
        'মোট ${widget.expectedPages} পৃষ্ঠা স্ক্যান করতে হবে। '
        'এখন হয়েছে ${scannedPages.length} পৃষ্ঠা।',
      );
      return;
    }

    setState(() => creatingPdf = true);

    try {
      final document = pw.Document();

      for (final page in scannedPages) {
        final bytes = await File(page.path).readAsBytes();
        final image = pw.MemoryImage(bytes);

        document.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(15),
            build: (context) {
              return pw.Center(
                child: pw.Image(
                  image,
                  fit: pw.BoxFit.contain,
                ),
              );
            },
          ),
        );
      }

      final directory = await getApplicationDocumentsDirectory();
      final bookDirectory = Directory(
        '${directory.path}/sunni_books',
      );

      if (!await bookDirectory.exists()) {
        await bookDirectory.create(recursive: true);
      }

      final id = DateTime.now().microsecondsSinceEpoch.toString();
      final safeName = 'scanned_$id.pdf';
      final file = File('${bookDirectory.path}/$safeName');

      await file.writeAsBytes(await document.save());

      final book = Book(
        id: id,
        title: widget.title,
        author: widget.author,
        category: widget.category,
        path: file.path,
        pageCount: scannedPages.length,
      );

      await widget.onBookCreated(book);

      if (!mounted) return;

      showMessage('সম্পূর্ণ বই PDF হিসেবে তৈরি হয়েছে।');
      Navigator.pop(context);
    } catch (e) {
      showMessage('PDF তৈরি করা যায়নি। আবার চেষ্টা করুন।');
    } finally {
      if (mounted) {
        setState(() => creatingPdf = false);
      }
    }
  }

  Widget pageThumbnail(int index) {
    final page = scannedPages[index];

    return Card(
      key: ValueKey(page.path),
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 5,
      ),
      child: ListTile(
        leading: Image.file(
          File(page.path),
          width: 48,
          height: 60,
          fit: BoxFit.cover,
        ),
        title: Text('পৃষ্ঠা ${index + 1}'),
        subtitle: const Text('টেনে ধরে পৃষ্ঠার ক্রম পরিবর্তন করুন'),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          onPressed: () => removePage(index),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.expectedPages - scannedPages.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('বই স্ক্যান করুন'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: emerald,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'লেখক: ${widget.author}',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                Text(
                  'স্ক্যান হয়েছে: ${scannedPages.length} / '
                  '${widget.expectedPages} পৃষ্ঠা',
                  style: const TextStyle(
                    color: gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: scannedPages.length / widget.expectedPages,
                  backgroundColor: Colors.white24,
                  color: gold,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(height: 6),
                Text(
                  'বাকি আছে: $remaining পৃষ্ঠা',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: emerald,
                  padding: const EdgeInsets.all(15),
                ),
                onPressed: scannedPages.length >= widget.expectedPages
                    ? null
                    : capturePage,
                icon: const Icon(Icons.camera_alt),
                label: const Text('ক্যামেরা খুলে নতুন পৃষ্ঠা স্ক্যান করুন'),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(14),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'স্ক্যান করা পৃষ্ঠাগুলো',
                style: TextStyle(
                  color: emerald,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Expanded(
            child: scannedPages.isEmpty
                ? const Center(
                    child: Text('এখনো কোনো পৃষ্ঠা স্ক্যান করা হয়নি'),
                  )
                : ReorderableListView.builder(
                    itemCount: scannedPages.length,
                    onReorder: (oldIndex, newIndex) {
                      setState(() {
                        if (newIndex > oldIndex) newIndex--;

                        final page = scannedPages.removeAt(oldIndex);
                        scannedPages.insert(newIndex, page);
                      });
                    },
                    itemBuilder: (context, index) {
                      return pageThumbnail(index);
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: darkEmerald,
                  padding: const EdgeInsets.all(15),
                ),
                onPressed: creatingPdf ? null : makePdf,
                icon: creatingPdf
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf),
                label: Text(
                  creatingPdf ? 'PDF তৈরি হচ্ছে...' : 'সম্পূর্ণ বই তৈরি করুন',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// PDF BOOK READER

class PdfReader extends StatefulWidget {
  final Book book;

  const PdfReader({
    super.key,
    required this.book,
  });

  @override
  State<PdfReader> createState() => _PdfReaderState();
}

class _PdfReaderState extends State<PdfReader> {
  int currentPage = 0;
  int totalPages = 0;

  @override
  Widget build(BuildContext context) {
    final fileExists = File(widget.book.path).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.book.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: !fileExists
          ? const Center(child: Text('বইয়ের PDF ফাইল পাওয়া যায়নি।'))
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  color: darkEmerald,
                  child: Text(
                    'পৃষ্ঠা: ${totalPages == 0 ? currentPage + 1 : currentPage + 1} '
                    '/ ${totalPages == 0 ? "..." : totalPages}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                Expanded(
                  child: PDFView(
                    filePath: widget.book.path,
                    enableSwipe: true,
                    swipeHorizontal: false,
                    autoSpacing: true,
                    pageFling: true,
                    onRender: (pages) {
                      setState(() => totalPages = pages ?? 0);
                    },
                    onPageChanged: (page, total) {
                      setState(() {
                        currentPage = page ?? 0;
                        totalPages = total ?? totalPages;
                      });
                    },
                    onError: (error) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('PDF খোলা যায়নি।'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
