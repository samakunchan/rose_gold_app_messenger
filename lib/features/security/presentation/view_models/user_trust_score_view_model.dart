import 'package:rose_gold_app_messenger/features/security/domain/entities/user_trust_score_entity.dart';

class UserTrustScoreViewModel {
  new(this._entity);

  final UserTrustScoreEntity _entity;

  UserTrustScoreEntity get entity => _entity;

  String get userId => _entity.userId;
  int get trustLevel => _entity.trustLevel.clamp(1, 5);
  int get cleanMessagesStreak => _entity.cleanMessagesStreak;
  int get infractionsCount => _entity.infractionsCount;
  DateTime? get restrictedUntil => _entity.restrictedUntil;
  String? get lastReason => _entity.lastReason;
  int get recoveryThreshold => _entity.recoveryThreshold;

  bool get isLowTrust => trustLevel <= 2;

  bool get isRestrictedNow {
    final DateTime? until = restrictedUntil;
    if (trustLevel != 1 || until == null) {
      return false;
    }
    return until.toUtc().isAfter(DateTime.now().toUtc());
  }

  String get remainingRestrictionLabel {
    final DateTime? until = restrictedUntil;
    if (until == null) {
      return '24h';
    }
    final Duration diff = until.toUtc().difference(DateTime.now().toUtc());
    if (diff.isNegative || diff.inMinutes <= 0) {
      return '1 min';
    }
    final int hours = diff.inHours;
    final int minutes = diff.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes.toString().padLeft(2, '0')}min';
    }
    return '$minutes min';
  }

  String get levelName => switch (trustLevel) {
    5 => 'Confiant',
    4 => 'Fiable',
    3 => 'Modéré',
    2 => 'Fragile',
    _ => 'Pas du tout confiant',
  };

  String get fullLevelTitle => 'Niveau $trustLevel / 5 · $levelName';

  String get settingsSubtitle {
    if (isRestrictedNow) {
      return 'Niveau 1 / 5 · Envois bloqués ($remainingRestrictionLabel restants)';
    }
    return fullLevelTitle;
  }

  bool get isWarningLevelTwo => trustLevel == 2 && !isRestrictedNow;

  String get statusExplanation {
    if (isRestrictedNow) {
      return 'Suite à plusieurs manquements aux règles, l’envoi de messages et d’invitations est suspendu pendant encore $remainingRestrictionLabel.';
    }
    if (trustLevel == 5) {
      return 'Votre compte bénéficie du niveau de confiance maximal.';
    }
    if (trustLevel == 2) {
      return 'Dernier avertissement avant blocage de 24h (Niveau 1). Échangez des messages sains pour remonter '
          '($cleanMessagesStreak/$recoveryThreshold messages sains vers le Niveau 3).';
    }
    return 'Envoyez des messages respectueux dans vos salons protégés pour remonter progressivement '
        '($cleanMessagesStreak/$recoveryThreshold messages sains vers le Niveau ${trustLevel + 1}).';
  }

  String get levelTwoWarningBannerText =>
      'Avertissement (Niveau 2/5) : au prochain écart, vos envois seront bloqués pendant 24h.';

  String get blockedChatInputText =>
      'Indice de confiance Niveau 1 : envoi de messages suspendu ($remainingRestrictionLabel restants).';

  String get blockedInvitationText =>
      'Indice de confiance Niveau 1 : envoi d’invitations suspendu ($remainingRestrictionLabel restants).';
}
