import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/security/domain/repositories/security_repository.dart';
import 'package:rose_gold_app_messenger/features/security/domain/usecases/params.dart';

class ReportInvitationUseCase {
  new(this.repository);

  final SecurityRepository repository;

  Future<Either<Failure, bool>> call(ReportInvitationParams params) async {
    return await repository.reportInvitation(params: params);
  }
}
