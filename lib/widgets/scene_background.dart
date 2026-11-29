import 'package:flutter/material.dart';
import '../main.dart';

/// 场景背景
///
/// 液态玻璃必须有「高对比的东西可折射」。
/// 素材里用的网格是 rgba(30,34,44,.55) —— 55% 不透明度的深色，2px 粗。
/// 我第一版做成了 5.5% 的淡蓝细线，折射弯了也看不出来，所以显得没质感。
class SceneBackground extends StatelessWidget {
  final Widget child;
  final bool showGrid;

  const SceneBackground({
    super.key,
    required this.child,
    this.showGrid = true,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 基底：带方向光的浅灰（左上亮、右下暗）
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.55, -0.65),
                radius: 1.5,
                colors: [
                  const Color(0xFFF7F8FA),
                  const Color(0xFFDDDFE3),
                  const Color(0xFF9AA0A8),
                ],
                stops: const [0.0, 0.42, 1.0],
              ),
            ),
          ),
        ),

        // 大块彩色内容（给折射提供硬边界）
        Positioned(
          left: -60,
          top: -40,
          width: 220,
          height: 220,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2B6FFF), Color(0xFF5B9BFF)],
              ),
              borderRadius: BorderRadius.circular(40),
            ),
          ),
        ),
        Positioned(
          right: -50,
          top: 240,
          width: 180,
          height: 180,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF8B5CF6), Color(0xFFC4A5FF)],
              ),
              borderRadius: BorderRadius.circular(36),
            ),
          ),
        ),
        Positioned(
          left: 60,
          bottom: -80,
          width: 200,
          height: 200,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF22D3EE), Color(0xFF7FE7F5)],
              ),
              borderRadius: BorderRadius.circular(40),
            ),
          ),
        ),

        // 高对比网格（素材同款：深色 55% 不透明度，2px 粗）
        if (showGrid)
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

/// 网格：材质里的关键 —— 够粗够深，折射才看得出来
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1E222C).withOpacity(0.22)
      ..strokeWidth = 1.6;

    const step = 48.0;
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