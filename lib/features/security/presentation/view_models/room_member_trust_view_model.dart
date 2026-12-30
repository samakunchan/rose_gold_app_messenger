import 'package:rose_gold_app_messenger/features/security/domain/entities/room_member_trust_entity.dart';

class RoomMemberTrustViewModel {
  new(this._entity, {required this.isCurrentUser});

  final RoomMemberTrustEntity _entity;
  final bool isCurrentUser;

  RoomMemberTrustEntity get entity => _entity;

  String get userId => _entity.userId;
  String get username {
    final String? raw = _entity.username?.trim();
    if (raw != null && raw.isNotEmpty) {
      return raw;
    }
    return 'Utilisateur';
  }

  String? get userTag => _entity.userTag;
  String? get avatarUrl => _entity.avatarUrl;
  String get role => _entity.role;
  bool get isOwner => _entity.role == 'owner';
  int get trustLevel => _entity.trustLevel.clamp(1, 5);
  int get cleanMessagesStreak => _entity.cleanMessagesStreak;
  int get recoveryThreshold => _entity.recoveryThreshold;

  bool get isRestrictedNow {
    final DateTime? until = _entity.restrictedUntil;
    if (trustLevel != 1 || until == null) {
      return false;
    }
    return until.toUtc().isAfter(DateTime.now().toUtc());
  }

  String get displaySubtitle {
    final List<String> parts = <String>[
      if (userTag != null && userTag!.trim().isNotEmpty) '@${userTag!.trim()}',
      if (isOwner) 'Propriétaire',
      if (isCurrentUser) 'Moi',
    ];
    return parts.join(' · ');
  }

  String get levelLabel {
    final String progressSuffix = (trustLevel < 5 && !isRestrictedNow) ? ' ($cleanMessagesStreak/$recoveryThreshold)' : '';
    return switch (trustLevel) {
      5 => 'Niveau 5 · Confiant',
      4 => 'Niveau 4 · Fiable$progressSuffix',
      3 => 'Niveau 3 · Modéré$progressSuffix',
      2 => 'Niveau 2 · Fragile$progressSuffix',
      _ => isRestrictedNow ? 'Niveau 1 · Bloqué 24h' : 'Niveau 1 · Pas du tout confiant$progressSuffix',
    };
  }
}
