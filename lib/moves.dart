/// The wake-up moves a person can pick. Easy ones come first.
enum Move {
  smile('Big smile', 'Smile at the camera', true, 5, 'seconds'),
  armsUp('Arms up', 'Raise both arms high, then lower them', true, 5, 'times'),
  stretch('Stretch', 'Hold both arms up high', true, 10, 'seconds'),
  walk('Walk', 'Walk around with your phone', true, 30, 'steps'),
  wallPushUps('Wall push-ups', 'Push against a wall', true, 5, 'times'),
  squats('Squats', 'Stand up and squat down', false, 10, 'times'),
  pushUps('Push-ups', 'Floor push-ups', false, 10, 'times');

  const Move(
    this.label,
    this.howTo,
    this.isEasy,
    this.defaultTarget,
    this.unit,
  );

  final String label;
  final String howTo;
  final bool isEasy;
  final int defaultTarget;
  final String unit;

  /// Target choices shown on the home screen.
  List<int> get targetChoices => switch (this) {
    Move.walk => const [20, 30, 50, 100],
    Move.smile || Move.stretch => const [5, 10, 15, 20],
    _ => const [3, 5, 10, 15],
  };

  bool get usesCamera => this != Move.walk;
  bool get usesFace => this == Move.smile;

  /// Moves anyone can use without paying.
  bool get isFree => this == Move.armsUp || this == Move.smile;
}
