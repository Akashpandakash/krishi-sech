/// Mirrors the backend's broadcast categories, plus `cropTask` for the
/// reminders the app raises locally. An unrecognised server category maps to
/// `general` rather than being dropped — the operator's own title and body
/// carry the meaning, so only the icon degrades.
enum AppNotificationType {
  weather,
  cropTask,
  market,
  advisory,
  maintenance,
  general,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.createdAt,
    this.title,
    this.message,
    this.deepLink,
    this.isRead = false,
  });

  final String id;
  final AppNotificationType type;
  final DateTime createdAt;

  /// Operator-authored text from a broadcast. Null for locally raised
  /// reminders, which resolve their text from the ARB catalogue instead —
  /// see `AppNotificationText`.
  final String? title;
  final String? message;

  /// In-app route to open on tap, or null for a plain notification.
  final String? deepLink;

  final bool isRead;

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    type: type,
    createdAt: createdAt,
    title: title,
    message: message,
    deepLink: deepLink,
    isRead: isRead ?? this.isRead,
  );
}
