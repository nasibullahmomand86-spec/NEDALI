import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/services/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService profileService = ProfileService();

  final nameController = TextEditingController();
  final bioController = TextEditingController();

  bool loading = true;
  bool saving = false;
  bool initialized = false;

  String username = '';
  String phoneNumber = '';

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  Future<void> loadProfile() async {
    try {
      final snapshot = await profileService.getMyProfile();

      if (!mounted) return;

      if (snapshot.exists) {
        final data = snapshot.data()!;

        nameController.text = data['name']?.toString() ?? '';
        bioController.text = data['bio']?.toString() ?? '';
        username = data['username']?.toString() ?? '';
        phoneNumber = data['phoneNumber']?.toString() ?? '';
      } else {
        nameController.text = '';
        bioController.text = '';
      }

      initialized = true;
      setState(() => loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage('بارگذاری پروفایل ناموفق بود');
    }
  }

  Future<void> saveProfile() async {
    if (nameController.text.trim().isEmpty) {
      showMessage('نام خود را وارد کن');
      return;
    }

    setState(() => saving = true);

    try {
      await profileService.updateProfile(
        name: nameController.text,
        bio: bioController.text,
      );

      if (!mounted) return;

      setState(() => saving = false);
      showMessage('پروفایل با موفقیت ذخیره شد 🍒');
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      showMessage('ذخیره پروفایل ناموفق بود');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('پروفایل من'),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.cherry,
                    AppColors.royalPurple,
                  ],
                ),
              ),
              child: const CircleAvatar(
                radius: 58,
                backgroundColor: AppColors.surface,
                child: Icon(
                  Icons.person,
                  size: 65,
                  color: AppColors.pink,
                ),
              ),
            ),
            const SizedBox(height: 15),
            Text(
              username.isEmpty ? 'نام کاربری ثبت نشده' : '@$username',
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            if (phoneNumber.isNotEmpty)
              Text(
                phoneNumber,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 13,
                ),
              ),
            const SizedBox(height: 25),
            _ProfileField(
              label: 'نام نمایشی',
              controller: nameController,
              icon: Icons.person_outline,
            ),
            const SizedBox(height: 15),
            _ProfileField(
              label: 'درباره من',
              controller: bioController,
              icon: Icons.info_outline,
              maxLines: 3,
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: saving ? null : saveProfile,
                icon: saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  saving ? 'در حال ذخیره...' : 'ذخیره تغییرات',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.cherry,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 25),
            _ProfileOption(
              icon: Icons.lock_outline,
              title: 'حریم خصوصی و امنیت',
              onTap: () {},
            ),
            _ProfileOption(
              icon: Icons.language,
              title: 'زبان برنامه',
              onTap: () {},
            ),
            _ProfileOption(
              icon: Icons.notifications_outlined,
              title: 'اعلان‌ها',
              onTap: () {},
            ),
            _ProfileOption(
              icon: Icons.logout,
              title: 'خروج از حساب',
              onTap: logout,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final int maxLines;

  const _ProfileField({
    required this.label,
    required this.controller,
    required this.icon,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: AppColors.text),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.raspberry),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
        ),
      ),
    );
  }
}

class _ProfileOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ProfileOption({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.raspberry),
      title: Text(
        title,
        style: const TextStyle(color: AppColors.text),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        color: AppColors.secondaryText,
        size: 15,
      ),
    );
  }
}
