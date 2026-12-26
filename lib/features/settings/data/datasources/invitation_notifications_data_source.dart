import 'package:shared_preferences/shared_preferences.dart';

abstract class InvitationNotificationsDataSource {
  Future<bool> setEnabled({required bool enabled});
  bool getSavedEnabled();
}

class InvitationNotificationsDataSourceImpl implements InvitationNotificationsDataSource {
  new({required this.preferences});

  static const String _invitationNotificationsKey = 'local_invitation_notifications';
  final SharedPreferencesWithCache preferences;

  @override
  Future<bool> setEnabled({required bool enabled}) async {
    await preferences.setBool(_invitationNotificationsKey, enabled);
    return enabled;
  }

  @override
  bool getSavedEnabled() {
    return preferences.getBool(_invitationNotificationsKey) ?? true;
  }
}
