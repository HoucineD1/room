// lib/services/room_service.dart
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/room_rules.dart';

class RoomService {
  RoomService._();
  static final instance = RoomService._();

  final _rooms = FirebaseFirestore.instance.collection('rooms');
  final _auth = FirebaseAuth.instance;

  Future<DocumentSnapshot<Map<String, dynamic>>> getRoom(String roomId) {
    return _rooms.doc(roomId).get();
  }

  Future<void> updateRules(String roomId, RoomRules rules) async {
    await _rooms.doc(roomId).update(rules.toMap());
  }

  /// Enable or disable screenshot protection
  Future<void> setScreenshotProtection(String roomId, bool enabled) async {
    await _rooms.doc(roomId).update({
      'screenshotProtection': enabled,
    });
  }

  /// Set room auto-delete after N days (null = never)
  Future<void> setRoomExpiration(String roomId, int? days) async {
    await _rooms.doc(roomId).update({
      'autoDeleteAfterDays': days,
      // Optionally store an absolute expiry timestamp
      'expiresAt': days == null
          ? null
          : Timestamp.fromDate(
              DateTime.now().add(Duration(days: days)),
            ),
    });
  }

  /// Generate a transfer key so the owner can give control to someone else.
  ///
  /// - Only current owner can generate it
  /// - Key is a 6 digits string (e.g. "483920")
  Future<String> generateTransferKey(String roomId) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final doc = await _rooms.doc(roomId).get();
    final data = doc.data() ?? {};
    final ownerId = data['ownerId'] as String?;

    if (ownerId != user.uid) {
      throw Exception('Only room owner can generate transfer key');
    }

    final rng = Random.secure();
    final key = rng.nextInt(999999).toString().padLeft(6, '0');

    await _rooms.doc(roomId).update({
      'transferKey': key,
      'transferKeyEnabled': true,
      'transferKeyCreatedAt': FieldValue.serverTimestamp(),
    });

    return key;
  }

  /// Accept a transfer key: current user becomes the new owner.
  ///
  /// - The user must be member of the room
  /// - The key must match the saved transferKey
  Future<void> acceptTransferKey(String roomId, String key) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not authenticated');
    }

    final doc = await _rooms.doc(roomId).get();
    final data = doc.data() ?? {};

    final savedKey = data['transferKey'] as String?;
    final transferEnabled = data['transferKeyEnabled'] == true;

    final List membersIds = (data['membersIds'] as List?) ?? const [];

    if (!membersIds.contains(user.uid)) {
      throw Exception('You must be a member of this room to take ownership');
    }

    if (!transferEnabled || savedKey == null) {
      throw Exception('Transfer key is not enabled for this room');
    }

    if (savedKey != key) {
      throw Exception('Invalid transfer key');
    }

    // Transfer ownership
    await _rooms.doc(roomId).update({
      'ownerId': user.uid,
      'transferKey': null,
      'transferKeyEnabled': false,
      'transferKeyCreatedAt': null,
    });
  }

  /// Toggle the experimental secure presence mode
  Future<void> setSecurePresenceMode(
      String roomId, bool enabled) async {
    await _rooms.doc(roomId).update({
      'securePresenceModeExperimental': enabled,
    });
  }
}
