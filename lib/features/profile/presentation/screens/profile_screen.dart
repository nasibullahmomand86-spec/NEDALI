import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final nameController = TextEditingController(text: 'کاربر NEDALI');
  final bioController = TextEditingController(text: 'ارتباط بدون مرز 🍒');

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                  colors: [AppColors.cherry, AppColors.royalPurple],
                ),
              ),
              child: const CircleAvatar(
                radius: 58,
                backgroundColor: AppColors.surface,
                child: Icon(Icons.person, size: 65, color: AppColors.pink),
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              '@nedali_user',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 25),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: const [
                _StatItem(number: '0', label: 'دنبال‌کننده'),
                _StatItem(number: '0', label: 'دنبال‌شونده'),
                _StatItem(number: '0', label: 'استوری'),
              ],
            ),
            const SizedBox(height: 30),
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
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('ذخیره پروفایل بعد از اتصال دیتابیس فعال می‌شود')),
                  );
                },
                icon: const Icon(Icons.save_outlined),
                label: const Text('ذخیره تغییرات'),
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
            ),
            _ProfileOption(
              icon: Icons.language,
              title: 'زبان برنامه',
            ),
            _ProfileOption(
              icon: Icons.notifications_outlined,
              title: 'اعلان‌ها',
            ),
            _ProfileOption(
              icon: Icons.logout,
              title: 'خروج از حساب',
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String number;
  final String label;

  const _StatItem({required this.number, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          number,
          style: const TextStyle(
            color: AppColors.raspberry,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.secondaryText,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _ProfileField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final IconData icon;

  const _ProfileField({
    required this.label,
    required this.controller,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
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

  const _ProfileOption({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return ListTile(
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
      onTap: () {},
    );
  }
}
