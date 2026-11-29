import 'package:flutter/material.dart';
import 'dart:ui';

/// 液态玻璃底栏
///
/// 用 BackdropFilter 做背景模糊（Flutter 原生支持，不像网页那样需要 WebGL），
/// 叠加多层渐变实现高光、暗边、彩色焦散 —— 素材库里那套六层做法的 Flutter 版。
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
      child: Container(
        padding: EdgeInsets.only(
          left: 18,
          right: 18,
          bottom: bottomPad > 0 ? bottomPad + 10 : 16,
          top: 10,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Container(
              height: 62,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                // 玻璃基底：极淡的白
                color: Colors.white.withOpacity(0.55),
                border: Border.all(
                  color: Colors.white.withOpacity(0.85),
                  width: 1,
                ),
                boxShadow: [
                  // 外阴影：贴地投影
                  BoxShadow(
                    color: const Color(0xFF1A1E26).withOpacity(0.18),
                    blurRadius: 32,
                    offset: const Offset(0, 10),
                    spreadRadius: -8,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  // 内高光层：顶部一道亮线，底部一道次高光
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withOpacity(0.55),
                              Colors.white.withOpacity(0.0),
                              Colors.white.withOpacity(0.12),
                            ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 滑动指示器
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 320),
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
                          color: const Color(0xFF2B6FFF).withOpacity(0.10),
                          border: Border.all(
                            color: const Color(0xFF2B6FFF).withOpacity(0.14),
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
                                scale: on ? 1.08 : 1.0,
                                duration: const Duration(milliseconds: 240),
                                curve: const Cubic(0.34, 1.24, 0.5, 1),
                                child: Icon(
                                  it.icon,
                                  size: 21,
                                  color: on
                                      ? const Color(0xFF2B6FFF)
                                      : const Color(0xFF97A0B0),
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
                                  color: on
                                      ? const Color(0xFF2B6FFF)
                                      : const Color(0xFF97A0B0),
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
      ),
    );
  }
}

class DockItem {
  final IconData icon;
  final String label;
  const DockItem(this.icon, this.label);
}