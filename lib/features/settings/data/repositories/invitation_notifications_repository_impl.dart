import 'package:dart_either/dart_either.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/settings/data/datasources/invitation_notifications_data_source.dart';
import 'package:rose_gold_app_messenger/features/settings/domain/repositories/invitation_notifications_repository.dart';

class InvitationNotificationsRepositoryImpl implements InvitationNotificationsRepository {
  new({required this.dataSource});

  final InvitationNotificationsDataSource dataSource;

  @override
  Future<Either<Failure, bool>> setEnabled({required bool enabled}) async {
    try {
      final bool saved = await dataSource.setEnabled(enabled: enabled);
      return Right<Failure, bool>(saved);
    } on Exception {
      return const Left<Failure, bool>(SettingsFailure());
    }
  }

  @override
  bool getSavedEnabled() {
    return dataSource.getSavedEnabled();
  }
}
