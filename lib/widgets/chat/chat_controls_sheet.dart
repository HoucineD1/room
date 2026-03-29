// lib/widgets/chat/chat_controls_sheet.dart
import 'package:flutter/material.dart';

import '../../models/room_rules.dart';
import '../../services/room_service.dart';

class ChatControlsSheet extends StatefulWidget {
  final String roomId;
  final RoomRules rules;
  final bool isOwner;

  const ChatControlsSheet({
    super.key,
    required this.roomId,
    required this.rules,
    required this.isOwner,
  });

  @override
  State<ChatControlsSheet> createState() => _ChatControlsSheetState();
}

class _ChatControlsSheetState extends State<ChatControlsSheet> {
  late RoomRules _rules;
  final _expirationCtrl = TextEditingController();
  final _transferKeyCtrl = TextEditingController();

  String? _generatedKey;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _rules = widget.rules;
    if (_rules.autoDeleteAfterDays != null) {
      _expirationCtrl.text = _rules.autoDeleteAfterDays.toString();
    }
  }

  @override
  void dispose() {
    _expirationCtrl.dispose();
    _transferKeyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      int? days;
      if (_expirationCtrl.text.trim().isNotEmpty) {
        days = int.tryParse(_expirationCtrl.text.trim());
      }

      await RoomService.instance.updateRules(widget.roomId, _rules);
      await RoomService.instance.setRoomExpiration(widget.roomId, days);

      if (!mounted) return;
      Navigator.pop(context, _rules);
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _toggleScreenshot(bool value) async {
    setState(() {
      _rules = _rules.copyWith(screenshotProtection: value);
    });
  }

  Future<void> _generateTransferKey() async {
    setState(() {
      _error = null;
      _generatedKey = null;
    });

    try {
      final key =
          await RoomService.instance.generateTransferKey(widget.roomId);
      setState(() {
        _generatedKey = key;
        _rules = _rules.copyWith(transferKeyEnabled: true);
      });
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _acceptTransferKey() async {
    setState(() {
      _error = null;
    });

    try {
      final input = _transferKeyCtrl.text.trim();
      if (input.isEmpty) return;
      await RoomService.instance.acceptTransferKey(widget.roomId, input);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You are now the room owner')),
      );
      Navigator.pop(context);
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Text(
                'Chat controls',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                widget.isOwner
                    ? 'Manage how people can use this room.'
                    : 'Some options are only editable by the room owner.',
                style:
                    const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),

              // ---------- BASIC RULES ----------
              SwitchListTile(
                title: const Text('Text messages'),
                value: _rules.allowText,
                onChanged: widget.isOwner
                    ? (v) => setState(
                        () => _rules = _rules.copyWith(allowText: v))
                    : null,
              ),
              SwitchListTile(
                title: const Text('Images & files'),
                value: _rules.allowImages,
                onChanged: widget.isOwner
                    ? (v) => setState(
                        () => _rules = _rules.copyWith(allowImages: v))
                    : null,
              ),
              SwitchListTile(
                title: const Text('Voice messages'),
                value: _rules.allowVoice,
                onChanged: widget.isOwner
                    ? (v) => setState(
                        () => _rules = _rules.copyWith(allowVoice: v))
                    : null,
              ),
              SwitchListTile(
                title: const Text('Calls (audio / video)'),
                value: _rules.allowCalls,
                onChanged: widget.isOwner
                    ? (v) => setState(
                        () => _rules = _rules.copyWith(allowCalls: v))
                    : null,
              ),
              SwitchListTile(
                title: const Text('Live mode'),
                value: _rules.allowLive,
                onChanged: widget.isOwner
                    ? (v) => setState(
                        () => _rules = _rules.copyWith(allowLive: v))
                    : null,
              ),

              const Divider(height: 24),

              // ---------- SCREENSHOT ----------
              SwitchListTile(
                title: const Text('Screenshot protection'),
                subtitle: const Text(
                  'Try to make screenshots harder or warn members.',
                  style: TextStyle(fontSize: 12),
                ),
                value: _rules.screenshotProtection,
                onChanged:
                    widget.isOwner ? _toggleScreenshot : null,
              ),

              // ---------- EXPIRATION ----------
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Room expiration'),
                subtitle: const Text(
                  'Delete room automatically after some days of activity.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _expirationCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Days (leave empty = never)',
                        border: OutlineInputBorder(),
                      ),
                      enabled: widget.isOwner,
                    ),
                  ),
                ],
              ),

              const Divider(height: 24),

              // ---------- TRANSFER KEY ----------
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Transfer key'),
                subtitle: const Text(
                  'Let someone else become the room owner using a one-time key.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              if (widget.isOwner) ...[
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _generateTransferKey,
                      icon: const Icon(Icons.vpn_key),
                      label: const Text('Generate key'),
                    ),
                    const SizedBox(width: 12),
                    if (_generatedKey != null)
                      Expanded(
                        child: SelectableText(
                          _generatedKey!,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Share this key with the person you trust.\nThey must be in the room to use it.',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ] else ...[
                TextField(
                  controller: _transferKeyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Enter transfer key',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: _acceptTransferKey,
                  child: const Text('Become room owner'),
                ),
              ],

              const Divider(height: 24),

              // ---------- SECURE PRESENCE MODE ----------
              SwitchListTile(
                title: const Text('Secure presence mode (experimental)'),
                subtitle: const Text(
                  'More secure rooms (presence indicator, anti-background capture...).\nCurrently discontinued / not fully implemented.',
                  style: TextStyle(fontSize: 11),
                ),
                value: _rules.securePresenceModeExperimental,
                onChanged: widget.isOwner
                    ? (v) => setState(() =>
                        _rules = _rules.copyWith(
                            securePresenceModeExperimental: v))
                    : null,
              ),

              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style:
                      const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],

              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _isSaving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  if (widget.isOwner)
                    ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      child: _isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Save'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
