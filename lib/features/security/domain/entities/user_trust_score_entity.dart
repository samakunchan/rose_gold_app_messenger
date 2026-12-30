import 'package:equatable/equatable.dart';

class UserTrustScoreEntity extends Equatable {
  const new({
    required this.userId,
    required this.trustLevel,
    this.cleanMessagesStreak = 0,
    this.infractionsCount = 0,
    this.restrictedUntil,
    this.lastReason,
    this.recoveryThreshold = 5,
  });

  final String userId;
  final int trustLevel;
  final int cleanMessagesStreak;
  final int infractionsCount;
  final DateTime? restrictedUntil;
  final String? lastReason;
  final int recoveryThreshold;

  @override
  List<Object?> get props => <Object?>[
    userId,
    trustLevel,
    cleanMessagesStreak,
    infractionsCount,
    restrictedUntil,
    lastReason,
    recoveryThreshold,
  ];
}
