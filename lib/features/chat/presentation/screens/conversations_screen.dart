import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'chat_screen.dart';

class ConversationsScreen extends StatelessWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(
        child: Text(
          'ابتدا وارد حساب شو',
          style: TextStyle(color: AppColors.text),
        ),
      );
    }

    final stream = FirebaseFirestore.instance
        .collection('conversations')
        .where('participantIds', arrayContains: user.uid)
        .snapshots();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'پیام‌های من',
          style: TextStyle(color: AppColors.text),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'خطا در دریافت گفتگوها',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final conversations = snapshot.data!.docs;

          if (conversations.isEmpty) {
            return const Center(
              child: Text(
                'هنوز گفتگویی نداری 🍒',
                style: TextStyle(color: AppColors.secondaryText),
              ),
            );
          }

          return ListView.builder(
            itemCount: conversations.length,
            itemBuilder: (context, index) {
              final conversation = conversations[index];
              final data = conversation.data();

              final participants =
                  List<String>.from(data['participantIds'] ?? []);

              final otherUserId = participants.firstWhere(
                (id) => id != user.uid,
                orElse: () => '',
              );

              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.royalPurple,
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                  ),
                ),
                title: Text(
                  otherUserId.isEmpty
                      ? 'گفتگو'
                      : 'کاربر ${otherUserId.substring(0, otherUserId.length > 6 ? 6 : otherUserId.length)}',
                  style: const TextStyle(color: AppColors.text),
                ),
                subtitle: Text(
                  data['lastMessage']?.toString().isNotEmpty == true
                      ? data['lastMessage'].toString()
                      : 'گفتگوی تازه',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                  ),
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  color: AppColors.raspberry,
                  size: 16,
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(
                        conversationId: conversation.id,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
