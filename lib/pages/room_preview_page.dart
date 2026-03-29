// lib/pages/room_preview_page.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/room_rules.dart';
import 'chat/room_chat_page.dart';

class RoomPreviewPage extends StatefulWidget {
  final String roomId;

  const RoomPreviewPage({super.key, required this.roomId});

  @override
  State<RoomPreviewPage> createState() => _RoomPreviewPageState();
}

class _RoomPreviewPageState extends State<RoomPreviewPage> {
  bool _joining = false;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  Widget build(BuildContext context) {
    final roomRef =
        FirebaseFirestore.instance.collection('rooms').doc(widget.roomId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Room details'),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: roomRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Room not found.'));
          }

          final room = snapshot.data!.data()!;
          final rules = RoomRules.fromMap(room);

          final String name = room['name'] as String? ?? 'Room';
          final String? coverURL = room['coverURL'] as String?;
          final String description =
              room['description'] as String? ?? 'No description provided.';

          // new schema: "visibility": "public" | "private"
          final String visibility = room['visibility'] as String? ?? 'public';
          final bool isPublic = visibility == 'public';

          final String joinMode = room['joinMode'] as String? ?? 'open';

          final List membersIds =
              (room['membersIds'] as List?) ?? const <dynamic>[];
          final bool isMember = _uid != null && membersIds.contains(_uid);

          // new schema: "membersCount"
          final int memberCount =
              (room['membersCount'] ?? membersIds.length) as int;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Cover + name
                    Center(
                      child: Column(
                        children: [
                          _buildCoverAvatar(coverURL, name),
                          const SizedBox(height: 12),
                          Text(
                            name,
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          _buildChipsRow(
                            isPublic: isPublic,
                            joinMode: joinMode,
                            memberCount: memberCount,
                            rules: rules,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Description
                    Text(
                      'About this room',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),

                    // Rules / permissions
                    Text(
                      'Room rules',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildRuleChip(
                          icon: Icons.text_fields,
                          label: 'Text messages',
                          enabled: rules.allowText,
                        ),
                        _buildRuleChip(
                          icon: Icons.image_outlined,
                          label: 'Images & files',
                          enabled: rules.allowImages,
                        ),
                        _buildRuleChip(
                          icon: Icons.mic_none,
                          label: 'Voice messages',
                          enabled: rules.allowVoice,
                        ),
                        _buildRuleChip(
                          icon: Icons.call,
                          label: 'Calls',
                          enabled: rules.allowCalls,
                        ),
                        _buildRuleChip(
                          icon: Icons.live_tv_outlined,
                          label: 'Live mode',
                          enabled: rules.allowLive,
                        ),
                        _buildRuleChip(
                          icon: Icons.photo_camera_outlined,
                          label: 'Screenshot protection',
                          enabled: rules.screenshotProtection,
                        ),
                        _buildRuleChip(
                          icon: Icons.timer_outlined,
                          label: rules.autoDeleteAfterDays == null
                              ? 'No auto-delete'
                              : 'Auto delete after ${rules.autoDeleteAfterDays}d',
                          enabled: rules.autoDeleteAfterDays != null,
                        ),
                        _buildRuleChip(
                          icon: Icons.shield_moon_outlined,
                          label: 'Secure mode (experimental)',
                          enabled: rules.securePresenceModeExperimental,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    if (!isPublic)
                      Text(
                        'This room is private. Access may require password or approval.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: Colors.amber[800]),
                      ),
                  ],
                ),
              ),

              // Action button
              SafeArea(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _joining
                          ? null
                          : () async {
                              if (isMember) {
                                _openChat(room);
                              } else {
                                await _joinRoom(roomRef);
                              }
                            },
                      child: _joining
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(isMember ? 'Open chat' : 'Join room'),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ================= UI HELPERS =================

  Widget _buildCoverAvatar(String? coverURL, String name) {
    if (coverURL != null && coverURL.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Image.network(
          coverURL,
          width: 96,
          height: 96,
          fit: BoxFit.cover,
        ),
      );
    }
    return CircleAvatar(
      radius: 48,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(fontSize: 32),
      ),
    );
  }

  Widget _buildChipsRow({
    required bool isPublic,
    required String joinMode,
    required int memberCount,
    required RoomRules rules,
  }) {
    final List<Widget> chips = [];

    // Privacy
    final String privacyLabel = isPublic ? 'Public' : 'Private';
    final IconData privacyIcon = isPublic ? Icons.public : Icons.lock;

    chips.add(
      Chip(
        avatar: Icon(privacyIcon, size: 16),
        label: Text(privacyLabel),
      ),
    );

    // Join mode
    String modeLabel;
    if (joinMode == 'request_approval') {
      modeLabel = 'Request to join';
    } else if (joinMode == 'password') {
      modeLabel = 'Password';
    } else if (joinMode == 'one_time_payment') {
      modeLabel = 'One-time payment';
    } else if (joinMode == 'subscription') {
      modeLabel = 'Subscription';
    } else {
      modeLabel = 'Open join';
    }

    chips.add(
      Chip(
        avatar: const Icon(Icons.login, size: 16),
        label: Text(modeLabel),
      ),
    );

    // Members
    chips.add(
      Chip(
        avatar: const Icon(Icons.people_alt_outlined, size: 16),
        label: Text('$memberCount members'),
      ),
    );

    // Quick indicators for special rules
    if (rules.screenshotProtection) {
      chips.add(
        const Chip(
          avatar: Icon(Icons.photo_camera_outlined, size: 16),
          label: Text('Screenshot protected'),
        ),
      );
    }

    if (rules.autoDeleteAfterDays != null) {
      chips.add(
        Chip(
          avatar: const Icon(Icons.timer_outlined, size: 16),
          label: Text('Expires in ${rules.autoDeleteAfterDays}d'),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      alignment: WrapAlignment.center,
      children: chips,
    );
  }

  Widget _buildRuleChip({
    required IconData icon,
    required String label,
    required bool enabled,
  }) {
    return Chip(
      avatar: Icon(
        icon,
        size: 16,
        color: enabled ? null : Colors.grey,
      ),
      label: Text(
        label,
        style: TextStyle(
          color: enabled ? null : Colors.grey,
        ),
      ),
      backgroundColor: enabled ? null : Colors.grey.withOpacity(0.15),
    );
  }

  // ================= JOIN LOGIC =================

  Future<void> _joinRoom(
    DocumentReference<Map<String, dynamic>> roomRef,
  ) async {
    final uid = _uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be logged in to join a room.')),
      );
      return;
    }

    setState(() {
      _joining = true;
    });

    try {
      await roomRef.update({
        'membersIds': FieldValue.arrayUnion([uid]),
        'membersCount': FieldValue.increment(1),
      });

      final updatedSnap = await roomRef.get();
      final roomData = updatedSnap.data() ?? {};

      // Go to chat and replace preview
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RoomChatPage(
            roomId: roomRef.id,
            initialRoom: roomData,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to join room: $e')),
      );
      setState(() {
        _joining = false;
      });
    }
  }

  void _openChat(Map<String, dynamic> room) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => RoomChatPage(
          roomId: widget.roomId,
          initialRoom: room,
        ),
      ),
    );
  }
}
