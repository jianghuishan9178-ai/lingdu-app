import 'package:flutter/material.dart';
import '../services/api.dart';
import '../main.dart';
import 'login_page.dart';
import 'detail_page.dart';

/// 我的页面：账号信息 + 收藏列表
class MePage extends StatefulWidget {
  const MePage({super.key});

  @override
  State<MePage> createState() => _MePageState();
}

class _MePageState extends State<MePage> {
  List<dynamic> _favs = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!Api.loggedIn) {
      setState(() {
        _loading = false;
        _favs = [];
      });
      return;
    }
    setState(() => _loading = true);
    final list = await Api.favs();
    if (!mounted) return;
    setState(() {
      _favs = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final u = Api.user;

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: kBrand,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 130),
          children: [
            // 标题
            const Text(
              '我的',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.9,
                color: kInk,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 16),

            // 账号卡片
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: kLine),
              ),
              child: u == null
                  ? Column(
                      children: [
                        const Icon(Icons.person_outline_rounded,
                            size: 40, color: kInk3),
                        const SizedBox(height: 10),
                        const Text(
                          '还没有登录',
                          style: TextStyle(fontSize: 14, color: kInk2),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: GestureDetector(
                            onTap: () async {
                              final ok = await Navigator.of(context).push<bool>(
                                MaterialPageRoute(
                                    builder: (_) => const LoginPage()),
                              );
                              if (ok == true) _load();
                            },
                            child: Container(
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF2B6FFF), Color(0xFF5B9BFF)],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                '登录 / 注册',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF5B9BFF), Color(0xFF1B4FD8)],
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            (u['nickname'] as String? ?? 'U').substring(0, 1),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (u['nickname'] ?? u['username'] ?? '') as String,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: kInk,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                (u['email'] ?? '') == ''
                                    ? '未绑定邮箱'
                                    : u['email'] as String,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: kInk3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            await Api.logoutServer();
                            if (mounted) setState(() {});
                          },
                          child: const Text(
                            '退出',
                            style: TextStyle(fontSize: 12.5, color: kInk3),
                          ),
                        ),
                      ],
                    ),
            ),

            const SizedBox(height: 22),

            // 收藏标题
            Row(
              children: [
                const Text(
                  '我的收藏',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: kInk,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${_favs.length}',
                  style: const TextStyle(fontSize: 12, color: kInk3),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: kBrand,
                    ),
                  ),
                ),
              )
            else if (u == null)
              _emptyBox('登录后可收藏条目')
            else if (_favs.isEmpty)
              _emptyBox('还没有收藏')
            else
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kLine),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: List.generate(_favs.length, (i) {
                    final it = _favs[i];
                    final last = i == _favs.length - 1;
                    return InkWell(
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => DetailPage(slug: it['slug']),
                          ),
                        );
                        _load();
                      },
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
                        decoration: BoxDecoration(
                          border: last
                              ? null
                              : Border(
                                  bottom: BorderSide(
                                    color: Colors.black.withOpacity(0.045),
                                  ),
                                ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (it['title'] ?? '') as String,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.8,
                                      fontWeight: FontWeight.w600,
                                      height: 1.42,
                                      color: kInk,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '收藏于 ${it['time_text'] ?? ''}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: kInk3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: kInk3,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _emptyBox(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kLine),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, color: kInk3),
      ),
    );
  }
}