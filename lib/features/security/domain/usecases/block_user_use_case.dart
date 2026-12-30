import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/security/domain/repositories/security_repository.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/params.dart';

class BlockUserUseCase {
  new(this.repository);

  final SecurityRepository repository;

  Future<Either<Failure, bool>> call(BlockUserParams params) async {
    return await repository.blockUser(params: params);
  }
}
