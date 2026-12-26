import 'dart:async';

import 'package:dart_either/dart_either.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/domain/usecases/rotate_room_key_for_new_member_use_case.dart';
import 'package:rose_gold_app_messenger/features/core/errors/failures.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/entities/inviter_entity.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/entities/room_entity.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/entities/room_invitation_entity.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/entities/user_profile_entity.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/repositories/room_invitation_repository.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/usecases/accept_invitation_use_case.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/usecases/decline_invitation_use_case.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/usecases/params.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/usecases/receive_invitation_use_case.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/usecases/search_user_by_tag_use_case.dart';
import 'package:rose_gold_app_messenger/features/rooms/domain/usecases/send_invitation_use_case.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/signals/room_invitations_signals.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/signals/rooms_signals.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/view_models/room_invitation_view_model.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/widgets/main/invitation_notification_sheet.dart';
import 'package:rose_gold_app_messenger/features/settings/data/datasources/invitation_notifications_data_source.dart';
import 'package:rose_gold_app_messenger/features/settings/data/repositories/invitation_notifications_repository_impl.dart';
import 'package:rose_gold_app_messenger/features/settings/domain/repositories/invitation_notifications_repository.dart';
import 'package:rose_gold_app_messenger/features/settings/domain/use_cases/set_invitation_notifications_use_case.dart';
import 'package:rose_gold_app_messenger/features/settings/presentation/signals/invitation_notifications_signals.dart';

class _FakeInvitationNotificationsDataSource implements InvitationNotificationsDataSource {
  bool storedValue = true;

  @override
  bool getSavedEnabled() => storedValue;

  @override
  Future<bool> setEnabled({required bool enabled}) async {
    return storedValue = enabled;
  }
}

class _FakeRoomInvitationRepository implements RoomInvitationRepository {
  final StreamController<List<RoomInvitationEntity>> controller = StreamController<List<RoomInvitationEntity>>.broadcast();
  int streamListenCount = 0;

  @override
  Stream<List<RoomInvitationEntity>> receivedInvitationsStream() {
    streamListenCount++;
    return controller.stream;
  }

  @override
  Future<Either<Failure, bool>> acceptInvitation({required InvitationParams params}) async => const Right<Failure, bool>(true);

  @override
  Future<Either<Failure, bool>> declineInvitation({required InvitationParams params}) async => const Right<Failure, bool>(true);

  @override
  Future<Either<Failure, UserProfileEntity?>> searchUserByTag({required SearchUserByTagParams params}) async =>
      const Right<Failure, UserProfileEntity?>(null);

  @override
  Future<Either<Failure, bool>> sendInvitation({required SendInvitationParams params}) async => const Right<Failure, bool>(true);
}

class _FakeRoomsSignals implements RoomsSignals {
  @override
  Future<void> getRooms() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRotateRoomKeyUseCase implements RotateRoomKeyForNewMemberUseCase {
  @override
  Future<Either<Failure, void>> call({required String roomId, required String newMemberId}) async {
    return const Right<Failure, void>(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

RoomInvitationEntity _makeInvitation({
  required String id,
  String roomName = 'Salon Secret',
  String inviterUsername = 'Alice',
}) {
  return RoomInvitationEntity(
    id: id,
    roomId: 'room-$id',
    inviterId: 'inviter-1',
    invitedUserId: 'user-1',
    createdAt: '2026-11-29T10:00:00Z',
    updatedAt: '2026-11-29T10:00:00Z',
    status: 'pending',
    inviter: InviterEntity(id: 'inviter-1', username: inviterUsername, userTag: 'alice01'),
    room: RoomEntity(
      id: 'room-$id',
      name: roomName,
      createdBy: 'inviter-1',
      createdAt: '2026-11-29T10:00:00Z',
      updatedAt: '2026-11-29T10:00:00Z',
    ),
  );
}

void main() {
  test('InvitationNotificationsSignals loads initial state and persists updates', () async {
    final _FakeInvitationNotificationsDataSource dataSource = _FakeInvitationNotificationsDataSource()..storedValue = true;
    final InvitationNotificationsRepository repository = InvitationNotificationsRepositoryImpl(dataSource: dataSource);
    final InvitationNotificationsSignals signals = InvitationNotificationsSignals(
      setInvitationNotificationsUseCase: SetInvitationNotificationsUseCase(repository),
      repository: repository,
    );

    expect(signals.isEnabled.value, isTrue);

    await signals.setEnabled(enabled: false);
    expect(signals.isEnabled.value, isFalse);
    expect(dataSource.storedValue, isFalse);

    await signals.setEnabled(enabled: true);
    expect(signals.isEnabled.value, isTrue);
    expect(dataSource.storedValue, isTrue);
  });

  test('RoomInvitationsSignals ignores initial snapshot, avoids duplicate listeners, and emits new invitations', () async {
    final _FakeRoomInvitationRepository repository = _FakeRoomInvitationRepository();
    final RoomInvitationsSignals signals = RoomInvitationsSignals(
      sendInvitationUseCase: SendInvitationUseCase(repository),
      acceptInvitationUseCase: AcceptInvitationUseCase(repository),
      declineInvitationUseCase: DeclineInvitationUseCase(repository),
      receiveInvitationUseCase: ReceiveInvitationUseCase(repository),
      searchUserByTagUseCase: SearchUserByTagUseCase(repository),
      roomsSignals: _FakeRoomsSignals(),
      rotateRoomKeyForNewMemberUseCase: _FakeRotateRoomKeyUseCase(),
    );

    final List<RoomInvitationViewModel> emittedNotifications = <RoomInvitationViewModel>[];
    final StreamSubscription<RoomInvitationViewModel> sub = signals.incomingInvitations.listen(emittedNotifications.add);

    await signals.receiveInvitation(invitedUserId: 'user-1');
    // Un second appel pour le même utilisateur ne doit pas recréer d'abonnement
    await signals.receiveInvitation(invitedUserId: 'user-1');
    expect(repository.streamListenCount, equals(1));

    // 1. Premier snapshot initial : inv-1 existait déjà -> pas de notification
    repository.controller.add(<RoomInvitationEntity>[_makeInvitation(id: 'inv-1')]);
    await Future<void>.delayed(Duration.zero);
    expect(signals.invitations.value.length, equals(1));
    expect(emittedNotifications, isEmpty);

    // 2. Nouvelle invitation inv-2 -> notification émise uniquement pour inv-2
    repository.controller.add(<RoomInvitationEntity>[
      _makeInvitation(id: 'inv-1'),
      _makeInvitation(id: 'inv-2', roomName: 'Équipe Rose Gold'),
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(emittedNotifications.length, equals(1));
    expect(emittedNotifications.first.id, equals('inv-2'));
    expect(emittedNotifications.first.roomName, equals('Équipe Rose Gold'));

    // 3. Si inv-2 disparaît (refusée) puis revient plus tard (ré-invitation upsert), elle notifie à nouveau
    repository.controller.add(<RoomInvitationEntity>[_makeInvitation(id: 'inv-1')]);
    await Future<void>.delayed(Duration.zero);

    repository.controller.add(<RoomInvitationEntity>[
      _makeInvitation(id: 'inv-1'),
      _makeInvitation(id: 'inv-2', roomName: 'Équipe Rose Gold'),
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(emittedNotifications.length, equals(2));
    expect(emittedNotifications.last.id, equals('inv-2'));

    await sub.cancel();
    await signals.stopListening();
    await repository.controller.close();
  });

  testWidgets('InvitationNotificationSheet displays content and returns selected actions', (WidgetTester tester) async {
    final RoomInvitationViewModel viewModel = RoomInvitationViewModel(
      _makeInvitation(id: 'inv-42', roomName: 'Salon VIP', inviterUsername: 'Camille'),
    );

    InvitationNotificationAction? returnedAction;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return ElevatedButton(
                onPressed: () async {
                  returnedAction = await InvitationNotificationSheet.show(
                    context: context,
                    invitation: viewModel,
                  );
                },
                child: const Text('Ouvrir'),
              );
            },
          ),
        ),
      ),
    );

    // Test 1 : Accepter
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle invitation'), findsOneWidget);
    expect(find.textContaining('@alice01 vous invite à rejoindre le salon « Salon VIP »'), findsOneWidget);
    expect(find.text('Accepter'), findsOneWidget);
    expect(find.text('Refuser'), findsOneWidget);
    expect(find.text('Voir l’invitation'), findsOneWidget);

    await tester.tap(find.text('Accepter'));
    await tester.pumpAndSettle();
    expect(returnedAction, equals(InvitationNotificationAction.accept));

    // Test 2 : Voir l'invitation
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voir l’invitation'));
    await tester.pumpAndSettle();
    expect(returnedAction, equals(InvitationNotificationAction.viewInvitation));
  });
}
