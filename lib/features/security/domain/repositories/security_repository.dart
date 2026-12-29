import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/blocked_user_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/room_member_trust_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/room_security_bot_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/user_trust_score_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/params.dart';

abstract class SecurityRepository {
  Stream<RoomSecurityBotEntity?> watchRoomSecurityBot({required String roomId});
  Stream<UserTrustScoreEntity?> watchMyTrustScore();
  Future<Either<Failure, List<RoomMemberTrustEntity>>> getRoomMembersTrustScores({required String roomId});
  Future<Either<Failure, bool>> setMemberTrustLevel({required SetMemberTrustLevelParams params});
  Future<Either<Failure, bool>> setRoomSecurityBotEnabled({required SetRoomSecurityBotParams params});
  Future<Either<Failure, List<BlockedUserEntity>>> getBlockedUsers();
  Future<Either<Failure, bool>> blockUser({required BlockUserParams params});
  Future<Either<Failure, bool>> unblockUser({required UnblockUserParams params});
  Future<Either<Failure, bool>> reportInvitation({required ReportInvitationParams params});
  Future<Either<Failure, bool>> reportRoom({required ReportRoomParams params});
  Future<Either<Failure, bool>> reportMessage({required ReportMessageParams params});
}
