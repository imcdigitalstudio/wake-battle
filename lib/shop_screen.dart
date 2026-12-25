import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'services.dart';
import 'widgets.dart';

/// Coin packs, no ads, and fridge colours.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.services, this.startOnThemes = false});
  final Services services;
  final bool startOnThemes;
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  Services get s => widget.services;
  late bool showBalls = widget.startOnThemes;

  @override
  void initState() {
    super.initState();
    s.store.addListener(_onStore);
  }

  @override
  void dispose() {
    s.store.removeListener(_onStore);
    super.dispose();
  }

  void _onStore() {
    final m = s.store.message;
    if (m != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(m, style: const TextStyle(fontWeight: FontWeight.w700)), behavior: SnackBarBehavior.floating));
      s.store.clearMessage();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFD9B3), Color(0xFFFFF4E6)])),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: s.state,
            builder: (context, _) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  child: Row(
                    children: [
                      RoundIconButton(icon: Icons.arrow_back, onTap: () => Navigator.pop(context), color: const Color(0xFF5C6F8A)),
                      const Spacer(),
                      CoinPill(coins: s.state.coins),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(child: _tab('Shop', !showBalls, () => setState(() => showBalls = false))),
                      const SizedBox(width: 10),
                      Expanded(child: _tab('Fridges', showBalls, () => setState(() => showBalls = true))),
                    ],
                  ),
                ),
                Expanded(child: showBalls ? _balls() : _shop()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(String label, bool on, VoidCallback tap) => ChunkyButton(
    height: 46,
    color: on ? Palette.orange : const Color(0xFF8FA6C4),
    onTap: () {
      s.sfx.play('button');
      tap();
    },
    child: OutlinedText(label, size: 20),
  );

  Widget _shop() {
    final st = s.state;
    final store = s.store;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        _offer(
          key: Products.vip,
          image: 'assets/items/crown.png',
          title: 'VIP Pack',
          text: 'No ads and every fridge colour, forever.',
          price: store.price(Products.vip, r'$6.99'),
          owned: st.owned.contains(Products.vip),
          color: const Color(0xFFFFB300),
          best: true,
        ),
        _offer(
          key: Products.removeAds,
          image: 'assets/items/light_bulb.png',
          title: 'Remove Ads',
          text: 'No banners and no ads between levels.',
          price: store.price(Products.removeAds, r'$2.99'),
          owned: st.noAds,
          color: Palette.blue,
        ),
        _offer(
          key: Products.allThemes,
          image: 'assets/items/snowflake.png',
          title: 'All Fridges',
          text: 'Unlock every fridge colour now.',
          price: store.price(Products.allThemes, r'$2.99'),
          owned: st.owned.contains(Products.allThemes) || st.owned.contains(Products.vip),
          color: Palette.purple,
        ),
        _offer(
          key: Products.coinsBig,
          image: 'assets/items/trophy.png',
          title: '15,000 coins',
          text: 'Lots of hints, shuffles and extra time.',
          price: store.price(Products.coinsBig, r'$9.99'),
          owned: false,
          color: const Color(0xFFFF8A1F),
        ),
        _offer(
          key: Products.coinsMedium,
          image: 'assets/items/basket.png',
          title: '6,000 coins',
          text: 'A basket full of coins for helpers.',
          price: store.price(Products.coinsMedium, r'$4.99'),
          owned: false,
          color: const Color(0xFFFF8A1F),
        ),
        _offer(
          key: Products.coinsSmall,
          image: 'assets/items/coin.png',
          title: '1,000 coins',
          text: 'Coins for a few quick helpers.',
          price: store.price(Products.coinsSmall, r'$0.99'),
          owned: false,
          color: const Color(0xFFFF8A1F),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: store.restore, child: const Text('Restore purchases', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Palette.navy))),
      ],
    );
  }

  Widget _offer({required String key, required String image, required String title, required String text, required String price, required bool owned, required Color color, bool best = false}) {
    return Container(
      key: ValueKey('offer_$key'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: best ? const Color(0xFFFFB300) : Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          Image.asset(image, width: 58, height: 58),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Palette.navy))),
                    if (best) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Palette.red, borderRadius: BorderRadius.circular(8)),
                        child: const Text('BEST', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
                      ),
                    ],
                  ],
                ),
                Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF5B6B80))),
              ],
            ),
          ),
          const SizedBox(width: 8),
          owned
              ? const Icon(Icons.check_circle, color: Palette.green, size: 36)
              : ChunkyButton(
                  width: 86,
                  height: 42,
                  color: color,
                  enabled: !s.store.busy,
                  onTap: () => s.store.buy(key),
                  child: OutlinedText(price, size: 16),
                ),
        ],
      ),
    );
  }

  Widget _balls() {
    final st = s.state;
    return GridView.count(
      crossAxisCount: MediaQuery.sizeOf(context).width > 600 ? 3 : 2,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.72,
      children: [for (final t in themes) _themeCard(t, st.ownsTheme(t), st.theme == t.id)],
    );
  }

  Widget _themeCard(FridgeTheme t, bool owned, bool inUse) {
    final st = s.state;
    return Container(
      key: ValueKey('theme_${t.id}'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: inUse ? Palette.gold : Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: Column(
        children: [
          Text(t.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Palette.navy)),
          const SizedBox(height: 6),
          Expanded(
            child: AspectRatio(
              aspectRatio: 0.62,
              child: Container(
                decoration: BoxDecoration(color: t.body, borderRadius: BorderRadius.circular(14), border: Border.all(color: t.edge, width: 3)),
                child: Column(
                  children: [
                    Expanded(flex: 2, child: Container(margin: const EdgeInsets.all(5), decoration: BoxDecoration(color: t.inside, borderRadius: BorderRadius.circular(8)))),
                    Container(height: 3, color: t.edge),
                    Expanded(flex: 3, child: Container(margin: const EdgeInsets.all(5), decoration: BoxDecoration(color: t.inside, borderRadius: BorderRadius.circular(8)))),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (owned)
            ChunkyButton(
              height: 40,
              color: inUse ? const Color(0xFF8FA6C4) : Palette.green,
              onTap: inUse ? null : () => st.useTheme(t.id),
              child: OutlinedText(inUse ? 'In use' : 'Use', size: 17),
            )
          else
            ChunkyButton(
              height: 40,
              color: Palette.orange,
              onTap: () async {
                if (!await st.buyTheme(t)) {
                  s.sfx.play('nope');
                  if (!mounted) return;
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(const SnackBar(content: Text('Not enough coins yet.'), behavior: SnackBarBehavior.floating));
                } else {
                  s.sfx.play('coin');
                }
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [Image.asset('assets/items/coin.png', width: 18), const SizedBox(width: 3), OutlinedText(shortNumber(t.coins), size: 15)],
              ),
            ),
        ],
      ),
    );
  }
}
