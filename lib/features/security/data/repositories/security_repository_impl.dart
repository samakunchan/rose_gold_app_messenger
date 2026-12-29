import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/security/data/datasources/security_remote_data_source.dart';
import 'package:rose_gold_app_messenger/features/security/data/models/blocked_user_model.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/blocked_user_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/room_member_trust_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/room_security_bot_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/user_trust_score_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/repositories/security_repository.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/params.dart';

class SecurityRepositoryImpl implements SecurityRepository {
  new({required this.remoteDataSource});

  final SecurityRemoteDataSource remoteDataSource;

  @override
  Stream<RoomSecurityBotEntity?> watchRoomSecurityBot({required String roomId}) {
    return remoteDataSource.watchRoomSecurityBot(roomId: roomId);
  }

  @override
  Stream<UserTrustScoreEntity?> watchMyTrustScore() {
    return remoteDataSource.watchMyTrustScore();
  }

  @override
  Future<Either<Failure, List<RoomMemberTrustEntity>>> getRoomMembersTrustScores({required String roomId}) async {
    try {
      final List<RoomMemberTrustEntity> items = await remoteDataSource.getRoomMembersTrustScores(roomId: roomId);
      return Right<Failure, List<RoomMemberTrustEntity>>(items);
    } on Object catch (e) {
      return Left<Failure, List<RoomMemberTrustEntity>>(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> setMemberTrustLevel({required SetMemberTrustLevelParams params}) async {
    try {
      final bool res = await remoteDataSource.setMemberTrustLevel(
        roomId: params.roomId,
        targetUserId: params.targetUserId,
        trustLevel: params.trustLevel,
      );
      return Right<Failure, bool>(res);
    } on Object catch (e) {
      return Left<Failure, bool>(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> setRoomSecurityBotEnabled({required SetRoomSecurityBotParams params}) async {
    try {
      final bool res = await remoteDataSource.setRoomSecurityBotEnabled(
        roomId: params.roomId,
        enabled: params.enabled,
      );
      return Right<Failure, bool>(res);
    } on Object catch (e) {
      return Left<Failure, bool>(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<BlockedUserEntity>>> getBlockedUsers() async {
    try {
      final List<BlockedUserModel> models = await remoteDataSource.getBlockedUsers();
      return Right<Failure, List<BlockedUserEntity>>(
        models.map((BlockedUserModel m) => m.toEntity()).toList(),
      );
    } on Object catch (e) {
      return Left<Failure, List<BlockedUserEntity>>(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> blockUser({required BlockUserParams params}) async {
    try {
      final bool res = await remoteDataSource.blockUser(blockedUserId: params.blockedUserId);
      return Right<Failure, bool>(res);
    } on Object catch (e) {
      return Left<Failure, bool>(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> unblockUser({required UnblockUserParams params}) async {
    try {
      final bool res = await remoteDataSource.unblockUser(blockedUserId: params.blockedUserId);
      return Right<Failure, bool>(res);
    } on Object catch (e) {
      return Left<Failure, bool>(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> reportInvitation({required ReportInvitationParams params}) async {
    try {
      final bool res = await remoteDataSource.reportInvitation(
        reportedUserId: params.reportedUserId,
        roomId: params.roomId,
        invitationId: params.invitationId,
        reason: params.reason,
        details: params.details,
        blockUser: params.blockUser,
      );
      return Right<Failure, bool>(res);
    } on Object catch (e) {
      return Left<Failure, bool>(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> reportRoom({required ReportRoomParams params}) async {
    try {
      final bool res = await remoteDataSource.reportRoom(
        reportedUserId: params.reportedUserId,
        roomId: params.roomId,
        reason: params.reason,
        details: params.details,
        blockOwner: params.blockOwner,
      );
      return Right<Failure, bool>(res);
    } on Object catch (e) {
      return Left<Failure, bool>(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> reportMessage({required ReportMessageParams params}) async {
    try {
      final bool res = await remoteDataSource.reportMessage(
        reportedUserId: params.reportedUserId,
        roomId: params.roomId,
        messageId: params.messageId,
        reason: params.reason,
        reportedContent: params.reportedContent,
        details: params.details,
        blockUser: params.blockUser,
      );
      return Right<Failure, bool>(res);
    } on Object catch (e) {
      return Left<Failure, bool>(ServerFailure(message: e.toString()));
    }
  }
}
