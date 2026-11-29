import 'package:flutter/material.dart';
import '../main.dart';
import 'liquid_glass.dart';

/// 液态玻璃底栏
///
/// 用 LiquidGlass（真折射 + 色散 + 多层高光），不是普通磨砂。
class GlassDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<DockItem> items;

  const GlassDock({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: bottomPad > 0 ? bottomPad + 8 : 14,
        ),
        child: SizedBox(
          height: 64,
          child: LiquidGlass(
            radius: 999,
            refractStrength: 30,
            dispersionStrength: 1.0,
            bezel: 20,
            blur: 0.5,
            tintOpacity: 0.10,
            showCaustic: true,
            padding: EdgeInsets.zero,
            child: Stack(
              children: [
                // 滑动指示器
                AnimatedAlign(
                  duration: const Duration(milliseconds: 340),
                  curve: const Cubic(0.34, 1.24, 0.5, 1),
                  alignment: Alignment(
                    items.length <= 1
                        ? 0
                        : -1 + (2 * currentIndex) / (items.length - 1),
                    0,
                  ),
                  child: FractionallySizedBox(
                    widthFactor: 1 / items.length,
                    child: Container(
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: kBrand.withOpacity(0.12),
                        border: Border.all(
                          color: kBrand.withOpacity(0.16),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),

                // 图标行
                Row(
                  children: List.generate(items.length, (i) {
                    final on = i == currentIndex;
                    final it = items[i];
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(i),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: on ? 1.10 : 1.0,
                              duration: const Duration(milliseconds: 240),
                              curve: const Cubic(0.34, 1.24, 0.5, 1),
                              child: Icon(
                                it.icon,
                                size: 22,
                                color: on ? kBrand : const Color(0xFF8B94A6),
                              ),
                            ),
                            const SizedBox(height: 3),
                            AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 220),
                              style: TextStyle(
                                fontSize: 10,
                                height: 1,
                                fontWeight:
                                    on ? FontWeight.w700 : FontWeight.w600,
                                color: on ? kBrand : const Color(0xFF8B94A6),
                              ),
                              child: Text(it.label),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DockItem {
  final IconData icon;
  final String label;
  const DockItem(this.icon, this.label);
}