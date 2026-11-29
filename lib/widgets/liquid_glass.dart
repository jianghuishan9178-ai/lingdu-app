import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// 液态玻璃 · 严格按素材六层实现
///
/// 素材原文（「液态玻璃控件」README）：
///   「玻璃里面几乎不糊、不加白、不加灰，背后的底板、别的玻璃投过来的
///     彩光都原样看得见；每块玻璃自己的灰影不画进它自己的背景副本里
///     （不然玻璃会发灰），只留彩色焦散。厚度全靠边上的细线和折射。」
///
/// 六层：
///   ① 背景模糊    —— 折射开时模糊降到 0.4px（几乎不糊）
///   ② 边缘折射    —— GLSL 位移图，只在圆角边缘那圈推
///   ③ 高光暗边    —— 外沿亮线 + 斜面暗影 + 内沿亮线 + 左上弯高光
///   ④ 色散彩边    —— R/G/B 各推不同距离
///   ⑤ 彩色焦散影  —— 玻璃右下方的彩色光斑（不是灰影）
///   ⑥ 场景        —— 由外部提供（SceneBackground）
class LiquidGlass extends StatefulWidget {
  final Widget? child;
  final double radius;
  final double bezel;
  final double refract;
  final double dispersion;
  final double blur;
  final bool showCaustic;
  final EdgeInsets padding;
  final double? width;
  final double? height;
  final bool strong;

  const LiquidGlass({
    super.key,
    this.child,
    this.radius = 20,
    this.bezel = 20,
    this.refract = 26,
    this.dispersion = 1.0,
    this.blur = 0.4,
    this.showCaustic = false,
    this.padding = const EdgeInsets.all(16),
    this.width,
    this.height,
    this.strong = false,
  });

  @override
  State<LiquidGlass> createState() => _LiquidGlassState();
}

class _LiquidGlassState extends State<LiquidGlass> {
  static ui.FragmentShader? _shader;
  static bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (_shader == null && !_failed) _load();
  }

  Future<void> _load() async {
    try {
      final prog = await ui.FragmentProgram.fromAsset('shaders/glass_refract.frag');
      _shader = prog.fragmentShader();
      if (mounted) setState(() {});
    } catch (e) {
      _failed = true;
      debugPrint('[LiquidGlass] shader 加载失败: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = widget.width ?? c.maxWidth;
        final h = widget.height ?? c.maxHeight;
        if (w <= 0 || h <= 0) return const SizedBox.shrink();

        final r = widget.radius.clamp(0.0, h / 2);

        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // ⑤ 彩色焦散影（垫在玻璃右下方，大半露在外面）
              if (widget.showCaustic) _caustic(w, h, r),

              // ①②④ 玻璃主体
              ClipRRect(
                borderRadius: BorderRadius.circular(r),
                child: SizedBox(
                  width: w,
                  height: h,
                  child: _glassBody(w, h, r),
                ),
              ),

              // ③ 高光暗边
              Positioned.fill(
                child: IgnorePointer(
                  child: _edges(w, h, r),
                ),
              ),

              // 内容
              Positioned.fill(
                child: Padding(padding: widget.padding, child: widget.child),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------- ⑤ 彩色焦散影 ----------
  Widget _caustic(double w, double h, double r) {
    return Positioned(
      left: 20,
      right: 8,
      top: h * 0.45,
      height: h * 0.85,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0x992B6FFF),
                Color(0x8C8B5CF6),
                Color(0x7322D3EE),
              ],
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }

  // ---------- ①②④ 玻璃主体 ----------
  Widget _glassBody(double w, double h, double r) {
    debugPrint('[GLASS] body w=$w h=$h r=$r shader=${_shader != null}');
    return Stack(
      fit: StackFit.expand,
      children: [
        // ② ④ 折射 + 色散
        if (_shader != null)
          BackdropFilter(
            filter: ui.ImageFilter.shader(_makeShader(w, h, r)),
            child: const SizedBox.expand(),
          ),

        // ① 极轻模糊（折射开时几乎不糊）
        if (widget.blur > 0.01)
          BackdropFilter(
            filter: ui.ImageFilter.blur(
              sigmaX: widget.blur,
              sigmaY: widget.blur,
            ),
            child: const SizedBox.expand(),
          ),
        // 无 shader 时降级：明显一点的磨砂
        if (_shader == null)
          BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: const SizedBox.expand(),
          ),
      ],
    );
  }

  ui.ImageFilter _makeShader(double w, double h, double r) {
    final sh = _shader!
      ..setFloat(0, w)
      ..setFloat(1, h)
      ..setFloat(2, r)
      ..setFloat(3, widget.bezel)
      ..setFloat(4, widget.refract)
      ..setFloat(5, widget.dispersion);
    return ui.ImageFilter.shader(sh);
  }

  // ---------- ③ 高光暗边 ----------
  Widget _edges(double w, double h, double r) {
    final bz = widget.bezel.clamp(2.0, 40.0);
    final innerK = (bz * 0.3).clamp(1.0, 12.0);

    return Stack(
      children: [
        // 斜面暗影（外沿向内极淡暗色）
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF28344C).withOpacity(0.10),
                  blurRadius: bz * 0.5,
                  spreadRadius: -1,
                ),
              ],
            ),
          ),
        ),

        // 外沿亮线
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              border: Border.all(
                color: Colors.white.withOpacity(0.95),
                width: 1.4,
              ),
            ),
          ),
        ),

        // 内沿亮线（第二道，表现厚度）
        Positioned(
          left: innerK,
          top: innerK,
          right: innerK,
          bottom: innerK,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular((r - innerK).clamp(0.0, 999.0)),
              border: Border.all(
                color: Colors.white.withOpacity(0.42),
                width: 0.9,
              ),
            ),
          ),
        ),

        // 顶部整体高光（光从左上来）
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: const Alignment(0.1, 0.8),
                colors: [
                  Colors.white.withOpacity(0.22),
                  Colors.white.withOpacity(0.04),
                  Colors.white.withOpacity(0.0),
                ],
                stops: const [0.0, 0.20, 0.50],
              ),
            ),
          ),
        ),

        // 左上角弯的高光（最亮的一笔）
        Positioned(
          left: 9,
          top: 9,
          width: (w * 0.34).clamp(24.0, 160.0),
          height: (h * 0.40).clamp(16.0, 56.0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular((r - 6).clamp(0.0, 999.0)),
              ),
              border: Border(
                top: BorderSide(
                  color: Colors.white.withOpacity(1.0),
                  width: 2.6,
                ),
                left: BorderSide(
                  color: Colors.white.withOpacity(0.85),
                  width: 2.2,
                ),
              ),
            ),
          ),
        ),

        // 底部次高光
        Positioned(
          left: 14,
          right: 14,
          bottom: 1.5,
          height: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withOpacity(0.0),
                  Colors.white.withOpacity(0.38),
                  Colors.white.withOpacity(0.0),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}