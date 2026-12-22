import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'cup_view.dart';
import 'services.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.services});
  final Services services;
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  Services get s => widget.services;

  @override
  void initState() {
    super.initState();
    s.state.addListener(_changed);
    s.store.addListener(_storeChanged);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _storeChanged() {
    final m = s.store.message;
    if (m != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(m, textAlign: TextAlign.center),
            behavior: SnackBarBehavior.floating,
          ),
        );
      s.store.clearMessage();
    }
    _changed();
  }

  @override
  void dispose() {
    s.state.removeListener(_changed);
    s.store.removeListener(_storeChanged);
    super.dispose();
  }

  void _buy(String id) {
    s.sfx.play('button');
    s.store.buy(id);
  }

  @override
  Widget build(BuildContext context) {
    final st = s.state;
    final ownsAll = st.owned.contains(Products.allCups) || st.owned.contains(Products.everything);
    return Scaffold(
      backgroundColor: const Color(0xFFFBF1E3),
      appBar: AppBar(
        backgroundColor: Palette.brown,
        foregroundColor: Colors.white,
        title: const Text('Shop', style: TextStyle(fontWeight: FontWeight.w900)),
        centerTitle: true,
        actions: [
          TextButton(
            key: const Key('restore'),
            onPressed: () => s.store.restore(),
            child: const Text(
              'Restore',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      body: MediaQuery(
        // Bigger text and tiles on tablets.
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(MediaQuery.sizeOf(context).shortestSide >= 600 ? 1.35 : 1.0)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          children: [
            if (!st.owned.contains(Products.everything))
              _Deal(
                key: const Key('deal_everything'),
                title: 'Everything + No ads',
                text: 'All 10 cups, and no ads ever.',
                badge: 'BEST VALUE',
                image: 'assets/ui/coins-chest.png',
                price: s.store.price(Products.everything, r'$6.99'),
                color: Palette.brown,
                onTap: () => _buy(Products.everything),
              ),
            if (!ownsAll)
              _Deal(
                key: const Key('deal_all'),
                title: 'All cups',
                text: 'Get every cup style.',
                image: 'assets/ui/btn-shop.png',
                price: s.store.price(Products.allCups, r'$4.99'),
                color: const Color(0xFFD96A8E),
                onTap: () => _buy(Products.allCups),
              ),
            if (!st.noAds)
              _Deal(
                key: const Key('deal_noads'),
                title: 'Remove ads',
                text: 'No more ads between levels or at the bottom. Videos you choose to watch stay.',
                image: 'assets/ui/badge-no-ads.png',
                price: s.store.price(Products.removeAds, r'$2.99'),
                color: const Color(0xFFE08A1E),
                onTap: () => _buy(Products.removeAds),
              ),
            const SizedBox(height: 8),
            const Text(
              'Cups',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Palette.deep),
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, c) {
                final cols = c.maxWidth > 700 ? 4 : (c.maxWidth > 480 ? 3 : 2);
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: cupStyles.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.72),
                  itemBuilder: (_, i) => _cupTile(cupStyles[i], i),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _cupTile(CupStyle c, int i) {
    final st = s.state;
    final owned = st.ownsCup(c);
    final using = st.cup == c.id;
    final sample = [
      [0, 1, 1, 3],
      [5, 6, 4],
      [2, 8, 7, 7],
    ][i % 3];
    return Container(
      key: Key('cup_${c.id}'),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x1A3E2316), blurRadius: 10, offset: Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              color: const Color(0xFFF6E7D2),
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, box) {
                  final a = cupAspect(c.number);
                  final w = (box.maxHeight * a).clamp(0.0, box.maxWidth * 0.8);
                  return Center(
                    child: CupView(style: c.number, layers: layersOf(sample, 0), width: w, seed: i),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              children: [
                Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: Palette.deep, fontSize: 15),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: Material(
                    color: using ? const Color(0xFFEDE1D0) : (owned ? Palette.brown : Palette.gold),
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: using
                          ? null
                          : () {
                              if (owned) {
                                s.sfx.play('button');
                                st.useCup(c.id);
                              } else {
                                _buy(c.productId);
                              }
                            },
                      child: Center(
                        child: Text(
                          using ? 'In use' : (owned ? 'Use' : s.store.price(c.productId, c.fallbackPrice)),
                          style: TextStyle(fontWeight: FontWeight.w900, color: using ? Palette.soft : (owned ? Colors.white : Palette.deep)),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Deal extends StatelessWidget {
  const _Deal({super.key, required this.title, required this.text, required this.price, required this.color, required this.onTap, required this.image, this.badge});
  final String title, text, price, image;
  final String? badge;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Image.asset(image, width: 58, height: 58),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (badge != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: Palette.gold, borderRadius: BorderRadius.circular(8)),
                        child: Text(
                          badge!,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: Palette.deep),
                        ),
                      ),
                    Text(
                      title,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      text,
                      style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                child: Text(
                  price,
                  style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 17),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
