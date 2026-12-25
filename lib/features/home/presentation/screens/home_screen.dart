
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../friends/presentation/screens/friends_screen.dart';
import '../../../chat/presentation/screens/conversations_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../stories/presentation/screens/stories_screen.dart';
import '../../../calls/presentation/widgets/incoming_call_listener.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  late final List<Widget> pages = [
    HomeTab(onOpenStories: _openStories),
    const FriendsScreen(),
    const ConversationsScreen(),
    const ProfileScreen(),
  ];

  void _openStories() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const StoriesScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IncomingCallListener(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: IndexedStack(
            index: selectedIndex,
            children: pages,
          ),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(
              top: BorderSide(color: AppColors.border),
            ),
          ),
          child: BottomNavigationBar(
            currentIndex: selectedIndex,
            onTap: (index) {
              setState(() {
                selectedIndex = index;
              });
            },
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.transparent,
            selectedItemColor: AppColors.raspberry,
            unselectedItemColor: AppColors.secondaryText,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.home_rounded),
                label: 'خانه',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.people_alt_rounded),
                label: 'مخاطبین',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble_rounded),
                label: 'پیام‌ها',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.person_rounded),
                label: 'پروفایل',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  final VoidCallback onOpenStories;

  const HomeTab({
    super.key,
    required this.onOpenStories,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Text(
                'NEDALI',
                style: TextStyle(
                  color: AppColors.raspberry,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {},
                icon: const Icon(
                  Icons.search,
                  color: AppColors.text,
                  size: 27,
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(
                  Icons.notifications_none,
                  color: AppColors.text,
                  size: 27,
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 110,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                AppColors.cherryDark,
                AppColors.royalPurple,
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: const Center(
            child: Text(
              'به دنیای NEDALI خوش آمدی 🍒',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              'استوری‌ها',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        SizedBox(
          height: 105,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            children: [
              StoryItem(
                title: 'استوری من',
                icon: Icons.add,
                onTap: onOpenStories,
              ),
              StoryItem(
                title: 'دوستان',
                icon: Icons.person,
                onTap: onOpenStories,
              ),
              StoryItem(
                title: 'جدیدها',
                icon: Icons.auto_awesome,
                onTap: onOpenStories,
              ),
              StoryItem(
                title: 'آنلاین‌ها',
                icon: Icons.circle,
                onTap: onOpenStories,
              ),
            ],
          ),
        ),
        const Expanded(
          child: Center(
            child: Text(
              'به‌زودی پیام‌ها و به‌روزرسانی‌های دوستانت اینجا نمایش داده می‌شود.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.secondaryText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class StoryItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const StoryItem({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7),
        child: Column(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [
                    AppColors.cherry,
                    AppColors.royalPurple,
                  ],
                ),
                border: Border.all(
                  color: AppColors.pink,
                  width: 2,
                ),
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 27,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
