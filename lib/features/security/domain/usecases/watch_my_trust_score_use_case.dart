import 'package:rose_gold_app_messenger/features/security/domain/entities/user_trust_score_entity.dart';
import 'package:rose_gold_app_messenger/features/security/domain/repositories/security_repository.dart';

class WatchMyTrustScoreUseCase {
  const new(this.repository);

  final SecurityRepository repository;

  Stream<UserTrustScoreEntity?> call() => repository.watchMyTrustScore();
}
