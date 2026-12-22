import 'ads.dart';
import 'sounds.dart';
import 'state.dart';
import 'store.dart';

/// The parts every screen needs.
class Services {
  Services(this.state) : sfx = Sfx(state), ads = Ads(state), store = Store(state);
  final GameState state;
  final Sfx sfx;
  final Ads ads;
  final Store store;
}
