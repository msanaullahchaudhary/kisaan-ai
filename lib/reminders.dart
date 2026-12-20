// =====================================================================
// reminders.dart
// PURPOSE: Check-up reminders. After a plant is scanned, the phone shows
//          a notification a few days later: "Time to check Plant 2 -
//          take a new photo". No internet is needed; the phone itself
//          keeps the reminder.
//
//   Disease found  -> remind after 3 days (check if the treatment works)
//   Healthy        -> remind after 7 days (routine check)
//   Spray diary    -> "safe to harvest" on the day the waiting days end
//
// Each plant has ONE reminder. We use the plant's id as the notification
// id, so a new scan replaces the old reminder instead of adding another.
//
// Package: flutter_local_notifications. Times use the "timezone" package;
// the app is for Pakistan, so we set the zone to Asia/Karachi.
// =====================================================================
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'history_db.dart';

final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

const int diseasedDays = 3; // days until the next check when sick
const int healthyDays = 7;  // days until the next check when healthy

// Called once in main.dart when the app starts
Future<void> initReminders() async {
  // Time zones: load the list and pick Pakistan time
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Karachi'));

  // Use the app icon for the notification
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  await _notifications.initialize(settings: const InitializationSettings(android: android));

  // Android 13 and newer asks the farmer once: "Allow notifications?"
  await _notifications
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
      ?.requestNotificationsPermission();
}

// Schedule the next check-up for a plant. Returns the number of days.
Future<int> scheduleCheckup(Plant plant, bool diseased, String title, String body) async {
  final days = diseased ? diseasedDays : healthyDays;
  final when = tz.TZDateTime.now(tz.local).add(Duration(days: days));

  const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'checkups',          // channel id (internal name)
      'Plant check-ups',   // channel name shown in phone settings
      channelDescription: 'Reminders to photograph a saved plant again',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  await _notifications.zonedSchedule(
    id: plant.id,                    // one reminder per plant
    title: title,
    body: body,
    scheduledDate: when,
    notificationDetails: details,
    // "inexact" = the phone may deliver it a little late to save battery.
    // That is fine for a check-up and needs no special permission.
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );
  return days;
}

// Spray diary: a notification on the day the fruit becomes safe to pick.
// Spray reminders use ids from 100000 up, so they never clash with plants.
Future<void> scheduleHarvestSafe(int sprayId, DateTime safeDate, String title, String body) async {
  // 8 o'clock in the morning of the safe day
  final when = tz.TZDateTime(tz.local, safeDate.year, safeDate.month, safeDate.day, 8);
  if (when.isBefore(tz.TZDateTime.now(tz.local))) return; // already safe: nothing to remind

  const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'harvest',
      'Safe to harvest',
      channelDescription: 'Tells you when the waiting days after a spray are over',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );
  await _notifications.zonedSchedule(
    id: 100000 + sprayId,
    title: title,
    body: body,
    scheduledDate: when,
    notificationDetails: details,
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
  );
}

Future<void> cancelHarvestSafe(int sprayId) async {
  await _notifications.cancel(id: 100000 + sprayId);
}

// Remove a plant's reminder (used when the plant is deleted)
Future<void> cancelCheckup(int plantId) async {
  await _notifications.cancel(id: plantId);
}
