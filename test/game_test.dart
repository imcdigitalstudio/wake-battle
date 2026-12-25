import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snowball_smash/catalog.dart';
import 'package:snowball_smash/sim.dart';
import 'package:snowball_smash/state.dart';

RunSim roll(int world, int lvl, {int seed = 0, bool boost = true}) {
  final st = BallStats.fromLevels({for (final u in upgrades) u.id: lvl});
  final s = RunSim(worldByNumber(world), st, seed: seed)..launch(1.0);
  s.boosting = boost;
  var t = 0.0;
  while (!s.over && t < 300) {
    s.step(1 / 60);
    t += 1 / 60;
  }
  return s;
}

void main() {
  test('every run ends, even with no upgrades', () {
    for (var w = 1; w <= worlds.length; w++) {
      for (var seed = 0; seed < 4; seed++) {
        final s = roll(w, 0, seed: seed, boost: false);
        expect(s.over, isTrue);
        expect(s.time, lessThan(120));
      }
    }
  });

  test('the first world is easy to finish with a few upgrades', () {
    var done = 0;
    for (var seed = 0; seed < 8; seed++) {
      if (roll(1, 8, seed: seed).finished) done++;
    }
    expect(done, greaterThanOrEqualTo(6));
    expect(roll(1, 0).finished, isFalse);
  });

  test('upgrades make the ball go further in later worlds', () {
    double avg(int lvl) {
      var sum = 0.0;
      for (var seed = 0; seed < 6; seed++) {
        sum += roll(5, lvl, seed: seed).metres;
      }
      return sum / 6;
    }
    expect(avg(40), greaterThan(avg(5) * 1.5));
  });

  test('prices rise and coins are saved', () async {
    SharedPreferences.setMockInitialValues({'coins': 1000});
    final st = await GameState.load();
    final u = upgrades.first;
    expect(u.price(10), greaterThan(u.price(0)));
    expect(await st.buyUpgrade(u), isTrue);
    expect(st.level(u.id), 1);
    expect(st.coins, 1000 - u.price(0));
    await st.saveRun(1, 450, true);
    expect(st.world, 2);
    expect(st.best(1), 450);
    await st.grant(Products.coinsSmall);
    expect(st.coins, 1000 - u.price(0) + 5000);
    await st.grant(Products.vip);
    expect(st.noAds, isTrue);
    expect(st.doubler, isTrue);
    expect(st.ownsBall(balls.last), isTrue);
  });
}
