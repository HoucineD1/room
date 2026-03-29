// lib/models/room_rules.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class RoomRules {
  final bool allowText;
  final bool allowImages;
  final bool allowVoice;
  final bool allowCalls;
  final bool allowLive;

  // NEW
  final bool screenshotProtection;
  final int? autoDeleteAfterDays; // room expiration (null = never)
  final bool transferKeyEnabled;
  final bool securePresenceModeExperimental; // future feature

  const RoomRules({
    this.allowText = true,
    this.allowImages = true,
    this.allowVoice = false,
    this.allowCalls = false,
    this.allowLive = false,
    this.screenshotProtection = false,
    this.autoDeleteAfterDays,
    this.transferKeyEnabled = false,
    this.securePresenceModeExperimental = false,
  });

  factory RoomRules.fromMap(Map<String, dynamic>? data) {
    final map = data ?? {};
    return RoomRules(
      allowText: map['allowText'] == true,
      allowImages: map['allowImages'] == true,
      allowVoice: map['allowVoice'] == true,
      allowCalls: map['allowCalls'] == true,
      allowLive: map['allowLive'] == true,
      screenshotProtection: map['screenshotProtection'] == true,
      autoDeleteAfterDays: (map['autoDeleteAfterDays'] as int?),
      transferKeyEnabled: map['transferKeyEnabled'] == true,
      securePresenceModeExperimental:
          map['securePresenceModeExperimental'] == true,
    );
  }

  factory RoomRules.fromDocument(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    return RoomRules.fromMap(doc.data());
  }

  RoomRules copyWith({
    bool? allowText,
    bool? allowImages,
    bool? allowVoice,
    bool? allowCalls,
    bool? allowLive,
    bool? screenshotProtection,
    int? autoDeleteAfterDays,
    bool removeAutoDeleteAfterDays = false,
    bool? transferKeyEnabled,
    bool? securePresenceModeExperimental,
  }) {
    return RoomRules(
      allowText: allowText ?? this.allowText,
      allowImages: allowImages ?? this.allowImages,
      allowVoice: allowVoice ?? this.allowVoice,
      allowCalls: allowCalls ?? this.allowCalls,
      allowLive: allowLive ?? this.allowLive,
      screenshotProtection:
          screenshotProtection ?? this.screenshotProtection,
      autoDeleteAfterDays: removeAutoDeleteAfterDays
          ? null
          : (autoDeleteAfterDays ?? this.autoDeleteAfterDays),
      transferKeyEnabled: transferKeyEnabled ?? this.transferKeyEnabled,
      securePresenceModeExperimental:
          securePresenceModeExperimental ??
              this.securePresenceModeExperimental,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'allowText': allowText,
      'allowImages': allowImages,
      'allowVoice': allowVoice,
      'allowCalls': allowCalls,
      'allowLive': allowLive,
      'screenshotProtection': screenshotProtection,
      'autoDeleteAfterDays': autoDeleteAfterDays,
      'transferKeyEnabled': transferKeyEnabled,
      'securePresenceModeExperimental': securePresenceModeExperimental,
    };
  }
}
