import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'services.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.services});
  final Services services;
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  Services get s => widget.services;
  int tab = 0;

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
        ..showSnackBar(SnackBar(content: Text(m, textAlign: TextAlign.center), behavior: SnackBarBehavior.floating));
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
    final ownsAll = st.owned.contains(Products.allItems) || st.owned.contains(Products.everything);
    return Scaffold(
      backgroundColor: const Color(0xFFF4F1FF),
      appBar: AppBar(
        backgroundColor: Palette.deep,
        foregroundColor: Colors.white,
        title: const Text('Shop', style: TextStyle(fontWeight: FontWeight.w900)),
        centerTitle: true,
        actions: [
          TextButton(
            key: const Key('restore'),
            onPressed: () => s.store.restore(),
            child: const Text('Restore', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: [
          if (!st.owned.contains(Products.everything))
            _Deal(
              key: const Key('deal_everything'),
              title: 'Everything + No ads',
              text: 'All 10 rockets, all 10 backgrounds, and no ads ever.',
              badge: 'BEST VALUE',
              price: s.store.price(Products.everything, r'$10.99'),
              color: Palette.purple,
              onTap: () => _buy(Products.everything),
            ),
          if (!ownsAll)
            _Deal(
              key: const Key('deal_all'),
              title: 'All rockets + backgrounds',
              text: 'Get every rocket and every background.',
              price: s.store.price(Products.allItems, r'$9.99'),
              color: const Color(0xFF2E7BFF),
              onTap: () => _buy(Products.allItems),
            ),
          if (!st.noAds)
            _Deal(
              key: const Key('deal_noads'),
              title: 'Remove ads',
              text: 'No more ads between levels or at the bottom. Videos you choose to watch stay.',
              price: s.store.price(Products.removeAds, r'$2.99'),
              color: const Color(0xFFFF8A2B),
              onTap: () => _buy(Products.removeAds),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _TabChip(text: 'Rockets', on: tab == 0, onTap: () => setState(() => tab = 0))),
              const SizedBox(width: 10),
              Expanded(child: _TabChip(key: const Key('tab_backgrounds'), text: 'Backgrounds', on: tab == 1, onTap: () => setState(() => tab = 1))),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth > 700 ? 5 : (c.maxWidth > 480 ? 4 : 2);
            final items = tab == 0 ? rocketSkins.length : backgrounds.length;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: tab == 0 ? 0.78 : 0.62),
              itemBuilder: (_, i) => tab == 0 ? _skinTile(rocketSkins[i]) : _bgTile(backgrounds[i]),
            );
          }),
        ],
      ),
    );
  }

  Widget _skinTile(RocketSkin k) {
    final st = s.state;
    final owned = st.ownsSkin(k);
    final using = st.skin == k.id;
    return _Tile(
      key: Key('skin_${k.id}'),
      name: k.name,
      picture: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: Image.asset(k.image(0), fit: BoxFit.contain)),
            Flexible(child: Image.asset(k.image(1), fit: BoxFit.contain)),
            Flexible(child: Image.asset(k.image(2), fit: BoxFit.contain)),
          ],
        ),
      ),
      dark: false,
      button: using ? 'In use' : (owned ? 'Use' : s.store.price(k.productId, k.fallbackPrice)),
      buttonOn: !using,
      buttonColor: owned ? Palette.purple : Palette.gold,
      onTap: using
          ? null
          : () {
              if (owned) {
                s.sfx.play('button');
                st.useSkin(k.id);
              } else {
                _buy(k.productId);
              }
            },
    );
  }

  Widget _bgTile(Background b) {
    final st = s.state;
    final owned = st.ownsBackground(b);
    final using = st.background == b.id;
    return _Tile(
      key: Key('bg_${b.id}'),
      name: b.name,
      picture: Image.asset(b.image, fit: BoxFit.cover, cacheWidth: 360),
      dark: true,
      button: using ? 'In use' : (owned ? 'Use' : s.store.price(b.productId, b.fallbackPrice)),
      buttonOn: !using,
      buttonColor: owned ? Palette.purple : Palette.gold,
      onTap: using
          ? null
          : () {
              if (owned) {
                s.sfx.play('button');
                st.useBackground(b.id);
              } else {
                _buy(b.productId);
              }
            },
    );
  }
}

class _Deal extends StatelessWidget {
  const _Deal({super.key, required this.title, required this.text, required this.price, required this.color, required this.onTap, this.badge});
  final String title, text, price;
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
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (badge != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: Palette.gold, borderRadius: BorderRadius.circular(8)),
                            child: Text(badge!, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11, color: Palette.deep)),
                          ),
                        Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 19)),
                        const SizedBox(height: 4),
                        Text(text, style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 14, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                    child: Text(price, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 17)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _TabChip extends StatelessWidget {
  const _TabChip({super.key, required this.text, required this.on, required this.onTap});
  final String text;
  final bool on;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: on ? Palette.deep : Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: on ? Colors.white : Palette.deep, fontWeight: FontWeight.w800, fontSize: 16)),
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.name, required this.picture, required this.dark, required this.button, required this.buttonOn, required this.buttonColor, required this.onTap});
  final String name, button;
  final Widget picture;
  final bool dark, buttonOn;
  final Color buttonColor;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x1A241B5C), blurRadius: 10, offset: Offset(0, 4))]),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: Container(color: const Color(0xFF2C2370), child: picture)),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                children: [
                  Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, color: Palette.deep, fontSize: 15)),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    height: 36,
                    child: Material(
                      color: buttonOn ? buttonColor : const Color(0xFFE6E2F5),
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: onTap,
                        child: Center(
                          child: Text(button, style: TextStyle(fontWeight: FontWeight.w900, color: buttonOn ? (buttonColor == Palette.gold ? Palette.deep : Colors.white) : const Color(0xFF8C86AE))),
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
