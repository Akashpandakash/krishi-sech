import 'package:flutter/widgets.dart';
import 'package:krishi_sech/features/notifications/domain/entities/app_notification.dart';
import 'package:krishi_sech/l10n/l10n.dart';

/// Resolves the text to show for one notification.
///
/// Broadcasts carry their own title and body, written by an operator in the
/// language they targeted, so those are shown verbatim — they are free text
/// and have no ARB key. Locally raised reminders carry none, and fall back to
/// the translated strings for their type.
extension AppNotificationText on AppNotification {
  String resolvedTitle(BuildContext context) {
    final serverTitle = title?.trim();
    if (serverTitle != null && serverTitle.isNotEmpty) return serverTitle;
    return switch (type) {
      AppNotificationType.weather => context.l10n.notificationWeatherTitle,
      AppNotificationType.cropTask => context.l10n.notificationCropTaskTitle,
      AppNotificationType.market => context.l10n.notificationMarketTitle,
      // No ARB key exists for the broadcast-only categories: they always
      // arrive with operator text, so this is a last resort rather than a
      // translation gap.
      AppNotificationType.advisory ||
      AppNotificationType.maintenance ||
      AppNotificationType.general => context.l10n.notifications,
    };
  }

  String resolvedMessage(BuildContext context) {
    final serverMessage = message?.trim();
    if (serverMessage != null && serverMessage.isNotEmpty) return serverMessage;
    return switch (type) {
      AppNotificationType.weather => context.l10n.notificationWeatherMessage,
      AppNotificationType.cropTask => context.l10n.notificationCropTaskMessage,
      AppNotificationType.market => context.l10n.notificationMarketMessage,
      AppNotificationType.advisory ||
      AppNotificationType.maintenance ||
      AppNotificationType.general => '',
    };
  }
}
