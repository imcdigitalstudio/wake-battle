import 'package:flutter_test/flutter_test.dart';
import 'package:launch_away/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('daily gift: none on day 1, one per day after', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await GameState.load();
    expect(await s.takeDailyGift(DateTime(2027, 1, 1, 9)), false);
    expect(s.hints, 3);
    expect(await s.takeDailyGift(DateTime(2027, 1, 1, 22)), false);
    expect(await s.takeDailyGift(DateTime(2027, 1, 2, 8)), true);
    expect(s.hints, 4);
    expect(s.shuffles, 4);
    expect(await s.takeDailyGift(DateTime(2027, 1, 2, 23)), false);
    expect(s.hints, 4);
  });
}
