import 'package:equatable/equatable.dart';

class RoomMemberTrustEntity extends Equatable {
  const new({
    required this.userId,
    required this.role,
    required this.trustLevel,
    this.username,
    this.userTag,
    this.avatarUrl,
    this.restrictedUntil,
  });

  final String userId;
  final String? username;
  final String? userTag;
  final String? avatarUrl;
  final String role;
  final int trustLevel;
  final DateTime? restrictedUntil;

  RoomMemberTrustEntity copyWith({
    int? trustLevel,
    DateTime? restrictedUntil,
    bool clearRestrictedUntil = false,
  }) {
    return RoomMemberTrustEntity(
      userId: userId,
      username: username,
      userTag: userTag,
      avatarUrl: avatarUrl,
      role: role,
      trustLevel: trustLevel ?? this.trustLevel,
      restrictedUntil: clearRestrictedUntil ? null : (restrictedUntil ?? this.restrictedUntil),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    userId,
    username,
    userTag,
    avatarUrl,
    role,
    trustLevel,
    restrictedUntil,
  ];
}
