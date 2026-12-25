
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../friends/data/services/user_search_service.dart';
import '../../data/services/conversation_service.dart';
import 'chat_screen.dart';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() =>
      _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  final UserSearchService _userSearch = UserSearchService();
  final ConversationService _conversationService =
      ConversationService();

  Future<void> _createGroup() async {
    final nameController = TextEditingController();
    final searchController = TextEditingController();

    List<Map<String, dynamic>> results = [];
    final Map<String, Map<String, dynamic>> selectedUsers = {};

    bool searching = false;
    bool creating = false;
    String? errorMessage;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> searchUsers() async {
              final query = searchController.text.trim();

              if (query.isEmpty) return;

              setDialogState(() {
                searching = true;
                errorMessage = null;
              });

              try {
                final found = await _userSearch.searchUsers(query);

                setDialogState(() {
                  results = found;
                  searching = false;
                });
              } catch (e) {
                setDialogState(() {
                  searching = false;
                  errorMessage = 'جست‌وجوی کاربران ناموفق بود';
                });
              }
            }

            Future<void> createGroup() async {
              if (nameController.text.trim().length < 2) {
                setDialogState(() {
                  errorMessage = 'نام گروه را وارد کن';
                });
                return;
              }

              if (selectedUsers.isEmpty) {
                setDialogState(() {
                  errorMessage = 'حداقل یک عضو انتخاب کن';
                });
                return;
              }

              setDialogState(() {
                creating = true;
                errorMessage = null;
              });

              try {
                final id = await _conversationService
                    .createGroupConversation(
                  name: nameController.text,
                  memberIds: selectedUsers.keys.toList(),
                );

                if (!mounted) return;

                Navigator.pop(dialogContext);

                Navigator.push(
                  this.context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(
                      conversationId: id,
                    ),
                  ),
                );
              } catch (e) {
                setDialogState(() {
                  creating = false;
                  errorMessage = 'ساخت گروه ناموفق بود: $e';
                });
              }
            }

            return AlertDialog(
              backgroundColor: AppColors.surface,
              title: const Text(
                'ساخت گروه جدید',
                style: TextStyle(color: AppColors.text),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: nameController,
                        style: const TextStyle(
                          color: AppColors.text,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'نام گروه',
                          labelStyle: TextStyle(
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: searchController,
                              style: const TextStyle(
                                color: AppColors.text,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'جست‌وجوی نام کاربری',
                                hintStyle: TextStyle(
                                  color: AppColors.secondaryText,
                                ),
                              ),
                              onSubmitted: (_) => searchUsers(),
                            ),
                          ),
                          IconButton(
                            onPressed: searching ? null : searchUsers,
                            icon: const Icon(
                              Icons.search,
                              color: AppColors.raspberry,
                            ),
                          ),
                        ],
                      ),
                      if (searching)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(),
                        ),
                      if (results.isNotEmpty)
                        ...results.map((user) {
                          final uid = user['uid']?.toString() ?? '';
                          final isSelected =
                              selectedUsers.containsKey(uid);

                          return CheckboxListTile(
                            value: isSelected,
                            activeColor: AppColors.cherry,
                            title: Text(
                              user['name']?.toString() ?? 'کاربر',
                              style: const TextStyle(
                                color: AppColors.text,
                              ),
                            ),
                            subtitle: Text(
                              '@${user['username'] ?? ''}',
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                              ),
                            ),
                            onChanged: (value) {
                              setDialogState(() {
                                if (value == true && uid.isNotEmpty) {
                                  selectedUsers[uid] = user;
                                } else {
                                  selectedUsers.remove(uid);
                                }
                              });
                            },
                          );
                        }),
                      if (selectedUsers.isNotEmpty) ...[
                        const Divider(color: AppColors.border),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'اعضای انتخاب‌شده: ${selectedUsers.length}',
                            style: const TextStyle(
                              color: AppColors.raspberry,
                            ),
                          ),
                        ),
                      ],
                      if (errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            errorMessage!,
                            style: const TextStyle(
                              color: AppColors.error,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: creating
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('لغو'),
                ),
                ElevatedButton(
                  onPressed: creating ? null : createGroup,
                  child: creating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('ساخت گروه'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    searchController.dispose();
  }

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
        actions: [
          IconButton(
            tooltip: 'ساخت گروه',
            onPressed: _createGroup,
            icon: const Icon(
              Icons.group_add,
              color: AppColors.raspberry,
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'خطا در دریافت گفتگوها',
                style: TextStyle(
                  color: AppColors.secondaryText,
                ),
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
                style: TextStyle(
                  color: AppColors.secondaryText,
                ),
              ),
            );
          }

          return ListView.builder(
            itemCount: conversations.length,
            itemBuilder: (context, index) {
              final conversation = conversations[index];
              final data = conversation.data();

              final isGroup = data['type'] == 'group';

              final participants =
                  List<String>.from(data['participantIds'] ?? []);

              final otherUserId = participants.firstWhere(
                (id) => id != user.uid,
                orElse: () => '',
              );

              final title = isGroup
                  ? (data['name']?.toString() ?? 'گروه')
                  : otherUserId.isEmpty
                      ? 'گفتگو'
                      : 'کاربر ${otherUserId.substring(0, otherUserId.length > 6 ? 6 : otherUserId.length)}';

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.royalPurple,
                  child: Icon(
                    isGroup ? Icons.groups : Icons.person,
                    color: Colors.white,
                  ),
                ),
                title: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.text,
                  ),
                ),
                subtitle: Text(
                  data['lastMessage']?.toString().isNotEmpty == true
                      ? data['lastMessage'].toString()
                      : isGroup
                          ? 'گروه تازه'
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
