import 'dart:io';

import 'package:alarm/alarm.dart';
import 'package:material_ui/material_ui.dart';

import 'store.dart';
import 'system_alarm.dart';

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
      // On iPhone the system alarm rings when the app is closed, so no
      // "you killed the app" warning is needed.
      warningNotificationOnKill: false,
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

String _mainBody(Store store) =>
    'Do your ${store.target} ${store.move.label.toLowerCase()} to stop the alarm';

/// Sets tomorrow's (or today's) main alarm from what the person saved.
Future<void> scheduleMainAlarm(Store store) async {
  if (Platform.isIOS) {
    // On iPhone the system alarm rings, and the app rings only once opened.
    // Remove an in-app alarm left from an older version, but never the one
    // that is about to ring the ring screen now.
    await _removeOldInAppAlarm(mainAlarmId);
    if (!store.enabled) {
      await SystemAlarm.done(mainAlarmId);
      return;
    }
    await SystemAlarm.schedule(
      mainAlarmId,
      nextTime(store.hour, store.minute, DateTime.now()),
      'Wake up!',
      _mainBody(store),
    );
    return;
  }
  if (!store.enabled) {
    await Alarm.stop(mainAlarmId);
    return;
  }
  final when = nextTime(store.hour, store.minute, DateTime.now());
  await Alarm.set(
    alarmSettings: _settings(mainAlarmId, when, 'Wake up!', _mainBody(store)),
  );
}

Future<void> _removeOldInAppAlarm(int id) async {
  final soon = DateTime.now().add(const Duration(seconds: 30));
  for (final a in await Alarm.getAlarms()) {
    if (a.id == id && a.dateTime.isAfter(soon)) await Alarm.stop(id);
  }
}

/// The system alarm went off and the app is open: ring here now, so the
/// ring screen shows with sound.
Future<void> ringNow(int id, Store store) async {
  if (await Alarm.isRinging(id)) return;
  final awake = id == awakeCheckId;
  await Alarm.set(
    alarmSettings: _settings(
      id,
      DateTime.now().add(const Duration(seconds: 1)),
      awake ? 'Are you awake?' : 'Wake up!',
      awake ? 'Tap to show you are still up' : _mainBody(store),
    ),
  );
}

/// Rings again in 5 minutes unless the person taps "I'm awake" first.
Future<void> scheduleAwakeCheck() async {
  final when = DateTime.now().add(awakeCheckDelay);
  if (Platform.isIOS) {
    await SystemAlarm.schedule(
      awakeCheckId,
      when,
      'Are you awake?',
      'Tap to show you are still up',
    );
    return;
  }
  await Alarm.set(
    alarmSettings: _settings(
      awakeCheckId,
      when,
      'Are you awake?',
      'Tap to show you are still up',
    ),
  );
}

Future<void> cancelAwakeCheck() async {
  await SystemAlarm.done(awakeCheckId);
  await Alarm.stop(awakeCheckId);
}

/// The move is done or the alarm was stopped: no more rings for this alarm.
Future<void> alarmFinished(int id) async {
  await SystemAlarm.done(id);
  await Alarm.stop(id);
}
