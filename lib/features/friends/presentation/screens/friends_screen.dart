import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/services/contact_service.dart';
import '../../data/services/user_search_service.dart';
import '../../../chat/data/services/conversation_service.dart';
import '../../../chat/presentation/screens/chat_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final TextEditingController searchController = TextEditingController();
  final UserSearchService searchService = UserSearchService();
  final ConversationService conversationService = ConversationService();
  final ContactService contactService = ContactService();

  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> contacts = [];

  bool loading = false;
  bool loadingContacts = false;
  bool showContacts = false;
  String? error;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> searchUsers(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        users = [];
        error = null;
        loading = false;
      });
      return;
    }

    setState(() {
      loading = true;
      error = null;
      showContacts = false;
    });

    try {
      final results = await searchService.searchUsers(query);

      if (!mounted) return;

      setState(() {
        users = results;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = 'جستجو ناموفق بود. دوباره تلاش کن.';
      });
    }
  }

  Future<void> loadContacts() async {
    setState(() {
      loadingContacts = true;
      showContacts = true;
      searchController.clear();
      users = [];
      error = null;
    });

    try {
      final result = await contactService.getPhoneContacts();

      if (!mounted) return;

      setState(() {
        contacts = result;
        loadingContacts = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loadingContacts = false;
        error = 'دسترسی به مخاطبین ناموفق بود.';
      });
    }
  }

  Future<void> openChat(Map<String, dynamic> user) async {
    try {
      final userId = user['uid']?.toString() ?? '';

      if (userId.isEmpty) {
        throw Exception('شناسه کاربر معتبر نیست');
      }

      final conversationId =
          await conversationService.createPrivateConversation(userId);

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            conversationId: conversationId,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('شروع گفتگو ناموفق بود')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'مخاطبین NEDALI',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: loadingContacts ? null : loadContacts,
            icon: const Icon(
              Icons.contacts_outlined,
              color: AppColors.raspberry,
            ),
            tooltip: 'مخاطبین تلفن',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              onChanged: searchUsers,
              style: const TextStyle(color: AppColors.text),
              decoration: InputDecoration(
                hintText: 'جستجوی نام کاربری...',
                hintStyle: const TextStyle(
                  color: AppColors.secondaryText,
                ),
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: const BorderSide(
                    color: AppColors.border,
                  ),
                ),
              ),
            ),
          ),
          if (!showContacts && searchController.text.trim().isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: loadingContacts ? null : loadContacts,
                  icon: const Icon(Icons.phone_android),
                  label: const Text('نمایش مخاطبین تلفن'),
                ),
              ),
            ),
          Expanded(
            child: showContacts
                ? _buildPhoneContacts()
                : searchController.text.trim().isEmpty
                    ? _buildRecentContacts(currentUserId)
                    : _buildSearchResults(),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneContacts() {
    if (loadingContacts) {
      return const Center(child: CircularProgressIndicator());
    }

    if (error != null) {
      return Center(
        child: Text(
          error!,
          style: const TextStyle(color: AppColors.error),
        ),
      );
    }

    if (contacts.isEmpty) {
      return const Center(
        child: Text(
          'مخاطبی در تلفن پیدا نشد.',
          style: TextStyle(color: AppColors.secondaryText),
        ),
      );
    }

    return ListView.builder(
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        final numbers =
            List<String>.from(contact['phoneNumbers'] ?? []);

        return ListTile(
          leading: const CircleAvatar(
            backgroundColor: AppColors.royalPurple,
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: Text(
            contact['name']?.toString() ?? 'بدون نام',
            style: const TextStyle(color: AppColors.text),
          ),
          subtitle: Text(
            numbers.join('\n'),
            style: const TextStyle(color: AppColors.secondaryText),
          ),
        );
      },
    );
  }

  Widget _buildRecentContacts(String? currentUserId) {
    if (currentUserId == null) {
      return const Center(
        child: Text(
          'ابتدا وارد حساب شو',
          style: TextStyle(color: AppColors.secondaryText),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('conversations')
          .where('participantIds', arrayContains: currentUserId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'بارگذاری گفتگوها ناموفق بود',
              style: TextStyle(color: AppColors.secondaryText),
            ),
          );
        }

        final conversations = snapshot.data?.docs ?? [];

        if (conversations.isEmpty) {
          return const Center(
            child: Text(
              'هنوز گفتگویی نداری.\nبرای شروع، نام کاربری شخص موردنظر را جستجو کن.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryText),
            ),
          );
        }

        return ListView.builder(
          itemCount: conversations.length,
          itemBuilder: (context, index) {
            final conversation = conversations[index].data();
            final participants =
                List<String>.from(conversation['participantIds'] ?? []);

            final otherId = participants.firstWhere(
              (id) => id != currentUserId,
              orElse: () => '',
            );

            if (otherId.isEmpty) {
              return const SizedBox.shrink();
            }

            return FutureBuilder<
                DocumentSnapshot<Map<String, dynamic>>>(
              future: FirebaseFirestore.instance
                  .collection('users')
                  .doc(otherId)
                  .get(),
              builder: (context, userSnapshot) {
                final profile = userSnapshot.data?.data();

                final name =
                    profile?['name']?.toString() ?? 'کاربر NEDALI';
                final username =
                    profile?['username']?.toString() ?? '';

                return ListTile(
                  onTap: () => openChat({'uid': otherId}),
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.royalPurple,
                    child: Icon(Icons.person, color: Colors.white),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(color: AppColors.text),
                  ),
                  subtitle: Text(
                    username,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chat_bubble_outline,
                    color: AppColors.raspberry,
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildSearchResults() {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (error != null) {
      return Center(
        child: Text(
          error!,
          style: const TextStyle(color: AppColors.error),
        ),
      );
    }

    if (users.isEmpty) {
      return const Center(
        child: Text(
          'کاربری پیدا نشد',
          style: TextStyle(color: AppColors.secondaryText),
        ),
      );
    }

    return ListView.builder(
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index];

        return ListTile(
          onTap: () => openChat(user),
          leading: const CircleAvatar(
            backgroundColor: AppColors.royalPurple,
            child: Icon(Icons.person, color: Colors.white),
          ),
          title: Text(
            user['name']?.toString() ?? 'کاربر NEDALI',
            style: const TextStyle(color: AppColors.text),
          ),
          subtitle: Text(
            '@${(user['username'] ?? '').toString().replaceFirst('@', '')}',
            style: const TextStyle(
              color: AppColors.secondaryText,
            ),
          ),
          trailing: const Icon(
            Icons.message_rounded,
            color: AppColors.raspberry,
          ),
        );
      },
    );
  }
}
