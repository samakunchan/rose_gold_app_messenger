import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/security/domain/entities/room_member_trust_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/repositories/security_repository.dart';

class GetRoomMembersTrustScoresUseCase {
  const new(this.repository);

  final SecurityRepository repository;

  Future<Either<Failure, List<RoomMemberTrustEntity>>> call({required String roomId}) =>
      repository.getRoomMembersTrustScores(roomId: roomId);
}
