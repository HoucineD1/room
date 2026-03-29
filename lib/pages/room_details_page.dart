// lib/pages/room_details_page.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/room_rules.dart';
import '../widgets/chat/chat_controls_sheet.dart';

class RoomDetailsPage extends StatefulWidget {
  final String roomId;

  const RoomDetailsPage({super.key, required this.roomId});

  @override
  State<RoomDetailsPage> createState() => _RoomDetailsPageState();
}

class _RoomDetailsPageState extends State<RoomDetailsPage> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  bool _initialized = false;
  RoomRules _rules = const RoomRules();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveBasicInfo() async {
    await FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .update({
      'name': _nameCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Room updated')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roomRef =
        FirebaseFirestore.instance.collection('rooms').doc(widget.roomId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: roomRef.snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting &&
            !snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!snap.hasData || snap.data!.data() == null) {
          return const Scaffold(
            body: Center(child: Text('Room not found')),
          );
        }

        final data = snap.data!.data()!;
        final roomType = data['roomType'] as String? ?? 'group';
        final bool isDm = roomType == 'dm';

        final currentUser = FirebaseAuth.instance.currentUser;
        final ownerId = data['ownerId'] as String?;
        final isOwner =
            !isDm && currentUser != null && ownerId == currentUser.uid;

        if (!_initialized) {
          _initialized = true;
          _nameCtrl.text = (data['name'] ?? '') as String;
          _descCtrl.text = (data['description'] ?? '') as String;
          _rules = RoomRules.fromMap(data);
        }

        final coverUrl = data['coverURL'] as String?;
        final inviteLink = data['inviteLink'] as String?;
        final membersIds = (data['membersIds'] as List?) ?? [];

        return Scaffold(
          appBar: AppBar(
            title: Text(isDm ? 'Conversation details' : 'Room details'),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // HEADER
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundImage: (coverUrl != null &&
                                coverUrl.isNotEmpty &&
                                !isDm)
                            ? NetworkImage(coverUrl)
                            : null,
                        child: (coverUrl == null ||
                                coverUrl.isEmpty ||
                                isDm)
                            ? const Icon(Icons.groups, size: 32)
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _nameCtrl.text.isEmpty
                            ? (isDm ? 'Direct message' : 'Unnamed room')
                            : _nameCtrl.text,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (_descCtrl.text.isNotEmpty && !isDm) ...[
                        const SizedBox(height: 4),
                        Text(
                          _descCtrl.text,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: Colors.grey[700]),
                        ),
                      ],
                      const SizedBox(height: 8),
                      if (isOwner && !isDm)
                        TextButton(
                          onPressed: () => _openEditNameDialog(),
                          child: const Text('Change name and image'),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                if (isDm) ...[
                  // =============== DM DETAILS ===============
                  Text(
                    'People in this conversation',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  _membersList(membersIds),
                  const SizedBox(height: 24),
                  Text(
                    'More DM settings will be available later.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.grey[700]),
                  ),
                ] else ...[
                  // =============== GROUP ROOM DETAILS ===============
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _QuickAction(
                        icon: Icons.person_add_alt_1_outlined,
                        label: 'Add',
                        onTap: () {
                          // TODO: add members
                        },
                      ),
                      _QuickAction(
                        icon: Icons.search,
                        label: 'Search',
                        onTap: () {
                          // TODO: search in chat
                        },
                      ),
                      _QuickAction(
                        icon: Icons.notifications_off_outlined,
                        label: 'Mute',
                        onTap: () {
                          // TODO: mute per user
                        },
                      ),
                      _QuickAction(
                        icon: Icons.more_horiz,
                        label: 'Options',
                        onTap: () {
                          // TODO: more options
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  _SectionTile(
                    icon: Icons.palette_outlined,
                    title: 'Theme',
                    subtitle: 'Default',
                    onTap: () {
                      // TODO: theme per room
                    },
                  ),
                  _SectionTile(
                    icon: Icons.link,
                    title: 'Invite link',
                    subtitle:
                        inviteLink ?? 'Create an invite link',
                    onTap: () {
                      // TODO: create / copy link
                    },
                  ),
                  _SectionTile(
                    icon: Icons.people_outline,
                    title: 'People',
                    subtitle: '${membersIds.length} members',
                    onTap: () => _openMembersSheet(membersIds),
                  ),
                  _SectionTile(
                    icon: Icons.shield_outlined,
                    title: 'Chat controls',
                    subtitle: _chatControlsSummary(_rules),
                    onTap: () async {
                      final updatedRules =
                          await showModalBottomSheet<RoomRules>(
                        context: context,
                        isScrollControlled: true,
                        showDragHandle: true,
                        builder: (ctx) {
                          return ChatControlsSheet(
                            roomId: widget.roomId,
                            rules: _rules,
                            isOwner: isOwner,
                          );
                        },
                      );
                      if (updatedRules != null && mounted) {
                        setState(() {
                          _rules = updatedRules;
                        });
                      }
                    },
                  ),
                  _SectionTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy & safety',
                    subtitle: 'Coming soon',
                    onTap: () {},
                  ),
                  _SectionTile(
                    icon: Icons.chat_bubble_outline,
                    title: 'Create a new group',
                    subtitle: 'Start another room with these people',
                    onTap: () {
                      // TODO: clone members into a new room
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------- helpers ----------

  void _openEditNameDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final tempName = TextEditingController(text: _nameCtrl.text);
        final tempDesc = TextEditingController(text: _descCtrl.text);

        return AlertDialog(
          title: const Text('Edit room info'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: tempName,
                decoration: const InputDecoration(labelText: 'Room name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: tempDesc,
                maxLines: 3,
                decoration:
                    const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Changing the image will be available later.',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                _nameCtrl.text = tempName.text.trim();
                _descCtrl.text = tempDesc.text.trim();
                Navigator.pop(context);
                await _saveBasicInfo();
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _openMembersSheet(List membersIds) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) {
        if (membersIds.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text('No members yet.'),
          );
        }
        return SafeArea(
          child: ListView.builder(
            itemCount: membersIds.length,
            itemBuilder: (context, index) {
              final id = membersIds[index].toString();
              return ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(id),
              );
            },
          ),
        );
      },
    );
  }

  Widget _membersList(List membersIds) {
    if (membersIds.isEmpty) {
      return const Text('No members.');
    }
    return Column(
      children: membersIds.map((id) {
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person)),
          title: Text(id.toString()),
        );
      }).toList(),
    );
  }

  String _chatControlsSummary(RoomRules rules) {
    final list = <String>[];
    if (rules.allowText) list.add('Text');
    if (rules.allowImages) list.add('Images');
    if (rules.allowVoice) list.add('Voice');
    if (rules.allowCalls) list.add('Calls');
    if (rules.allowLive) list.add('Live');

    if (list.isEmpty) return 'All messaging disabled';
    return 'Enabled: ${list.join(', ')}';
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 20,
            child: Icon(icon, size: 20),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class _SectionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  const _SectionTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
