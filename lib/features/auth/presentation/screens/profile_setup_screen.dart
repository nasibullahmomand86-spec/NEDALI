import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../profile/data/services/profile_service.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final nameController = TextEditingController();
  final usernameController = TextEditingController();
  final profileService = ProfileService();

  bool loading = false;

  @override
  void dispose() {
    nameController.dispose();
    usernameController.dispose();
    super.dispose();
  }

  Future<void> saveProfile() async {
    final name = nameController.text.trim();
    final username = usernameController.text
        .trim()
        .toLowerCase()
        .replaceAll('@', '');

    if (name.isEmpty || username.isEmpty) {
      showMessage('نام و نام کاربری را وارد کن');
      return;
    }

    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(username)) {
      showMessage(
        'نام کاربری باید ۳ تا ۲۰ حرف انگلیسی، عدد یا _ باشد',
      );
      return;
    }

    setState(() => loading = true);

    try {
      await profileService.createProfile(
        name: name,
        username: username,
      );

      // AuthGate پس از ثبت پروفایل، خودکار صفحه خانه را باز می‌کند.
    } catch (e) {
      if (!mounted) return;

      final message = e.toString().contains(
        'این نام کاربری قبلاً گرفته شده است',
      )
          ? 'این نام کاربری قبلاً گرفته شده است'
          : 'ثبت پروفایل ناموفق بود. دوباره تلاش کن.';

      showMessage(message);
      setState(() => loading = false);
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.person_add_alt_1,
                  color: AppColors.raspberry,
                  size: 70,
                ),
                const SizedBox(height: 20),
                const Text(
                  'به NEDALI خوش آمدی 🍒',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'برای ساخت حساب، اطلاعات پروفایلت را وارد کن.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 30),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: AppColors.text),
                  decoration: const InputDecoration(
                    labelText: 'نام نمایشی',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: usernameController,
                  style: const TextStyle(color: AppColors.text),
                  decoration: const InputDecoration(
                    labelText: 'نام کاربری انگلیسی',
                    prefixText: '@',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 53,
                  child: ElevatedButton(
                    onPressed: loading ? null : saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.cherry,
                      foregroundColor: Colors.white,
                    ),
                    child: loading
                        ? const CircularProgressIndicator(
                            color: Colors.white,
                          )
                        : const Text('ساخت حساب'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
