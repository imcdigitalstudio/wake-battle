import 'package:material_ui/material_ui.dart';

import '../analyzer.dart';
import '../theme.dart';

/// Color, icon and words for each halal answer.
class VerdictLook {
  const VerdictLook(this.title, this.color, this.soft, this.icon);
  final String title;
  final Color color;
  final Color soft;
  final IconData icon;

  static VerdictLook halal(HalalVerdict v) => switch (v) {
    HalalVerdict.notHalal => const VerdictLook('Not halal', PP.red, PP.redSoft, Icons.block_rounded),
    HalalVerdict.doubtful => const VerdictLook('Doubtful', PP.amber, PP.amberSoft, Icons.help_rounded),
    HalalVerdict.noneFound => const VerdictLook('No haram ingredients', PP.green, PP.mint, Icons.check_circle_rounded),
    HalalVerdict.certified => const VerdictLook('Halal mark found', PP.green, PP.mint, Icons.verified_rounded),
    HalalVerdict.unknown => const VerdictLook('Can\'t tell yet', PP.gray, PP.graySoft, Icons.search_rounded),
  };

  static VerdictLook veg(VegVerdict v) => switch (v) {
    VegVerdict.vegan => const VerdictLook('Vegan', PP.green, PP.mint, Icons.eco_rounded),
    VegVerdict.vegetarian => const VerdictLook('Vegetarian, not vegan', PP.blue, PP.blueSoft, Icons.egg_alt_rounded),
    VegVerdict.notVegetarian => const VerdictLook('Not vegetarian', PP.red, PP.redSoft, Icons.no_food_rounded),
    VegVerdict.unsure => const VerdictLook('Maybe vegan', PP.amber, PP.amberSoft, Icons.help_rounded),
    VegVerdict.unknown => const VerdictLook('Can\'t tell yet', PP.gray, PP.graySoft, Icons.search_rounded),
  };
}

IconData demoIconData(String name) => switch (name) {
  'candy' => Icons.cookie_rounded,
  'icecream' => Icons.icecream_rounded,
  'chips' => Icons.lunch_dining_rounded,
  'puffs' => Icons.bubble_chart_rounded,
  'choco' => Icons.view_module_rounded,
  'drink' => Icons.local_drink_rounded,
  'pizza' => Icons.local_pizza_rounded,
  'bar' => Icons.breakfast_dining_rounded,
  'mallow' => Icons.cloud_rounded,
  'water' => Icons.water_drop_rounded,
  'jerky' => Icons.set_meal_rounded,
  _ => Icons.shopping_basket_rounded,
};

/// The product's picture: the photo from the food database, or an icon.
class ProductPicture extends StatelessWidget {
  const ProductPicture({super.key, required this.product, this.size = 64});
  final Product product;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = product.demoColor != 0 ? Color(product.demoColor) : PP.green;
    Widget fallback() => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.95), Color.lerp(color, Colors.black, 0.18)!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(
        product.source == 'demo'
            ? demoIconData(product.demoIcon)
            : product.source == 'barcode'
                ? Icons.qr_code_2_rounded
                : product.source == 'photo'
                    ? Icons.photo_camera_rounded
                    : Icons.edit_note_rounded,
        color: Colors.white,
        size: size * 0.5,
      ),
    );
    if (product.imageUrl.isEmpty) return fallback();
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        child: Image.network(product.imageUrl, fit: BoxFit.contain, errorBuilder: (_, _, _) => fallback()),
      ),
    );
  }
}

/// A small colored pill.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = PP.green, this.soft = PP.mint, this.icon});
  final String text;
  final Color color;
  final Color soft;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(100)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 5)],
          Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

/// One past scan in a list.
class HistoryRow extends StatelessWidget {
  const HistoryRow({super.key, required this.product, required this.onTap, this.subtitle});
  final Product product;
  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final r = Analyzer.check(product);
    final look = VerdictLook.halal(r.halal);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: PP.card(radius: 18),
        child: Row(
          children: [
            ProductPicture(product: product, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(subtitle ?? (product.brand.isEmpty ? 'Scanned' : product.brand),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: PP.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Pill(look.title == 'No haram ingredients' ? 'OK' : look.title, color: look.color, soft: look.soft, icon: look.icon),
          ],
        ),
      ),
    );
  }
}
