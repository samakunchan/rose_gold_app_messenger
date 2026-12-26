enum NotificationStatus {
  notificationsOn(dbValue: 'NOTIFICATIONS_ON'),
  notificationsOff(dbValue: 'NOTIFICATIONS_OFF');

  new({required this.dbValue});

  final String dbValue;

  bool get isEnabled => this == .notificationsOn;

  static NotificationStatus fromEnabled({required bool enabled}) {
    return enabled ? .notificationsOn : .notificationsOff;
  }
}
