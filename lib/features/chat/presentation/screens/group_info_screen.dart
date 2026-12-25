
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../friends/data/services/user_search_service.dart';
import '../../data/services/group_service.dart';

class GroupInfoScreen extends StatefulWidget {
  final String groupId;

  const GroupInfoScreen({
    super.key,
    required this.groupId,
  });

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  final GroupService _groupService = GroupService();
  final UserSearchService _searchService = UserSearchService();

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  DocumentReference<Map<String, dynamic>> get _groupRef =>
      FirebaseFirestore.instance
          .collection('conversations')
          .doc(widget.groupId);

  void _message(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _renameGroup(String currentName) async {
    final controller = TextEditingController(text: currentName);

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'تغییر نام گروه',
          style: TextStyle(color: AppColors.text),
        ),
        content: TextField(
          controller: controller,
          maxLength: 40,
          style: const TextStyle(color: AppColors.text),
          decoration: const InputDecoration(
            hintText: 'نام جدید گروه',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('لغو'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext, controller.text.trim());
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (name == null || name.isEmpty) return;

    try {
      await _groupService.renameGroup(
        groupId: widget.groupId,
        newName: name,
      );
      _message('نام گروه تغییر کرد');
    } catch (e) {
      _message('تغییر نام ناموفق بود: $e');
    }
  }

  Future<void> _addMember() async {
    final controller = TextEditingController();
    List<Map<String, dynamic>> results = [];
    bool loading = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> search() async {
            if (controller.text.trim().isEmpty) return;

            setDialogState(() => loading = true);

            try {
              final found = await _searchService.searchUsers(
                controller.text,
              );

              final group = await _groupRef.get();
              final members = List<String>.from(
                group.data()?['participantIds'] ?? [],
              );

              setDialogState(() {
                results = found
                    .where((user) =>
                        !members.contains(user['uid']))
                    .toList();
                loading = false;
              });
            } catch (e) {
              setDialogState(() => loading = false);
            }
          }

          return AlertDialog(
            backgroundColor: AppColors.surface,
            title: const Text(
              'افزودن عضو',
              style: TextStyle(color: AppColors.text),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    style: const TextStyle(color: AppColors.text),
                    decoration: const InputDecoration(
                      hintText: 'نام کاربری',
                    ),
                    onSubmitted: (_) => search(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: loading ? null : search,
                      icon: const Icon(Icons.search),
                      label: const Text('جست‌وجو'),
                    ),
                  ),
                  if (loading)
                    const CircularProgressIndicator(),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: results.map((user) {
                        return ListTile(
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
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.person_add,
                              color: AppColors.raspberry,
                            ),
                            onPressed: () async {
                              try {
                                await _groupService.addMembers(
                                  groupId: widget.groupId,
                                  memberIds: [
                                    user['uid'].toString(),
                                  ],
                                );

                                if (dialogContext.mounted) {
                                  Navigator.pop(dialogContext);
                                }

                                _message('عضو به گروه اضافه شد');
                              } catch (e) {
                                _message('افزودن عضو ناموفق بود: $e');
                              }
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('بستن'),
              ),
            ],
          );
        },
      ),
    );

    controller.dispose();
  }

  Future<void> _confirmRemove(String memberId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'حذف عضو',
          style: TextStyle(color: AppColors.text),
        ),
        content: const Text(
          'آیا این عضو از گروه حذف شود؟',
          style: TextStyle(color: AppColors.text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('لغو'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _groupService.removeMember(
        groupId: widget.groupId,
        memberId: memberId,
      );
      _message('عضو حذف شد');
    } catch (e) {
      _message('حذف عضو ناموفق بود: $e');
    }
  }

  Future<void> _promoteAdmin(String memberId) async {
    try {
      await _groupService.promoteAdmin(
        groupId: widget.groupId,
        memberId: memberId,
      );
      _message('این عضو مدیر گروه شد');
    } catch (e) {
      _message('تعیین مدیر ناموفق بود: $e');
    }
  }

  Future<void> _leaveGroup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'خروج از گروه',
          style: TextStyle(color: AppColors.text),
        ),
        content: const Text(
          'آیا می‌خواهی از این گروه خارج شوی؟',
          style: TextStyle(color: AppColors.text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('لغو'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _groupService.leaveGroup(widget.groupId);

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      _message('خروج ناموفق بود: $e');
    }
  }

  Widget _memberTile({
    required String memberId,
    required bool isAdmin,
    required bool canManage,
  }) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(memberId)
          .get(),
      builder: (context, snapshot) {
        final profile = snapshot.data?.data();
        final name = profile?['name']?.toString() ?? 'کاربر';
        final username =
            profile?['username']?.toString() ?? '';

        return ListTile(
          leading: const CircleAvatar(
            backgroundColor: AppColors.royalPurple,
            child: Icon(
              Icons.person,
              color: Colors.white,
            ),
          ),
          title: Text(
            name,
            style: const TextStyle(color: AppColors.text),
          ),
          subtitle: Text(
            isAdmin ? 'مدیر گروه' : '@$username',
            style: const TextStyle(
              color: AppColors.secondaryText,
            ),
          ),
          trailing: canManage && memberId != _uid
              ? PopupMenuButton<String>(
                  icon: const Icon(
                    Icons.more_vert,
                    color: AppColors.raspberry,
                  ),
                  onSelected: (value) {
                    if (value == 'admin') {
                      _promoteAdmin(memberId);
                    } else if (value == 'remove') {
                      _confirmRemove(memberId);
                    }
                  },
                  itemBuilder: (_) => [
                    if (!isAdmin)
                      const PopupMenuItem(
                        value: 'admin',
                        child: Text('تعیین به‌عنوان مدیر'),
                      ),
                    const PopupMenuItem(
                      value: 'remove',
                      child: Text('حذف از گروه'),
                    ),
                  ],
                )
              : isAdmin
                  ? const Icon(
                      Icons.verified,
                      color: AppColors.raspberry,
                    )
                  : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('اطلاعات گروه'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _groupRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'خطا در دریافت اطلاعات گروه',
                style: TextStyle(color: AppColors.text),
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final data = snapshot.data!.data();

          if (data == null || data['type'] != 'group') {
            return const Center(
              child: Text(
                'گروه پیدا نشد',
                style: TextStyle(color: AppColors.text),
              ),
            );
          }

          final members = List<String>.from(
            data['participantIds'] ?? [],
          );

          final admins = List<String>.from(
            data['admins'] ?? [],
          );

          final isAdmin = admins.contains(_uid);
          final groupName = data['name']?.toString() ?? 'گروه';

          return ListView(
            children: [
              const SizedBox(height: 25),
              const CircleAvatar(
                radius: 42,
                backgroundColor: AppColors.royalPurple,
                child: Icon(
                  Icons.groups,
                  size: 43,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  groupName,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Center(
                child: Text(
                  '${members.length} عضو',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
              if (isAdmin)
                ListTile(
                  leading: const Icon(
                    Icons.edit,
                    color: AppColors.raspberry,
                  ),
                  title: const Text(
                    'تغییر نام گروه',
                    style: TextStyle(color: AppColors.text),
                  ),
                  onTap: () => _renameGroup(groupName),
                ),
              if (isAdmin)
                ListTile(
                  leading: const Icon(
                    Icons.person_add,
                    color: AppColors.raspberry,
                  ),
                  title: const Text(
                    'افزودن عضو جدید',
                    style: TextStyle(color: AppColors.text),
                  ),
                  onTap: _addMember,
                ),
              const Divider(color: AppColors.border),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'اعضای گروه',
                  style: const TextStyle(
                    color: AppColors.raspberry,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ...members.map((memberId) {
                return _memberTile(
                  memberId: memberId,
                  isAdmin: admins.contains(memberId),
                  canManage: isAdmin,
                );
              }),
              const Divider(color: AppColors.border),
              ListTile(
                leading: const Icon(
                  Icons.logout,
                  color: AppColors.error,
                ),
                title: const Text(
                  'خروج از گروه',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: _leaveGroup,
              ),
              const SizedBox(height: 25),
            ],
          );
        },
      ),
    );
  }
}
