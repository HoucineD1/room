// lib/pages/room_page.dart

import 'package:flutter/material.dart';
import 'package:room/pages/rooms/message_tab.dart' show MessagesTab;
import 'package:room/widgets/create_room_bottom_sheet.dart';

import 'rooms/my_rooms_tab.dart';
import 'rooms/explore_rooms_tab.dart';

class RoomPage extends StatefulWidget {
  static const routeName = '/room_page';
  const RoomPage({super.key});

  @override
  State<RoomPage> createState() => _RoomPageState();
}

class _RoomPageState extends State<RoomPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    // 3 tabs : My rooms / Explore / Messages
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openCreateRoomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const CreateRoomBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rooms',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Create, explore and keep in touch.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withOpacity(0.9),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withOpacity(0.7),
                ),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                labelColor: theme.colorScheme.onPrimary,
                unselectedLabelColor:
                    theme.textTheme.bodyMedium?.color?.withOpacity(0.85),
                labelStyle: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                indicatorPadding: const EdgeInsets.all(3),
                tabs: const [
                  Tab(
                    iconMargin: EdgeInsets.zero,
                    text: 'My rooms',
                    icon: Icon(Icons.person_outline, size: 18),
                  ),
                  Tab(
                    iconMargin: EdgeInsets.zero,
                    text: 'Explore',
                    icon: Icon(Icons.public_outlined, size: 18),
                  ),
                  Tab(
                    iconMargin: EdgeInsets.zero,
                    text: 'Messages',
                    icon: Icon(Icons.chat_bubble_outline, size: 18),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Container(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.08),
        child: TabBarView(
          controller: _tabController,
          children: const [MyRoomsTab(), ExploreRoomsTab(), MessagesTab()],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateRoomSheet,
        icon: const Icon(Icons.add),
        label: const Text('Create room'),
      ),
    );
  }
}
