// lib/pages/rooms/messages_tab.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../chat/room_chat_page.dart';

class MessagesTab extends StatelessWidget {
  const MessagesTab({super.key});

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  Stream<QuerySnapshot<Map<String, dynamic>>> _dmRoomsStream() {
    final uid = _uid;
    if (uid == null) {
      return const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
    }
    return FirebaseFirestore.instance
        .collection('rooms')
        .where('roomType', isEqualTo: 'dm')
        .where('membersIds', arrayContains: uid)
        .snapshots();
  }

  Future<void> _showRoomActionsSheet({
    required BuildContext context,
    required String roomId,
    required Map<String, dynamic> room,
  }) async {
    final uid = _uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be logged in.')),
      );
      return;
    }

    final settingsRef = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('roomSettings')
        .doc(roomId);

    final settingsSnap = await settingsRef.get();
    final data = settingsSnap.data();
    final bool muted = data?['muted'] == true;
    final bool pinned = data?['pinned'] == true;

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(
                  muted ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                ),
                title: Text(muted ? 'Unmute' : 'Mute'),
                onTap: () async {
                  await settingsRef.set({'muted': !muted},
                      SetOptions(merge: true));
                  if (context.mounted) Navigator.pop(context);
                },
              ),
              ListTile(
                leading: Icon(
                  pinned ? Icons.push_pin : Icons.push_pin_outlined,
                ),
                title: Text(pinned ? 'Unpin' : 'Pin'),
                onTap: () async {
                  await settingsRef.set({'pinned': !pinned},
                      SetOptions(merge: true));
                  if (context.mounted) Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text(
                  'Leave conversation',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () async {
                  await FirebaseFirestore.instance
                      .collection('rooms')
                      .doc(roomId)
                      .update({
                    'membersIds': FieldValue.arrayRemove([uid]),
                    'membersCount': FieldValue.increment(-1),
                  });
                  if (context.mounted) Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: const Text('Report'),
                onTap: () async {
                  await FirebaseFirestore.instance
                      .collection('roomReports')
                      .add({
                    'roomId': roomId,
                    'reportedBy': uid,
                    'createdAt': FieldValue.serverTimestamp(),
                  });
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Reported.')),
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              'No messages yet',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Start a conversation from the Search → Users tab.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[700], fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dmTile(
    BuildContext context, {
    required String roomId,
    required Map<String, dynamic> room,
  }) {
    final uid = _uid;
    final List membersIds = (room['membersIds'] as List?) ?? const [];
    if (uid == null || membersIds.isEmpty) return const SizedBox.shrink();

    final String otherId = membersIds.firstWhere(
      (m) => m != uid,
      orElse: () => membersIds.first,
    );

    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future:
          FirebaseFirestore.instance.collection('users').doc(otherId).get(),
      builder: (context, snap) {
        String displayName = 'Direct message';
        String username = '';
        String? photoUrl;

        if (snap.hasData && snap.data!.data() != null) {
          final data = snap.data!.data()!;
          username = (data['username'] ?? '') as String? ?? '';
          displayName =
              (data['displayName'] ?? username) as String? ?? 'Direct message';
          photoUrl = data['photoUrl'] as String?;
        }

        return Card(
          elevation: 1,
          margin: const EdgeInsets.symmetric(vertical: 4),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              radius: 22,
              backgroundImage:
                  photoUrl != null && photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
              child: (photoUrl == null || photoUrl.isEmpty)
                  ? Text(
                      displayName.isNotEmpty
                          ? displayName[0].toUpperCase()
                          : '?',
                    )
                  : null,
            ),
            title: Text(
              displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: username.isNotEmpty
                ? Text('@$username', style: const TextStyle(fontSize: 12))
                : null,
            trailing: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => _showRoomActionsSheet(
                context: context,
                roomId: roomId,
                room: room,
              ),
              child: const Padding(
                padding: EdgeInsets.all(4.0),
                child: Icon(Icons.more_vert, size: 20),
              ),
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      RoomChatPage(roomId: roomId, initialRoom: room),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _dmRoomsStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return _emptyState();

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final doc = docs[i];
            final data = doc.data();
            return _dmTile(
              context,
              roomId: doc.id,
              room: data,
            );
          },
        );
      },
    );
  }
}
