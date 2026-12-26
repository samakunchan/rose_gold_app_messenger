import 'dart:async';
import 'dart:collection';

import 'package:material_ui/material_ui.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/signals/chat_signals.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/view_models/message_view_model.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_app_bar.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_input_field.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_message_context_menu.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_messages_list.dart';
import 'package:rose_gold_app_messenger/features/chat/presentation/widgets/chat_pinned_message_banner.dart';
import 'package:rose_gold_app_messenger/features/core/di/injection_container.dart';
import 'package:rose_gold_app_messenger/features/moderation/presentation/signals/moderation_signals.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/signals/room_invitations_signals.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/view_models/room_invitation_view_model.dart';
import 'package:rose_gold_app_messenger/features/rooms/presentation/widgets/main/invitation_notification_sheet.dart';
import 'package:rose_gold_app_messenger/features/settings/presentation/signals/invitation_notifications_signals.dart';
import 'package:rose_gold_app_messenger/themes/themes_all_export.dart';
import 'package:signals_flutter/signals_flutter.dart';

class ChatScreen extends StatefulWidget {
  const new({required this.roomId, required this.roomName, this.peerPublicKeyBase64, super.key});

  final String roomId;
  final String roomName;
  final String? peerPublicKeyBase64;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  late final ChatSignals _chatSignals;
  StreamSubscription<RoomInvitationViewModel>? _invitationSubscription;
  final Queue<RoomInvitationViewModel> _pendingInvitationsQueue = Queue<RoomInvitationViewModel>();
  bool _isInvitationSheetOpen = false;

  @override
  void initState() {
    super.initState();
    _chatSignals = kGetIt<ChatSignals>();
    unawaited(kGetIt<ModerationSignals>().fetchBlockedUsers());
    unawaited(_chatSignals.initializeKeys());
    _chatSignals.subscribeToRoom(roomId: widget.roomId, peerPublicKeyBase64: widget.peerPublicKeyBase64);

    if (kGetIt.isRegistered<RoomInvitationsSignals>()) {
      _invitationSubscription = kGetIt<RoomInvitationsSignals>().incomingInvitations.listen(_onIncomingInvitation);
    }
  }

  @override
  void dispose() {
    unawaited(_invitationSubscription?.cancel());
    unawaited(_chatSignals.dispose());
    _scrollController.dispose();
    super.dispose();
  }

  void _onIncomingInvitation(RoomInvitationViewModel invitation) {
    if (!mounted) {
      return;
    }

    final bool notificationsEnabled = !kGetIt.isRegistered<InvitationNotificationsSignals>() ||
        kGetIt<InvitationNotificationsSignals>().isEnabled.value;

    if (!notificationsEnabled) {
      return;
    }

    if (ModalRoute.of(context)?.isCurrent != true) {
      return;
    }

    _pendingInvitationsQueue.add(invitation);
    if (!_isInvitationSheetOpen) {
      unawaited(_processInvitationQueue());
    }
  }

  Future<void> _processInvitationQueue() async {
    if (_isInvitationSheetOpen) {
      return;
    }

    _isInvitationSheetOpen = true;
    final RoomInvitationsSignals invitationsSignals = kGetIt<RoomInvitationsSignals>();

    while (_pendingInvitationsQueue.isNotEmpty) {
      if (!mounted) {
        break;
      }

      final RoomInvitationViewModel invitation = _pendingInvitationsQueue.removeFirst();

      final bool stillPending = invitationsSignals.invitations.value.any(
        (RoomInvitationViewModel item) => item.id == invitation.id,
      );
      if (!stillPending || ModalRoute.of(context)?.isCurrent != true) {
        continue;
      }

      final InvitationNotificationAction? action = await InvitationNotificationSheet.show(
        context: context,
        invitation: invitation,
      );

      if (!mounted || action == null) {
        continue;
      }

      switch (action) {
        case .accept:
          await invitationsSignals.acceptInvitation(invitationId: invitation.id);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Vous avez rejoint « ${invitation.roomName} » !'),
                behavior: .floating,
              ),
            );
          }
        case .decline:
          await invitationsSignals.declineInvitation(invitationId: invitation.id);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Invitation refusée.'),
                behavior: .floating,
              ),
            );
          }
        case .viewInvitation:
          _pendingInvitationsQueue.clear();
          Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
          _isInvitationSheetOpen = false;
          return;
      }
    }

    _isInvitationSheetOpen = false;
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(0, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ChatAppBar(roomId: widget.roomId, roomName: widget.roomName),
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            Column(
              children: <Widget>[
                const ChatPinnedMessageBanner(),
                Expanded(
                  child: SignalBuilder(
                    builder: (_) {
                      final bool isLoading = _chatSignals.isLoading.value;
                      final List<MessageViewModel> messages = _chatSignals.messages.value;

                      if (isLoading && messages.isEmpty) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      return ChatMessagesList(messages: messages, scrollController: _scrollController);
                    },
                  ),
                ),
                SignalBuilder(
                  builder: (_) {
                    final String? typingText = _chatSignals.typingIndicatorText;
                    if (typingText == null) {
                      return const SizedBox.shrink();
                    }
                    final ThemeData theme = Theme.of(context);
                    return Container(
                      width: .infinity,
                      padding: .symmetric(
                        horizontal: AppSpacing.spaceMd.value,
                        vertical: AppSpacing.spaceXs.value,
                      ),
                      child: Row(
                        spacing: AppSpacing.spaceXs.value,
                        children: <Widget>[
                          Icon(
                            Icons.edit_note_rounded,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                          Expanded(
                            child: Text(
                              typingText,
                              maxLines: 1,
                              overflow: .ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontStyle: .italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                ChatInputField(
                  roomId: widget.roomId,
                  peerPublicKeyBase64: widget.peerPublicKeyBase64,
                  onMessageSent: _scrollToBottom,
                ),
              ],
            ),
            const ChatMessageContextMenu(),
          ],
        ),
      ),
    );
  }
}
