import 'package:flutter/material.dart';
import '../main.dart';

/// 场景背景
///
/// 液态玻璃需要「背后有东西可折射」。
/// 纯色背景上玻璃永远显得发虚 —— 这是素材库里反复强调的一点。
///
/// 这层提供：有方向光感的底色 + 彩色光斑 + 细网格。
class SceneBackground extends StatelessWidget {
  final Widget child;
  const SceneBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 基底：带方向光的浅灰
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.6, -0.7),
                radius: 1.4,
                colors: [
                  const Color(0xFFF8FAFD),
                  const Color(0xFFEDF1F8),
                  const Color(0xFFE2E8F2),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
        ),

        // 彩色光斑（给折射提供高对比边界）
        Positioned(
          left: -80,
          top: -60,
          width: 280,
          height: 280,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    kBrand.withOpacity(0.28),
                    kBrand.withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: -100,
          top: 180,
          width: 300,
          height: 300,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF8B5CF6).withOpacity(0.22),
                    const Color(0xFF8B5CF6).withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 40,
          bottom: -120,
          width: 320,
          height: 320,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF22D3EE).withOpacity(0.18),
                    const Color(0xFF22D3EE).withOpacity(0.0),
                  ],
                ),
              ),
            ),
          ),
        ),

        // 细网格（透过玻璃会明显弯折）
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _GridPainter()),
          ),
        ),

        // 内容
        Positioned.fill(child: child),
      ],
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = kBrand.withOpacity(0.055)
      ..strokeWidth = 1;

    const step = 44.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}