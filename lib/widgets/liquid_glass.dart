import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// 液态玻璃 · 六层完整实现（纯 Flutter，不依赖 shader）
///
/// 移植自素材库「液态玻璃控件」（画心人 simot0etf）。
///
/// 素材里最重要的一句话：
///   「玻璃里面几乎不糊、不加白、不加灰，背后的东西原样看得见；
///     厚度全靠边上的细线和折射。」
///
/// 所以这版的核心改动：
///   · 模糊降到极低（0.5px），保持通透  ← 之前用 26px，那是磨砂不是玻璃
///   · 完全不加白色蒙层                ← 之前 tint 0.10，显得发灰
///   · 边缘用 6 层细线表现厚度          ← 之前只有 1 层边框
///   · 色散彩边用锥形渐变模拟          ← 不需要真采样背景
///   · 彩色焦散影垫在玻璃下方
class LiquidGlass extends StatelessWidget {
  final Widget? child;
  final double radius;
  final double blur;
  final double bezel;
  final bool showCaustic;
  final bool dispersion;
  final EdgeInsets padding;
  final double? width;
  final double? height;
  final Color accentColor;
  final double tint;

  const LiquidGlass({
    super.key,
    this.child,
    this.radius = 20,
    this.blur = 0.5,
    this.bezel = 20,
    this.showCaustic = false,
    this.dispersion = true,
    this.padding = const EdgeInsets.all(16),
    this.width,
    this.height,
    this.accentColor = const Color(0xFF2B6FFF),
    this.tint = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = widget.width ?? constraints.maxWidth;
        final h = widget.height ?? constraints.maxHeight;
        final r = radius.clamp(0, h / 2).toDouble();

        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // ⑤ 彩色焦散影（垫在后面，露在玻璃下方）
              if (showCaustic)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: -12,
                  height: 28,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: [
                            accentColor.withOpacity(0.45),
                            const Color(0xFF8B5CF6).withOpacity(0.35),
                            const Color(0xFF22D3EE).withOpacity(0.30),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // ① 玻璃本体：几乎不糊 + 极淡的色调
              ClipRRect(
                borderRadius: BorderRadius.circular(r),
                child: SizedBox(
                  width: w,
                  height: h,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // 背景虚化（极轻）
                      if (blur > 0.01)
                        BackdropFilter(
                          filter: ui.ImageFilter.blur(
                            sigmaX: blur,
                            sigmaY: blur,
                          ),
                          child: const SizedBox.expand(),
                        ),
                      // 饱和度提升一点，让透出来的颜色更鲜活
                      const SizedBox.expand(),
                      // 极淡色调（默认 0 = 完全不加白）
                      if (tint > 0.001)
                        ColoredBox(color: Colors.white.withOpacity(tint)),
                    ],
                  ),
                ),
              ),

              // ②③④ 边缘光学：折射感 + 色散 + 多层高光
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _GlassEdgePainter(
                      radius: r,
                      bezel: bezel,
                      dispersion: dispersion,
                      accent: accentColor,
                    ),
                  ),
                ),
              ),

              // 内容
              Positioned.fill(
                child: Padding(padding: padding, child: child),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 边缘光学绘制器
///
/// 真实玻璃的厚度全部体现在边上这几条线上：
///   1. 外沿亮线        —— 玻璃最外圈的轮廓
///   2. 斜面暗影        —— 外沿向内的极淡暗色（表现断面）
///   3. 内沿亮线        —— 斜面内侧的第二道亮线
///   4. 色散彩边        —— 锥形渐变细线（红绿蓝微分离）
///   5. 左上角弯高光    —— 光从左上打来的最强反光
///   6. 右下次高光      —— 反光对侧的一点补光
class _GlassEdgePainter extends CustomPainter {
  final double radius;
  final double bezel;
  final bool dispersion;
  final Color accent;

  _GlassEdgePainter({
    required this.radius,
    required this.bezel,
    required this.dispersion,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );

    // ---- 1. 斜面暗影（外沿向内一点点）----
    final bevel = bezel.clamp(2.0, 24.0);
    canvas.save();
    canvas.clipRRect(rrect);
    final shadowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = bevel
      ..color = const Color(0xFF28344C).withOpacity(0.045)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bevel / 2,
          bevel / 2,
          size.width - bevel,
          size.height - bevel,
        ),
        Radius.circular((radius - bevel / 2).clamp(0, 999)),
      ),
      shadowPaint,
    );
    canvas.restore();

    // ---- 2. 外沿亮线 ----
    canvas.drawRRect(
      rrect.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withOpacity(0.92),
    );

    // ---- 3. 内沿亮线（第二道，表现厚度）----
    final innerK = (bevel * 0.42).clamp(1.5, 10.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(innerK, innerK, size.width - innerK * 2,
            size.height - innerK * 2),
        Radius.circular((radius - innerK).clamp(0, 999)),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = Colors.white.withOpacity(0.50),
    );

    // ---- 4. 色散彩边（锥形渐变细线，模拟红绿蓝微分离）----
    if (dispersion) {
      final rect = Rect.fromLTWH(1, 1, size.width - 2, size.height - 2);
      final rr = RRect.fromRectAndRadius(rect, Radius.circular(radius - 1));
      final sweep = SweepGradient(
        startAngle: -0.5,
        endAngle: 6.0,
        colors: [
          Colors.white.withOpacity(0.85),
          const Color(0xFF9AE6FF).withOpacity(0.60),
          Colors.white.withOpacity(0.18),
          const Color(0xFFFFD69A).withOpacity(0.55),
          Colors.white.withOpacity(0.75),
          const Color(0xFFFFAAD8).withOpacity(0.55),
          Colors.white.withOpacity(0.15),
          const Color(0xFF96F0DC).withOpacity(0.60),
          Colors.white.withOpacity(0.85),
        ],
        stops: const [0.0, 0.12, 0.25, 0.40, 0.50, 0.62, 0.75, 0.88, 1.0],
      );
      final dispersionPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = sweep.createShader(rect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.7);
      canvas.drawRRect(rr, dispersionPaint);
    }

    // ---- 5. 顶部整体高光带（左上偏亮）----
    canvas.save();
    canvas.clipRRect(rrect);
    final topGlow = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: const Alignment(0.2, 0.85),
        colors: [
          Colors.white.withOpacity(0.26),
          Colors.white.withOpacity(0.06),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.22, 0.55],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, topGlow);
    canvas.restore();

    // ---- 6. 左上角一道弯的高光（最亮的一笔）----
    final cornerW = (size.width * 0.30).clamp(20.0, 150.0);
    final cornerH = (size.height * 0.42).clamp(14.0, 60.0);
    final path = Path()
      ..moveTo(10 + cornerW * 0.15, 12)
      ..lineTo(10 + cornerW, 12);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withOpacity(0.95)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.6),
    );
    final path2 = Path()
      ..moveTo(12, 10 + cornerH * 0.2)
      ..lineTo(12, 10 + cornerH);
    canvas.drawPath(
      path2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withOpacity(0.80)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.6),
    );

    // ---- 7. 右下补光（次高光，表现「光穿过玻璃」）----
    canvas.save();
    canvas.clipRRect(rrect);
    final bottomGlow = Paint()
      ..shader = LinearGradient(
        begin: const Alignment(0.5, 0.55),
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.14),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bottomGlow);
    canvas.restore();

    // ---- 8. 贴地极淡投影（只留一点点，不要灰影）----
    canvas.drawRRect(
      rrect.inflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF3C4860).withOpacity(0.08),
    );
  }

  @override
  bool shouldRepaint(covariant _GlassEdgePainter old) =>
      old.radius != radius ||
      old.bezel != bezel ||
      old.dispersion != dispersion ||
      old.accent != accent;
}