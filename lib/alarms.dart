import 'dart:io';

import 'package:alarm/alarm.dart';
import 'package:material_ui/material_ui.dart';

import 'store.dart';

/// Ids of the two alarms the app uses.
const int mainAlarmId = 1;
const int awakeCheckId = 2;

/// How long after the move the "Are you awake?" check rings.
const Duration awakeCheckDelay = Duration(minutes: 5);

DateTime nextTime(int hour, int minute, DateTime now) {
  var t = DateTime(now.year, now.month, now.day, hour, minute);
  if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
  return t;
}

AlarmSettings _settings(int id, DateTime when, String title, String body) =>
    AlarmSettings(
      id: id,
      dateTime: when,
      loopAudio: true,
      vibrate: true,
      warningNotificationOnKill: Platform.isIOS,
      androidFullScreenIntent: true,
      volumeSettings: VolumeSettings.fade(
        volume: 0.9,
        fadeDuration: const Duration(seconds: 10),
        volumeEnforced: true,
      ),
      notificationSettings: NotificationSettings(
        title: title,
        body: body,
        // No stop button: the alarm only stops inside the app.
        androidStopAlarmOnDismiss: false,
        iconColor: const Color(0xFFFF6A2B),
      ),
    );

/// Sets tomorrow's (or today's) main alarm from what the person saved.
Future<void> scheduleMainAlarm(Store store) async {
  if (!store.enabled) {
    await Alarm.stop(mainAlarmId);
    return;
  }
  final when = nextTime(store.hour, store.minute, DateTime.now());
  await Alarm.set(
    alarmSettings: _settings(
      mainAlarmId,
      when,
      'Wake up!',
      'Do your ${store.target} ${store.move.label.toLowerCase()} to stop the alarm',
    ),
  );
}

/// Rings again in 5 minutes unless the person taps "I'm awake" first.
Future<void> scheduleAwakeCheck() async {
  await Alarm.set(
    alarmSettings: _settings(
      awakeCheckId,
      DateTime.now().add(awakeCheckDelay),
      'Are you awake?',
      'Tap to show you are still up',
    ),
  );
}

Future<void> cancelAwakeCheck() => Alarm.stop(awakeCheckId);
