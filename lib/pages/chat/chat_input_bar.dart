import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChatInputBar extends StatefulWidget {
  final String roomId;
  final bool allowText;
  final bool allowImages;
  final bool allowVoice;
  final ScrollController scrollCtrl;

  const ChatInputBar({
    super.key,
    required this.roomId,
    required this.allowText,
    required this.allowImages,
    required this.allowVoice,
    required this.scrollCtrl,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final TextEditingController _msgCtrl = TextEditingController();
  final _auth = FirebaseAuth.instance;

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;

    _msgCtrl.clear();

    await FirebaseFirestore.instance
        .collection("rooms")
        .doc(widget.roomId)
        .collection("messages")
        .add({
      "senderId": _auth.currentUser!.uid,
      "type": "text",
      "text": text,
      "createdAt": FieldValue.serverTimestamp(),
    });

    if (widget.scrollCtrl.hasClients) {
      widget.scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        color: theme.colorScheme.surface,
        child: Row(
          children: [
            if (widget.allowImages || widget.allowVoice)
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () {},
              ),

            if (widget.allowVoice)
              IconButton(
                icon: const Icon(Icons.mic_none),
                onPressed: () {},
              ),

            if (widget.allowText)
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withOpacity(.8),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  child: TextField(
                    controller: _msgCtrl,
                    decoration: const InputDecoration(
                      hintText: "Envoyer un message",
                      border: InputBorder.none,
                    ),
                    minLines: 1,
                    maxLines: 4,
                    onSubmitted: (_) => _send(),
                  ),
                ),
              ),

            if (widget.allowText)
              IconButton(
                icon: const Icon(Icons.emoji_emotions_outlined),
                onPressed: () {},
              ),

            if (widget.allowText)
              IconButton(
                icon: const Icon(Icons.send),
                color: theme.colorScheme.primary,
                onPressed: _send,
              ),
          ],
        ),
      ),
    );
  }
}
