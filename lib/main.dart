import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/api.dart';
import 'pages/home_page.dart';
import 'pages/me_page.dart';
import 'pages/login_page.dart';
import 'widgets/glass_dock.dart';
import 'widgets/scene_background.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const LingduApp());
}

const kBrand = Color(0xFF2B6FFF);
const kInk = Color(0xFF1A1E26);
const kInk2 = Color(0xFF5A6474);
const kInk3 = Color(0xFF97A0B0);
const kBg = Color(0xFFF4F6FA);
const kLine = Color(0x121A1E26);

class LingduApp extends StatelessWidget {
  const LingduApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '凌度的小窝',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: kBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kBrand,
          brightness: Brightness.light,
        ),
      ),
      home: const BootPage(),
    );
  }
}

class BootPage extends StatefulWidget {
  const BootPage({super.key});
  @override
  State<BootPage> createState() => _BootPageState();
}

class _BootPageState extends State<BootPage> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await Api.restore();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ShellPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(strokeWidth: 2.4, color: kBrand),
        ),
      ),
    );
  }
}

/// 主框架
class ShellPage extends StatefulWidget {
  const ShellPage({super.key});
  @override
  State<ShellPage> createState() => ShellPageState();
}

class ShellPageState extends State<ShellPage> {
  int _index = 0;
  int _meReloadTick = 0;

  final List<DockItem> _dockItems = const [
    DockItem(Icons.home_outlined, '首页'),
    DockItem(Icons.grid_view_rounded, '软件'),
    DockItem(Icons.code_rounded, '脚本'),
    DockItem(Icons.folder_outlined, '资源'),
    DockItem(Icons.person_outline_rounded, '我的'),
  ];

  @override
  Widget build(BuildContext context) {
    // 每次切到「我的」都重建，保证收藏列表是最新的
    final pages = <Widget>[
      const HomePage(key: ValueKey('home'), kind: ''),
      const HomePage(key: ValueKey('sw'), kind: 'software'),
      const HomePage(key: ValueKey('sc'), kind: 'script'),
      const HomePage(key: ValueKey('re'), kind: 'resource'),
      MePage(key: ValueKey('me$_meReloadTick')),
    ];

    return Scaffold(
      backgroundColor: kBg,
      body: SceneBackground(
        child: Stack(
        children: [
          // 内容层（底部留出底栏空间）
          Positioned.fill(
            child: IndexedStack(index: _index, children: pages),
          ),

          // 玻璃底栏
          GlassDock(
            currentIndex: _index,
            items: _dockItems,
            onTap: (i) async {
              if (i == 4 && !Api.loggedIn) {
                final ok = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                );
                if (ok == true) {
                  setState(() {
                    _meReloadTick++;
                    _index = 4;
                  });
                }
                return;
              }
              if (i == 4) _meReloadTick++;
              setState(() => _index = i);
            },
          ),
        ],
        ),
      ),
    );
  }
}