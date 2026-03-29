// lib/pages/chat/room_chat_page.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:room/pages/chat/chat_input_bar.dart' show ChatInputBar;
import 'package:room/pages/chat/message_bubble.dart' show MessageBubble;

import '../../models/room_rules.dart';

import '../room_details_page.dart';

class RoomChatPage extends StatefulWidget {
  final String roomId;
  final Map<String, dynamic> initialRoom;

  const RoomChatPage({
    super.key,
    required this.roomId,
    required this.initialRoom,
  });

  @override
  State<RoomChatPage> createState() => _RoomChatPageState();
}

class _RoomChatPageState extends State<RoomChatPage> {
  final ScrollController _scrollCtrl = ScrollController();
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  Stream<QuerySnapshot<Map<String, dynamic>>> _messagesStream() {
    return FirebaseFirestore.instance
        .collection('rooms')
        .doc(widget.roomId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  bool _isMember(Map<String, dynamic> roomData) {
    final membersIds = (roomData['membersIds'] as List?) ?? const [];
    return _uid != null && membersIds.contains(_uid);
  }

  @override
  Widget build(BuildContext context) {
    final roomRef =
        FirebaseFirestore.instance.collection('rooms').doc(widget.roomId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: roomRef.snapshots(),
      builder: (context, roomSnap) {
        Map<String, dynamic> roomData = widget.initialRoom;

        if (roomSnap.hasData && roomSnap.data!.data() != null) {
          roomData = roomSnap.data!.data()!;
        }

        final rules = RoomRules.fromMap(roomData);
        final roomName = (roomData['name'] ?? 'Room') as String;
        final coverURL = roomData['coverURL'] as String?;
        final isMember = _isMember(roomData);

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RoomDetailsPage(roomId: widget.roomId),
                  ),
                );
              },
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundImage: (coverURL != null && coverURL.isNotEmpty)
                        ? NetworkImage(coverURL)
                        : null,
                    child: (coverURL == null || coverURL.isEmpty)
                        ? const Icon(Icons.groups)
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      roomName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                onPressed: rules.allowCalls
                    ? () {
                        // TODO: open call UI
                      }
                    : null,
                icon: Icon(
                  Icons.call_outlined,
                  color: rules.allowCalls
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).disabledColor,
                ),
              ),
              IconButton(
                onPressed: rules.allowLive
                    ? () {
                        // TODO: open live UI
                      }
                    : null,
                icon: Icon(
                  Icons.live_tv_outlined,
                  color: rules.allowLive
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).disabledColor,
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              // BANNERS (screenshot / expiration)
              if (rules.screenshotProtection)
                Container(
                  width: double.infinity,
                  color: Colors.orange.withOpacity(.12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: const Text(
                    'Screenshot protection is enabled in this room.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              if (rules.autoDeleteAfterDays != null)
                Container(
                  width: double.infinity,
                  color: Colors.red.withOpacity(.08),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    'This room will be deleted after '
                    '${rules.autoDeleteAfterDays} days of inactivity.',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),

              // MESSAGES
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _messagesStream(),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                          child: CircularProgressIndicator());
                    }
                    if (snap.hasError) {
                      return Center(
                          child: Text('Error: ${snap.error.toString()}'));
                    }
                    final docs = snap.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const Center(
                        child: Text('No messages yet.\nSay hi 👋'),
                      );
                    }

                    return ListView.builder(
                      controller: _scrollCtrl,
                      reverse: true,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data();
                        final isMe = data['senderId'] == _uid;
                        return MessageBubble(
                          data: data,
                          isMe: isMe,
                        );
                      },
                    );
                  },
                ),
              ),

              // INFO BANNERS
              if (!isMember)
                Container(
                  width: double.infinity,
                  color: Colors.amber.withOpacity(.18),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: const Text(
                    'You must join this room to send messages.',
                    textAlign: TextAlign.center,
                  ),
                )
              else if (!rules.allowText &&
                  !rules.allowImages &&
                  !rules.allowVoice)
                Container(
                  width: double.infinity,
                  color: Colors.red.withOpacity(.15),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: const Text(
                    'Messaging is disabled in this room.',
                    textAlign: TextAlign.center,
                  ),
                ),

              // INPUT BAR
              if (isMember &&
                  (rules.allowText || rules.allowImages || rules.allowVoice))
                ChatInputBar(
                  roomId: widget.roomId,
                  allowText: rules.allowText,
                  allowImages: rules.allowImages,
                  allowVoice: rules.allowVoice,
                  scrollCtrl: _scrollCtrl,
                ),
            ],
          ),
        );
      },
    );
  }
}
