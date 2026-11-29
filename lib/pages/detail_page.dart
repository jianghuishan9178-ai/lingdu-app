import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api.dart';
import '../main.dart';

/// 详情页
class DetailPage extends StatefulWidget {
  final String slug;
  const DetailPage({super.key, required this.slug});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  Map<String, dynamic>? _item;
  List<dynamic> _related = [];
  bool _loading = true;
  bool _fav = false;

  static const _kindTxt = {
    'software': '软件',
    'script': '脚本',
    'resource': '资源',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await Api.detail(widget.slug);
      if (!mounted) return;
      if (d['ok'] == true) {
        setState(() {
          _item = d['item'] as Map<String, dynamic>;
          _related = (d['related'] as List?) ?? [];
          _loading = false;
        });
        _checkFav();
      } else {
        setState(() => _loading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _checkFav() async {
    if (!Api.loggedIn || _item == null) return;
    try {
      final r = await Api.detail(widget.slug); // 占位，实际用 fav-state
    } catch (_) {}
  }

  Future<void> _toggleFav() async {
    if (!Api.loggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先登录')),
      );
      return;
    }
    if (_item == null) return;
    // 直接调 fav（服务端会返回新状态）
    try {
      final id = _item!['id'] as int;
      final r = await Api.toggleFav(id);
      if (r != null && mounted) {
        setState(() => _fav = r);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(
          backgroundColor: kBg,
          elevation: 0,
          leading: _backBtn(),
        ),
        body: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: kBrand),
          ),
        ),
      );
    }

    if (_item == null) {
      return Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(backgroundColor: kBg, elevation: 0, leading: _backBtn()),
        body: const Center(
          child: Text('页面不存在', style: TextStyle(color: kInk3)),
        ),
      );
    }

    final it = _item!;
    final meta = (it['meta'] as Map?) ?? {};
    final kind = (it['kind'] ?? '') as String;

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: _backBtn(),
        title: const Text(
          '详情',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 40),
        children: [
          // 头部
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: kLine),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _kindTag(kind),
                    if ((it['category'] ?? '') != '') ...[
                      const SizedBox(width: 7),
                      Text(
                        it['category'] as String,
                        style: const TextStyle(fontSize: 11, color: kInk3),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  (it['title'] ?? '') as String,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    height: 1.35,
                    color: kInk,
                  ),
                ),
                if ((it['summary'] ?? '') != '') ...[
                  const SizedBox(height: 8),
                  Text(
                    it['summary'] as String,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: kInk2,
                      height: 1.7,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                // 元信息
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: const BoxDecoration(
                    border: Border.symmetric(
                      horizontal: BorderSide(color: kLine),
                    ),
                  ),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      if ((meta['stars'] ?? '') != '')
                        _metaItem('Star', '${meta['stars']}'),
                      if ((meta['language'] ?? '') != '')
                        _metaItem('语言', '${meta['language']}'),
                      if ((it['author'] ?? '') != '')
                        _metaItem('作者', it['author'] as String),
                      if ((it['version'] ?? '') != '')
                        _metaItem('版本', it['version'] as String),
                      _metaItem('发布', (it['time_text'] ?? '') as String),
                      _metaItem('浏览', '${it['views'] ?? 0}'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // 操作按钮
                Row(
                  children: [
                    if ((it['download_url'] ?? '') != '')
                      Expanded(
                        child: _btn(
                          '前往获取',
                          primary: true,
                          onTap: () {
                            // TODO: 用 url_launcher 打开
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('${it['download_url']}')),
                            );
                          },
                        ),
                      ),
                    if ((it['download_url'] ?? '') != '')
                      const SizedBox(width: 9),
                    GestureDetector(
                      onTap: _toggleFav,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: _fav ? const Color(0xFFFFFBF0) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _fav
                                ? const Color(0xFFE8A100).withOpacity(0.35)
                                : kLine,
                          ),
                        ),
                        child: Icon(
                          _fav ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 22,
                          color: _fav ? const Color(0xFFE8A100) : kInk3,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 简介
          if ((it['description'] ?? '') != '') ...[
            const SizedBox(height: 12),
            _section(
              '简介',
              Text(
                it['description'] as String,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: kInk2,
                  height: 1.85,
                ),
              ),
            ),
          ],

          // 详细信息
          if (meta.isNotEmpty) ...[
            const SizedBox(height: 12),
            _section(
              '详细信息',
              Column(
                children: meta.entries
                    .where((e) =>
                        e.value != null &&
                        e.value != '' &&
                        e.value is! Map &&
                        e.value is! List)
                    .map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 74,
                                child: Text(
                                  e.key,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: kInk3,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  '${e.value}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: kInk,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ))
                    .toList(),
              ),
            ),
          ],

          // 相关推荐
          if (_related.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              '相关推荐',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: kInk,
              ),
            ),
            const SizedBox(height: 10),
            ...List.generate(_related.length, (i) {
              final r = _related[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => DetailPage(slug: r['slug']),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: kLine),
                    ),
                    child: Text(
                      (r['title'] ?? '') as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: kInk,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _backBtn() {
    return IconButton(
      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: kInk),
      onPressed: () => Navigator.of(context).pop(),
    );
  }

  Widget _kindTag(String kind) {
    late Color c;
    switch (kind) {
      case 'software':
        c = kBrand;
        break;
      case 'script':
        c = const Color(0xFF7C3AED);
        break;
      case 'resource':
        c = const Color(0xFF059669);
        break;
      default:
        c = kInk2;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: c.withOpacity(0.10),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        _kindTxt[kind] ?? '其他',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: c,
        ),
      ),
    );
  }

  Widget _metaItem(String k, String v) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(k, style: const TextStyle(fontSize: 11, color: kInk3)),
        const SizedBox(width: 5),
        Text(v, style: const TextStyle(fontSize: 12.5, color: kInk)),
      ],
    );
  }

  Widget _btn(String text, {bool primary = false, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: primary
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF2B6FFF), Color(0xFF5B9BFF)],
                )
              : null,
          color: primary ? null : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: primary ? null : Border.all(color: kLine),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: primary ? Colors.white : kBrand,
          ),
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 3,
                height: 14,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [kBrand, Color(0xFF5B9BFF)],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: kInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}