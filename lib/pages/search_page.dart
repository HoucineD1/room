// lib/pages/search_page.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/room_rules.dart';
import 'chat/room_chat_page.dart';
import 'room_preview_page.dart';

/// Build a unique key for a DM between two users
String dmPairKey(String uid1, String uid2) {
  final list = [uid1, uid2]..sort();
  return '${list[0]}_${list[1]}';
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value.trim();
    });
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$feature coming soon')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Search',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Find rooms or start a new DM.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
                ),
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(104),
            child: Column(
              children: [
                const SizedBox(height: 8),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16.0),
                  child: _buildSearchField(theme),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color:
                          theme.colorScheme.surface.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant
                            .withOpacity(0.7),
                      ),
                    ),
                    child: const TabBar(
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicatorPadding: EdgeInsets.all(3),
                      tabs: [
                        Tab(
                          iconMargin: EdgeInsets.zero,
                          text: 'Rooms',
                          icon: Icon(Icons.meeting_room_outlined, size: 18),
                        ),
                        Tab(
                          iconMargin: EdgeInsets.zero,
                          text: 'Users',
                          icon: Icon(Icons.person_outline, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
        body: Container(
          color: theme.colorScheme.surfaceVariant.withOpacity(0.05),
          child: TabBarView(
            children: [_buildRoomResults(), _buildUserResults()],
          ),
        ),
      ),
    );
  }

  // ===================== SEARCH FIELD =====================

  Widget _buildSearchField(ThemeData theme) {
    return TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search rooms or users...',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: theme.colorScheme.surfaceContainerHighest.withOpacity(0.4),
        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  _onSearchChanged('');
                },
              ),
      ),
    );
  }

  // ===================== TAB 1 : ROOMS =====================

  Widget _buildRoomResults() {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Center(
        child: Text('You must be logged in to search rooms.'),
      );
    }

    final roomsStream = FirebaseFirestore.instance
        .collection('rooms')
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: roomsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No rooms yet.'));
        }

        final docs = snapshot.data!.docs;

        final filtered = docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          if ((data['roomType'] ?? 'group') == 'dm') {
            // on ne montre pas les DM dans "Rooms"
            return false;
          }
          final name = (data['name'] ?? '') as String;
          if (_searchQuery.isEmpty) return true;
          return name.toLowerCase().contains(_searchQuery.toLowerCase());
        }).toList();

        if (filtered.isEmpty) {
          return const Center(child: Text('No rooms found.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final doc = filtered[index];
            final data = doc.data() as Map<String, dynamic>;
            final roomId = doc.id;

            final rules = RoomRules.fromMap(data);

            final String roomName =
                (data['name'] ?? 'Room') as String? ?? 'Room';
            final String? coverURL = data['coverURL'] as String?;
            final String description =
                (data['description'] ?? '') as String? ?? '';

            final visibility =
                (data['visibility'] ?? 'public') as String? ?? 'public';
            final bool isPublic = visibility == 'public';

            final String joinMode =
                (data['joinMode'] ?? 'open') as String? ?? 'open';

            final List membersIds =
                (data['membersIds'] as List?) ?? const <dynamic>[];
            final bool isMember = membersIds.contains(currentUser.uid);

            final int memberCount =
                (data['membersCount'] ?? membersIds.length) as int;

            return _buildRoomCard(
              context: context,
              roomId: roomId,
              roomData: data,
              roomName: roomName,
              coverURL: coverURL,
              description: description,
              isPublic: isPublic,
              joinMode: joinMode,
              memberCount: memberCount,
              isMember: isMember,
              rules: rules,
            );
          },
        );
      },
    );
  }

  Widget _buildRoomCard({
    required BuildContext context,
    required String roomId,
    required Map<String, dynamic> roomData,
    required String roomName,
    required String? coverURL,
    required String description,
    required bool isPublic,
    required String joinMode,
    required int memberCount,
    required bool isMember,
    required RoomRules rules,
  }) {
    final theme = Theme.of(context);

    String privacyLabel;
    IconData privacyIcon;

    if (!isPublic) {
      privacyLabel = 'Private';
      privacyIcon = Icons.lock;
    } else if (joinMode == 'request_approval') {
      privacyLabel = 'Request only';
      privacyIcon = Icons.mail_outline;
    } else if (joinMode == 'password') {
      privacyLabel = 'Password';
      privacyIcon = Icons.vpn_key;
    } else {
      privacyLabel = 'Public';
      privacyIcon = Icons.public;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        if (isMember) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  RoomChatPage(roomId: roomId, initialRoom: roomData),
            ),
          );
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => RoomPreviewPage(roomId: roomId)),
          );
        }
      },
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildRoomAvatar(coverURL, roomName),
              const SizedBox(width: 12),
              Expanded(
                child: _buildRoomInfo(
                  theme: theme,
                  name: roomName,
                  description: description,
                  privacyLabel: privacyLabel,
                  privacyIcon: privacyIcon,
                  memberCount: memberCount,
                  isMember: isMember,
                  rules: rules,
                ),
              ),
              const SizedBox(width: 8),
              _buildRoomActionChip(theme, isMember, isPublic, joinMode),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoomAvatar(String? coverURL, String name) {
    if (coverURL != null && coverURL.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          coverURL,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
        ),
      );
    }

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.grey.shade300,
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildRoomInfo({
    required ThemeData theme,
    required String name,
    required String description,
    required String privacyLabel,
    required IconData privacyIcon,
    required int memberCount,
    required bool isMember,
    required RoomRules rules,
  }) {
    final textTheme = theme.textTheme;
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (isMember) ...[
              const SizedBox(width: 6),
              Icon(Icons.check_circle, size: 18, color: colorScheme.primary),
            ],
          ],
        ),
        const SizedBox(height: 4),
        if (description.isNotEmpty)
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: textTheme.bodySmall?.color?.withOpacity(0.8),
            ),
          ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(privacyIcon, size: 14, color: colorScheme.primary),
            const SizedBox(width: 4),
            Text(
              privacyLabel,
              style: textTheme.labelSmall?.copyWith(color: colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Icon(
              Icons.people_alt_outlined,
              size: 14,
              color: textTheme.bodySmall?.color?.withOpacity(0.7),
            ),
            const SizedBox(width: 4),
            Text(
              '$memberCount',
              style: textTheme.labelSmall?.copyWith(
                color: textTheme.bodySmall?.color?.withOpacity(0.7),
              ),
            ),
            const SizedBox(width: 8),
            if (rules.screenshotProtection)
              const Icon(Icons.photo_camera_outlined, size: 14),
            if (rules.autoDeleteAfterDays != null) ...[
              const SizedBox(width: 4),
              const Icon(Icons.timer_outlined, size: 14),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildRoomActionChip(
    ThemeData theme,
    bool isMember,
    bool isPublic,
    String joinMode,
  ) {
    String label;
    IconData icon;

    if (isMember) {
      label = 'Open';
      icon = Icons.chat_bubble_outline;
    } else if (!isPublic) {
      label = 'Private';
      icon = Icons.lock;
    } else if (joinMode == 'request_approval') {
      label = 'Request';
      icon = Icons.mail_outline;
    } else if (joinMode == 'password') {
      label = 'Join';
      icon = Icons.vpn_key;
    } else {
      label = 'Join';
      icon = Icons.add;
    }

    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      backgroundColor: isMember
          ? theme.colorScheme.primaryContainer
          : Colors.grey.shade200,
      labelStyle: TextStyle(
        color: isMember
            ? theme.colorScheme.onPrimaryContainer
            : Colors.black.withOpacity(0.9),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
    );
  }

  // ===================== TAB 2 : USERS (DM) =====================

  Widget _buildUserResults() {
    final usersStream = FirebaseFirestore.instance
        .collection('users')
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: usersStream,
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting &&
            !userSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!userSnapshot.hasData || userSnapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No users yet.'));
        }

        final docs = userSnapshot.data!.docs;

        final filtered = docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final username = (data['username'] ?? '') as String;
          final displayName = (data['displayName'] ?? '') as String;
          final full = ('$username $displayName').toLowerCase();

          if (_searchQuery.isEmpty) return true;
          return full.contains(_searchQuery.toLowerCase());
        }).toList();

        if (filtered.isEmpty) {
          return const Center(child: Text('No users found.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final doc = filtered[index];
            final data = doc.data() as Map<String, dynamic>;

            final userId = doc.id;
            final username = (data['username'] ?? '') as String;
            final displayName =
                (data['displayName'] ?? username) as String? ?? username;
            final photoUrl = data['photoUrl'] as String?;

            return ListTile(
              leading: _buildUserAvatar(photoUrl, displayName),
              title: Text(displayName),
              subtitle: username.isNotEmpty ? Text('@$username') : null,
              onTap: () => _openDirectChat(userId, displayName, photoUrl),
            );
          },
        );
      },
    );
  }

  Widget _buildUserAvatar(String? photoUrl, String displayName) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      return CircleAvatar(backgroundImage: NetworkImage(photoUrl), radius: 22);
    }

    return CircleAvatar(
      radius: 22,
      child: Text(displayName.isNotEmpty ? displayName[0].toUpperCase() : '?'),
    );
  }

  // ===================== DM CREATION / OPEN =====================

  Future<void> _openDirectChat(
    String otherUid,
    String displayName,
    String? photoUrl,
  ) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    if (otherUid == currentUser.uid) {
      _showComingSoon("You can't DM yourself (yet)");
      return;
    }

    final key = dmPairKey(currentUser.uid, otherUid);
    final roomsRef = FirebaseFirestore.instance.collection('rooms');

    // 1) Check if DM already exists
    final existing = await roomsRef
        .where('roomType', isEqualTo: 'dm')
        .where('pairKey', isEqualTo: key)
        .limit(1)
        .get();

    DocumentSnapshot<Map<String, dynamic>> roomDoc;

    if (existing.docs.isNotEmpty) {
      roomDoc = existing.docs.first as DocumentSnapshot<Map<String, dynamic>>;
    } else {
      // 2) Create new DM room
      final rulesMap = const RoomRules().toMap();

      final newDoc = await roomsRef.add({
        'roomType': 'dm',
        'pairKey': key,
        'name': displayName, // tu peux changer plus tard
        'visibility': 'private',
        'joinMode': 'closed',
        'membersIds': [currentUser.uid, otherUid],
        'membersCount': 2,
        'ownerId': null,
        'createdAt': FieldValue.serverTimestamp(),
        ...rulesMap,
      });

      roomDoc = await newDoc.get();
    }

    final roomData = roomDoc.data() ?? {};

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RoomChatPage(roomId: roomDoc.id, initialRoom: roomData),
      ),
    );
  }
}
