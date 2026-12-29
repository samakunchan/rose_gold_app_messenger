import 'package:rose_gold_app_messenger/features/security/domain/entities/room_security_bot_entity.dart';

class RoomSecurityBotViewModel {
  new(this._entity);

  final RoomSecurityBotEntity _entity;

  RoomSecurityBotEntity get entity => _entity;

  String get roomId => _entity.roomId;
  bool get isEnabled => _entity.isEnabled;
  int get cleanMessagesCount => _entity.cleanMessagesCount;
  bool get autoDisabled => _entity.autoDisabled;
  int get cleanThreshold => _entity.cleanThreshold;

  String get appBarTooltip => 'Bot de sécurité actif';

  String get settingsDescription {
    if (isEnabled) {
      return 'Analyse les messages en arrière-plan et supprime automatiquement les propos inappropriés. '
          'Progression : $cleanMessagesCount/$cleanThreshold messages sains consécutifs avant désactivation auto.';
    }
    if (autoDisabled) {
      return 'Désactivé automatiquement après $cleanThreshold messages sains consécutifs. Vous pouvez le réactiver à tout moment.';
    }
    return 'Désactivé manuellement. Le salon fonctionne en chiffrement Zero-Knowledge strict sans modération automatique.';
  }
}
