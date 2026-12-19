import 'package:material_ui/material_ui.dart';

import 'store.dart';
import 'theme.dart';

/// Two buttons to switch the app between the blue and the pink style.
class StylePicker extends StatelessWidget {
  const StylePicker({super.key, required this.store});

  final Store store;

  static const _looks = {
    AppStyle.blue: ('Blue', [Color(0xFF3EC5FF), Color(0xFF3D4BFF)]),
    AppStyle.pink: ('Pink', [Color(0xFFFF9AC8), Color(0xFFE6337F)]),
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final s in AppStyle.values) ...[
          if (s != AppStyle.values.first) const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              key: Key('style_${s.name}'),
              onTap: () async {
                await store.setAppStyle(s);
                switchStyle(s);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: WB.cardBox(radius: 18, selected: WB.style == s),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: _looks[s]!.$2),
                      ),
                      child: WB.style == s
                          ? const Icon(
                              Icons.check,
                              size: 15,
                              color: Colors.white,
                            )
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _looks[s]!.$1,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: WB.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
