// lib/pages/rooms/my_rooms_tab.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../chat/room_chat_page.dart';

class MyRoomsTab extends StatelessWidget {
  const MyRoomsTab({super.key});

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  Stream<QuerySnapshot<Map<String, dynamic>>> _myRoomsStream() {
    final uid = _uid;
    if (uid == null) {
      return const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
    }
    return FirebaseFirestore.instance
        .collection('rooms')
        .where('roomType', isEqualTo: 'group')
        .where('ownerId', isEqualTo: uid)
        .snapshots();
  }

  Widget _ownerNameText(String ownerId) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('users').doc(ownerId).get(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Text(
            '…',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          );
        }
        final data = snap.data?.data();
        final username = data?['username'] ?? data?['fullName'] ?? 'Unknown';
        return Text(
          username,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        );
      },
    );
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

    final bool isOwner =
        room['roomType'] == 'group' && room['ownerId'] == uid;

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
              if (isOwner)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'Delete room',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () async {
                    await FirebaseFirestore.instance
                        .collection('rooms')
                        .doc(roomId)
                        .delete();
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
            Icon(Icons.meeting_room_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              'No rooms yet',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Create your first room and start inviting people.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[700], fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groupRoomTile(
    BuildContext context, {
    required String roomId,
    required Map<String, dynamic> room,
  }) {
    final name = (room['name'] ?? 'Untitled') as String;
    final ownerId = room['ownerId'] as String? ?? '';
    final visibility = room['visibility'] as String? ?? 'public';
    final int membersCount = (room['membersCount'] ?? 0) as int;

    final List membersIds = (room['membersIds'] as List?) ?? const [];
    final bool isJoined = _uid != null && membersIds.contains(_uid);

    final subtitle =
        '${visibility == "public" ? "Public" : "Private"} • $membersCount members';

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
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (ownerId.isNotEmpty) _ownerNameText(ownerId),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 12)),
          ],
        ),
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
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _myRoomsStream(),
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
            return _groupRoomTile(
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
