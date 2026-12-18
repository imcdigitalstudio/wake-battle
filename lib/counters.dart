import 'dart:math' as math;

/// A simple 2D point, so the counting logic can be tested without a camera.
class P {
  const P(this.x, this.y);
  final double x;
  final double y;
}

/// Angle in degrees at [mid], between the lines to [a] and [b].
/// Angles don't change when the picture is rotated, so this works on both phones.
double angleAt(P mid, P a, P b) {
  final ax = a.x - mid.x, ay = a.y - mid.y;
  final bx = b.x - mid.x, by = b.y - mid.y;
  final la = math.sqrt(ax * ax + ay * ay), lb = math.sqrt(bx * bx + by * by);
  if (la == 0 || lb == 0) return 180;
  final c = ((ax * bx + ay * by) / (la * lb)).clamp(-1.0, 1.0);
  return math.acos(c) * 180 / math.pi;
}

/// Counts one rep each time a joint angle goes low, then high again.
/// Push-ups and wall push-ups use the elbow. Squats use the knee.
class BendCounter {
  BendCounter({required this.downBelow, required this.upAbove});

  final double downBelow;
  final double upAbove;
  int count = 0;
  bool _down = false;

  /// Returns true when a new rep was counted.
  bool add(double angle) {
    if (!_down && angle < downBelow) {
      _down = true;
    } else if (_down && angle > upAbove) {
      _down = false;
      count++;
      return true;
    }
    return false;
  }

  bool get isDown => _down;
}

/// Counts arm raises from the shoulder angle (hip, shoulder, wrist).
/// Arm down by the side is about 20 degrees, straight up is about 170.
/// One rep = both arms go up high, then both come back down.
class ArmsUpCounter {
  ArmsUpCounter({this.upAbove = 140, this.downBelow = 60});

  final double upAbove;
  final double downBelow;
  int count = 0;
  bool _up = false;

  /// Returns true when a new rep was counted.
  bool add(double leftShoulderAngle, double rightShoulderAngle) {
    final lower = math.min(leftShoulderAngle, rightShoulderAngle);
    final higher = math.max(leftShoulderAngle, rightShoulderAngle);
    if (!_up && lower > upAbove) {
      _up = true;
    } else if (_up && higher < downBelow) {
      _up = false;
      count++;
      return true;
    }
    return false;
  }

  bool get isUp => _up;
}

/// Counts whole seconds that a condition holds, like holding a stretch or a smile.
/// If the condition stops for a moment, the time already done is kept.
class HoldTimer {
  Duration held = Duration.zero;
  DateTime? _last;

  void add(bool holding, DateTime now) {
    if (holding && _last != null) {
      final gap = now.difference(_last!);
      // Ignore big gaps, for example when the camera paused.
      if (gap < const Duration(seconds: 1)) held += gap;
    }
    _last = holding ? now : null;
  }

  int get seconds => held.inSeconds;
}

/// Updates the streak after a win today.
/// Returns the new streak. Days are counted as whole local days.
int nextStreak({
  required int streak,
  required int? lastWinDay,
  required int today,
}) {
  if (lastWinDay == today) return streak;
  if (lastWinDay == today - 1) return streak + 1;
  return 1;
}

/// A day number that changes at local midnight.
int dayNumber(DateTime t) =>
    DateTime.utc(t.year, t.month, t.day).millisecondsSinceEpoch ~/ 86400000;
