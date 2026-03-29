// lib/pages/rooms/explore_rooms_tab.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../chat/room_chat_page.dart';

class ExploreRoomsTab extends StatelessWidget {
  const ExploreRoomsTab({super.key});

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  Stream<QuerySnapshot<Map<String, dynamic>>> _exploreRoomsStream() {
    return FirebaseFirestore.instance
        .collection('rooms')
        .where('roomType', isEqualTo: 'group')
        .where('visibility', isEqualTo: 'public')
        .limit(50)
        .snapshots();
  }

  Future<void> _joinRoom({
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

    final List membersIds = (room['membersIds'] as List?) ?? const [];
    if (membersIds.contains(uid)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You already joined this room.')),
      );
      return;
    }

    final now = FieldValue.serverTimestamp();

    await FirebaseFirestore.instance.collection('rooms').doc(roomId).update({
      'membersIds': FieldValue.arrayUnion([uid]),
      'membersCount': FieldValue.increment(1),
    });

    await FirebaseFirestore.instance
        .collection('rooms')
        .doc(roomId)
        .collection('members')
        .doc(uid)
        .set({'uid': uid, 'role': 'member', 'joinedAt': now});

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Joined room.')),
    );
  }

  Widget _emptyState() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.public_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              'Nothing to explore',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Public rooms will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[700], fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roomTile(
    BuildContext context, {
    required String roomId,
    required Map<String, dynamic> room,
  }) {
    final name = (room['name'] ?? 'Untitled') as String;
    final int membersCount = (room['membersCount'] ?? 0) as int;

    final List membersIds = (room['membersIds'] as List?) ?? const [];
    final bool isJoined = _uid != null && membersIds.contains(_uid);

    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 22,
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        title: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '$membersCount members',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: isJoined
            ? const Text(
                'Joined',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.green,
                ),
              )
            : TextButton(
                onPressed: () =>
                    _joinRoom(context: context, roomId: roomId, room: room),
                child: const Text('Join'),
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
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _exploreRoomsStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }

        final docs = (snap.data?.docs ?? []).toList();
        if (docs.isEmpty) return _emptyState();

        // Sort by popularity
        docs.sort((a, b) {
          final aCount = (a.data()['membersCount'] ?? 0) as int;
          final bCount = (b.data()['membersCount'] ?? 0) as int;
          return bCount.compareTo(aCount);
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final doc = docs[i];
            final data = doc.data();
            return _roomTile(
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
