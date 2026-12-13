
import 'package:flutter/material.dart';

const Color settingsEmerald = Color(0xFF075B46);
const Color settingsGold = Color(0xFFD6AD55);

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String userName = 'আমার প্রোফাইল';
  String bio = 'ইসলামিক বই পড়তে ভালোবাসি';
  String language = 'বাংলা';
  String themeMode = 'Light';
  Color appColor = settingsEmerald;

  int followers = 0;
  int following = 0;
  int uploadedBooks = 0;

  final TextEditingController searchController =
      TextEditingController();

  final List<String> languages = [
    'বাংলা',
    'English',
    'العربية',
  ];

  final List<Color> colors = [
    settingsEmerald,
    Colors.blue,
    Colors.purple,
    Colors.deepOrange,
    Colors.teal,
    Colors.pink,
    settingsGold,
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void editProfile() {
    final nameController =
        TextEditingController(text: userName);
    final bioController =
        TextEditingController(text: bio);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('প্রোফাইল পরিবর্তন'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'আপনার নাম',
              ),
            ),
            TextField(
              controller: bioController,
              decoration: const InputDecoration(
                labelText: 'পরিচিতি',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () {
              setState(() {
                userName = nameController.text.trim();
                bio = bioController.text.trim();
              });
              Navigator.pop(dialogContext);
            },
            child: const Text('সংরক্ষণ'),
          ),
        ],
      ),
    ).then((_) {
      nameController.dispose();
      bioController.dispose();
    });
  }

  Widget profileStat(String number, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            number,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 22,
        bottom: 10,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: appColor,
          ),
        ),
      ),
    );
  }

  Widget settingTile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
  }) {
    return Card(
      color: Theme.of(context).cardColor,
      child: ListTile(
        leading: Icon(icon, color: appColor),
        title: Text(title),
        subtitle: subtitle == null
            ? null
            : Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  void changeLanguage() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: languages.map((item) {
            return RadioListTile<String>(
              title: Text(item),
              value: item,
              groupValue: language,
              onChanged: (value) {
                setState(() => language = value!);
                Navigator.pop(context);
                showMessage('ভাষা নির্বাচন করা হয়েছে');
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void changeTheme() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in [
              'Light',
              'Dark',
              'System Default',
            ])
              ListTile(
                leading: const Icon(Icons.dark_mode),
                title: Text(item),
                trailing: themeMode == item
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  setState(() => themeMode = item);
                  Navigator.pop(context);
                  showMessage('$item নির্বাচন করা হয়েছে');
                },
              ),
          ],
        ),
      ),
    );
  }

  void changeColor() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            children: colors.map((color) {
              return GestureDetector(
                onTap: () {
                  setState(() => appColor = color);
                  Navigator.pop(context);
                },
                child: CircleAvatar(
                  radius: 25,
                  backgroundColor: color,
                  child: appColor == color
                      ? const Icon(
                          Icons.check,
                          color: Colors.white,
                        )
                      : null,
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void searchProfile() {
    final query = searchController.text.trim();

    if (query.isEmpty) {
      showMessage('প্রোফাইলের নাম লিখুন');
      return;
    }

    showMessage(
      'অনলাইন প্রোফাইল খুঁজতে ডেটাবেস সংযুক্ত করতে হবে।',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = themeMode == 'Dark';

    return Theme(
      data: Theme.of(context).copyWith(
        brightness: isDark
            ? Brightness.dark
            : Brightness.light,
        colorScheme: Theme.of(context).colorScheme.copyWith(
          primary: appColor,
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('প্রোফাইল ও সেটিংস'),
          backgroundColor: appColor,
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            sectionTitle('আমার প্রোফাইল'),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 42,
                      backgroundColor: appColor,
                      child: const Icon(
                        Icons.person,
                        size: 48,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      userName,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(bio),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        profileStat(
                          '$uploadedBooks',
                          'আপলোড করা বই',
                        ),
                        profileStat(
                          '$followers',
                          'ফলোয়ার',
                        ),
                        profileStat(
                          '$following',
                          'ফলো করছি',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: editProfile,
                      icon: const Icon(Icons.edit),
                      label: const Text('প্রোফাইল এডিট'),
                    ),
                  ],
                ),
              ),
            ),

            sectionTitle('প্রোফাইল খুঁজুন'),

            TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'নাম লিখে প্রোফাইল খুঁজুন',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: searchProfile,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onSubmitted: (_) => searchProfile(),
            ),

            sectionTitle('অ্যাকাউন্ট'),

            settingTile(
              icon: Icons.login,
              title: 'লগইন / সাইন আপ',
              subtitle: 'Google ও ইমেইল লগইন',
              onTap: () {
                showMessage(
                  'লগইন চালু করতে Firebase সংযুক্ত করতে হবে।',
                );
              },
            ),

            settingTile(
              icon: Icons.menu_book,
              title: 'আমার আপলোড করা বই',
              subtitle: '$uploadedBooks টি বই',
              onTap: () {
                showMessage(
                  'বইয়ের তালিকা মূল লাইব্রেরির সঙ্গে যুক্ত করতে হবে।',
                );
              },
            ),

            sectionTitle('অ্যাপ কাস্টমাইজ'),

            settingTile(
              icon: Icons.language,
              title: 'অ্যাপের ভাষা',
              subtitle: language,
              onTap: changeLanguage,
            ),

            settingTile(
              icon: Icons.dark_mode,
              title: 'অ্যাপের থিম',
              subtitle: themeMode,
              onTap: changeTheme,
            ),

            settingTile(
              icon: Icons.palette,
              title: 'অ্যাপের রং',
              subtitle: 'নিজের পছন্দমতো রং নির্বাচন করুন',
              onTap: changeColor,
            ),

            sectionTitle('অন্যান্য সেটিংস'),

            settingTile(
              icon: Icons.notifications,
              title: 'নোটিফিকেশন',
              onTap: () {
                showMessage('নোটিফিকেশন সেটিংস পরে যুক্ত হবে।');
              },
            ),

            settingTile(
              icon: Icons.privacy_tip,
              title: 'গোপনীয়তা',
              onTap: () {
                showMessage('গোপনীয়তা সেটিংস পরে যুক্ত হবে।');
              },
            ),

            settingTile(
              icon: Icons.help,
              title: 'সাহায্য ও যোগাযোগ',
              onTap: () {
                showMessage('যোগাযোগ ব্যবস্থা পরে যুক্ত হবে।');
              },
            ),

            settingTile(
              icon: Icons.info,
              title: 'অ্যাপ সম্পর্কে',
              subtitle: 'সুন্নি নূরে কিতাব',
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'সুন্নি নূরে কিতাব',
                  applicationVersion: '1.0.0',
                );
              },
            ),

            const SizedBox(height: 25),
            const Center(
              child: Text(
                'সুন্নি নূরে কিতাব',
                style: TextStyle(
                  color: settingsGold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
