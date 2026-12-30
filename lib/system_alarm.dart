import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Talks to the iPhone's own alarm system (AlarmKit on iOS 26 and newer,
/// notifications with sound on older iPhones). It rings even when the app
/// is closed. Only used on iPhone.
class SystemAlarm {
  static const _ch = MethodChannel('wakebattle/system_alarm');

  /// An alarm id each time the person opens the app from a ringing alarm.
  static final fired = StreamController<int>.broadcast();

  static bool get on => Platform.isIOS;

  static Future<T?> _call<T>(String method, [Object? args]) async {
    if (!on) return null;
    try {
      return await _ch.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// True when the app ended while the ring screen was open last time
  /// (most likely a crash). The ring screen then skips the camera.
  static bool lastRingCrashed = false;

  /// True when a crash report is saved on the phone.
  static bool hasReport = false;

  /// Reads what happened last time. Call once at app start.
  static Future<void> loadStatus() async {
    final s = await _call<Map<Object?, Object?>>('status');
    lastRingCrashed = s?['lastRingCrashed'] == true;
    hasReport = s?['hasReport'] == true;
  }

  /// Adds a line to the step log that goes in the crash report.
  static Future<void> log(String text) => _call<void>('log', {'text': text});

  /// Tells the phone the ring screen is open or closed.
  static Future<void> ringScreen({required bool open}) =>
      _call<void>('ringScreen', {'open': open});

  /// Writes the crash report to a text file and returns its path.
  static Future<String?> crashReportPath() => _call<String>('crashReport');

  /// Starts listening. Call once the app can show the ring screen.
  static Future<void> init() async {
    if (!on) return;
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'onFired') await _takePending();
    });
    await _takePending();
  }

  static Future<void> _takePending() async {
    final id = await _call<int>('takePending');
    if (id != null) fired.add(id);
  }

  /// Asks once to use Apple's alarms. Returns "alarmkit" or "notifications".
  static Future<String?> requestAccess() => _call<String>('requestAccess');

  /// Sets the alarm. Returns "alarmkit" or "notifications".
  static Future<String?> schedule(
    int id,
    DateTime when,
    String title,
    String body,
  ) => _call<String>('schedule', {
    'id': id,
    'at': when.millisecondsSinceEpoch,
    'title': title,
    'body': body,
  });

  /// While the ring screen is open, moves the "ring again" alarm 2 minutes on.
  static Future<void> pushBack(int id) => _call<void>('pushBack', {'id': id});

  /// The move is done (or the alarm was turned off): removes every ring left.
  static Future<void> done(int id) => _call<void>('done', {'id': id});
}
