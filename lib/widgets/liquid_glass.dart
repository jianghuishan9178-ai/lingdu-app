import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 液态玻璃 · 六层完整实现
///
/// 移植自素材库「液态玻璃控件」（画心人 simot0etf）的六层做法：
///   ① 背景模糊      —— 折射开启时模糊降到极低，保持通透
///   ② 边缘折射      —— GLSL SDF 位移图，只在圆角边缘推动背景
///   ③ 高光暗边      —— 外沿亮线 + 内沿亮线 + 斜面暗影，全靠细线表现厚度
///   ④ 色散彩边      —— R/G/B 三通道各推不同距离
///   ⑤ 彩色焦散影    —— 玻璃下方垫一层模糊的彩色光
///   ⑥ 场景          —— 由外部背景提供
///
/// 关键：不是「磨砂加白底」，而是「几乎不糊 + 边缘弯折」。
class LiquidGlass extends StatefulWidget {
  final Widget? child;
  final double radius;
  final double refractStrength;
  final double dispersionStrength;
  final double bezel;
  final double blur;
  final double tintOpacity;
  final bool refraction;
  final bool showCaustic;
  final EdgeInsets padding;
  final double? width;
  final double? height;
  final Color? causticColor;

  const LiquidGlass({
    super.key,
    this.child,
    this.radius = 20,
    this.refractStrength = 26,
    this.dispersionStrength = 1.0,
    this.bezel = 22,
    this.blur = 0.6,
    this.tintOpacity = 0.06,
    this.refraction = true,
    this.showCaustic = false,
    this.padding = const EdgeInsets.all(16),
    this.width,
    this.height,
    this.causticColor,
  });

  @override
  State<LiquidGlass> createState() => _LiquidGlassState();
}

class _LiquidGlassState extends State<LiquidGlass> {
  static ui.FragmentShader? _shader;
  static bool _shaderFailed = false;

  @override
  void initState() {
    super.initState();
    if (_shader == null && !_shaderFailed) {
      _loadShader();
    }
  }

  Future<void> _loadShader() async {
    try {
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/glass_refract.frag',
      );
      _shader = program.fragmentShader();
      if (mounted) setState(() {});
    } catch (e) {
      _shaderFailed = true;
      debugPrint('[LiquidGlass] shader 加载失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = widget.width ?? constraints.maxWidth;
        final h = widget.height ?? constraints.maxHeight;

        // 内容层
        final content = Padding(
          padding: widget.padding,
          child: widget.child,
        );

        // ① ② ④ 玻璃本体：背景模糊 + 折射 + 色散
        Widget glassBody = _buildGlassLayer(w, h);

        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: Stack(
            children: [
              // ⑤ 彩色焦散影（垫在后面）
              if (widget.showCaustic)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: -14,
                  height: 32,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: [
                            (widget.causticColor ?? const Color(0xFF2B6FFF))
                                .withOpacity(0.42),
                            const Color(0xFF8B5CF6).withOpacity(0.32),
                            const Color(0xFF22D3EE).withOpacity(0.26),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (widget.causticColor ?? const Color(0xFF2B6FFF))
                                .withOpacity(0.32),
                            blurRadius: 26,
                            offset: const Offset(0, 8),
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // 玻璃主体
              ClipRRect(
                borderRadius: BorderRadius.circular(widget.radius),
                child: SizedBox(width: w, height: h, child: glassBody),
              ),

              // ③ 高光暗边（多层叠加表现厚度）
              Positioned.fill(
                child: IgnorePointer(
                  child: _GlassEdges(
                    radius: widget.radius,
                    bezel: widget.bezel,
                  ),
                ),
              ),

              // 内容
              Positioned.fill(child: content),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGlassLayer(double w, double h) {
    // 有 shader 且开启折射 → 真折射
    if (widget.refraction && _shader != null && w > 0 && h > 0) {
      return _RefractLayer(
        shader: _shader!,
        width: w,
        height: h,
        radius: widget.radius,
        bezel: widget.bezel,
        refract: widget.refractStrength,
        disp: widget.dispersionStrength,
        blur: widget.blur,
        tint: widget.tintOpacity,
      );
    }
    // 降级：只用模糊
    return _BlurOnlyLayer(
      blur: widget.blur * 4,
      tint: widget.tintOpacity,
    );
  }
}

/// 真折射层：BackdropFilter + FragmentShader
class _RefractLayer extends StatelessWidget {
  final ui.FragmentShader shader;
  final double width;
  final double height;
  final double radius;
  final double bezel;
  final double refract;
  final double disp;
  final double blur;
  final double tint;

  const _RefractLayer({
    required this.shader,
    required this.width,
    required this.height,
    required this.radius,
    required this.bezel,
    required this.refract,
    required this.disp,
    required this.blur,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    shader
      ..setFloat(0, width)
      ..setFloat(1, height)
      ..setFloat(2, radius)
      ..setFloat(3, bezel)
      ..setFloat(4, refract)
      ..setFloat(5, disp);

    // 注意：ImageFilter.shader 需要 Flutter 3.27+。
    // 这里做运行时判断，低版本自动退回高质量模糊（仍保留多层高光）。
    ui.ImageFilter? shaderFilter;
    try {
      shaderFilter = ui.ImageFilter.shader(shader);
    } catch (_) {
      shaderFilter = null;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // 折射（如果支持）
        if (shaderFilter != null)
          BackdropFilter(
            filter: shaderFilter,
            child: const SizedBox.expand(),
          ),
        // 轻度模糊：折射开启时几乎不糊，保证通透
        if (blur > 0.01)
          BackdropFilter(
            filter: ui.ImageFilter.blur(
              sigmaX: shaderFilter != null ? blur : blur * 5,
              sigmaY: shaderFilter != null ? blur : blur * 5,
            ),
            child: const SizedBox.expand(),
          ),
        // 极淡的白色调
        ColoredBox(
          color: Colors.white.withOpacity(
            shaderFilter != null ? tint : tint + 0.10,
          ),
        ),
      ],
    );
  }
}

class _BlurOnlyLayer extends StatelessWidget {
  final double blur;
  final double tint;
  const _BlurOnlyLayer({required this.blur, required this.tint});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: const SizedBox.expand(),
        ),
        ColoredBox(color: Colors.white.withOpacity(tint + 0.12)),
      ],
    );
  }
}

/// ③ 高光暗边：四层细线
class _GlassEdges extends StatelessWidget {
  final double radius;
  final double bezel;
  const _GlassEdges({required this.radius, required this.bezel});

  @override
  Widget build(BuildContext context) {
    final bz = bezel.clamp(0, 64).toDouble();
    final innerK = (bz * 0.3).roundToDouble();

    return Stack(
      children: [
        // 外沿：一圈极细的亮线 + 内斜面淡影
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: Colors.white.withOpacity(0.90),
                width: 1.2,
              ),
            ),
          ),
        ),

        // 内沿第二道亮线（表现「斜面」的厚度）
        if (innerK > 0)
          Positioned(
            left: innerK,
            top: innerK,
            right: innerK,
            bottom: innerK,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius:
                    BorderRadius.circular((radius - innerK).clamp(4, 999)),
                border: Border.all(
                  color: Colors.white.withOpacity(0.55),
                  width: 0.8,
                ),
              ),
            ),
          ),

        // 顶部高光渐变（光从左上打来）
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: const Alignment(0.3, 0.9),
                colors: [
                  Colors.white.withOpacity(0.20),
                  Colors.white.withOpacity(0.0),
                  Colors.white.withOpacity(0.0),
                ],
                stops: const [0.0, 0.30, 1.0],
              ),
            ),
          ),
        ),

        // 左上角一道弯的高光（最亮的一笔）
        Positioned(
          left: 8,
          top: 8,
          width: 60,
          height: 34,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                ),
                border: Border(
                  top: BorderSide(
                    color: Colors.white.withOpacity(0.95),
                    width: 2.2,
                  ),
                  left: BorderSide(
                    color: Colors.white.withOpacity(0.95),
                    width: 2.2,
                  ),
                ),
              ),
            ),
          ),
        ),

        // 底部一道次高光
        Positioned(
          left: 12,
          right: 12,
          bottom: 1,
          height: 1,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0),
                    Colors.white.withOpacity(0.35),
                    Colors.white.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}