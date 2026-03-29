import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CreateRoomBottomSheet extends StatefulWidget {
  const CreateRoomBottomSheet({super.key});

  @override
  State<CreateRoomBottomSheet> createState() => _CreateRoomBottomSheetState();
}

class _CreateRoomBottomSheetState extends State<CreateRoomBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  // Defaults (as requested): everything ON by default; blockScreenshots OFF.
  String _visibility = 'public'; // public | private
  String _joinMode =
      'open'; // open | request_approval | password | one_time_payment | subscription
  bool _allowText = true;
  bool _allowImages = true;
  bool _allowVoice = true;
  bool _blockScreenshotsAndroid = false;

  bool _isSaving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descriptionCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('You must be logged in.')));
      return;
    }

    setState(() => _isSaving = true);
    try {
      final String name = _nameCtrl.text.trim();
      final String? description = _descriptionCtrl.text.trim().isEmpty
          ? null
          : _descriptionCtrl.text.trim();

      final now = FieldValue.serverTimestamp();

      // Si joinMode=password → on stocke un hash plus tard (TODO).
      String? passwordHash;
      if (_joinMode == 'password' && _passwordCtrl.text.isNotEmpty) {
        // TODO: hash; pour l’instant on stocke en clair (à NE PAS faire en prod)
        passwordHash = _passwordCtrl.text;
      }

      // ✅ Create room
      final roomRef = await FirebaseFirestore.instance.collection('rooms').add({
        'name': name,
        'nameLower': name.toLowerCase(),
        'description': description,
        'visibility': _visibility, // public | private
        'joinMode':
            _joinMode, // open | request_approval | password | one_time_payment | subscription
        'passwordHash': passwordHash, // TODO: real hash later
        'ownerId': user.uid,
        'adminIds': <String>[],
        'allowText': _allowText,
        'allowImages': _allowImages,
        'allowVoice': _allowVoice,
        'blockScreenshotsAndroid': _blockScreenshotsAndroid,
        'allowedWindows': <Map<String, dynamic>>[],
        'tags': <String>[],

        // ✅ très important pour My Rooms / Explore
        'membersIds': <String>[user.uid],
        'membersCount': 1,

        'createdAt': now,
        'coverURL': null, // pour la future photo de profil de la room
      });

      // Owner membership (subcollection members) – utile pour rôles plus tard
      await roomRef.collection('members').doc(user.uid).set({
        'uid': user.uid,
        'role': 'owner',
        'joinedAt': now,
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Room created.')));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const Text(
              'Create Room',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),

            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Room name *',
                      prefixIcon: Icon(Icons.meeting_room_outlined),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter a room name';
                      }
                      if (v.trim().length < 3) {
                        return 'Minimum 3 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),

                  TextFormField(
                    controller: _descriptionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                      prefixIcon: Icon(Icons.description_outlined),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),

                  // Visibility
                  Row(
                    children: [
                      const Icon(Icons.visibility_outlined, size: 20),
                      const SizedBox(width: 8),
                      const Text('Visibility:'),
                      const SizedBox(width: 12),
                      ChoiceChip(
                        label: const Text('Public'),
                        selected: _visibility == 'public',
                        onSelected: (_) =>
                            setState(() => _visibility = 'public'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Private'),
                        selected: _visibility == 'private',
                        onSelected: (_) =>
                            setState(() => _visibility = 'private'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Join mode
                  Row(
                    children: [
                      const Icon(Icons.how_to_reg_outlined, size: 20),
                      const SizedBox(width: 8),
                      const Text('Join mode:'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('Open'),
                        selected: _joinMode == 'open',
                        onSelected: (_) => setState(() => _joinMode = 'open'),
                      ),
                      FilterChip(
                        label: const Text('Request approval'),
                        selected: _joinMode == 'request_approval',
                        onSelected: (_) =>
                            setState(() => _joinMode = 'request_approval'),
                      ),
                      FilterChip(
                        label: const Text('Password'),
                        selected: _joinMode == 'password',
                        onSelected: (_) =>
                            setState(() => _joinMode = 'password'),
                      ),
                      FilterChip(
                        label: const Text('One-time payment'),
                        selected: _joinMode == 'one_time_payment',
                        onSelected: (_) =>
                            setState(() => _joinMode = 'one_time_payment'),
                      ),
                      FilterChip(
                        label: const Text('Subscription'),
                        selected: _joinMode == 'subscription',
                        onSelected: (_) =>
                            setState(() => _joinMode = 'subscription'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (_joinMode == 'password')
                    TextFormField(
                      controller: _passwordCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Join password',
                        prefixIcon: Icon(Icons.key_outlined),
                      ),
                      validator: (v) {
                        if (_joinMode == 'password') {
                          if (v == null || v.isEmpty) {
                            return 'Password required for this mode';
                          }
                        }
                        return null;
                      },
                    ),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      const Icon(Icons.tune_outlined, size: 20),
                      const SizedBox(width: 8),
                      const Text('Permissions'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    value: _allowText,
                    onChanged: (v) => setState(() => _allowText = v),
                    title: const Text('Allow text'),
                  ),
                  SwitchListTile(
                    value: _allowImages,
                    onChanged: (v) => setState(() => _allowImages = v),
                    title: const Text('Allow images'),
                  ),
                  SwitchListTile(
                    value: _allowVoice,
                    onChanged: (v) => setState(() => _allowVoice = v),
                    title: const Text('Allow voice messages'),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    value: _blockScreenshotsAndroid,
                    onChanged: (v) =>
                        setState(() => _blockScreenshotsAndroid = v),
                    title: const Text('Block screenshots (Android)'),
                    subtitle: const Text(
                      'Disabled by default. Owner can enable.',
                    ),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isSaving ? null : _createRoom,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check),
                      label: const Text('Create'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
