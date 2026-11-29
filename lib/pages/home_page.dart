import 'package:flutter/material.dart';
import '../services/api.dart';
import '../main.dart';
import 'detail_page.dart';
import '../widgets/liquid_glass.dart';

/// 列表页
class HomePage extends StatefulWidget {
  final String kind;
  const HomePage({super.key, required this.kind});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scroll = ScrollController();
  final _searchCtrl = TextEditingController();

  List<dynamic> _items = [];
  List<dynamic> _cats = [];
  int _total = 0;
  int _page = 1;
  int _pages = 1;
  String _cat = '';
  String _q = '';
  bool _loading = true;
  String? _error;

  double _titleSize = 30;
  bool _searchMode = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
  }

  void _onScroll() {
    final y = _scroll.offset;
    final p = (y / 150).clamp(0.0, 1.0);
    final s = 30 - 13 * p;
    if ((s - _titleSize).abs() > 0.3) {
      setState(() => _titleSize = s);
    }
  }

  Future<void> _load({bool append = false}) async {
    if (!append) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final d = await Api.list(kind: widget.kind, cat: _cat, q: _q, page: _page);
      setState(() {
        if (append) {
          _items = [..._items, ...(d['items'] as List)];
        } else {
          _items = d['items'] as List;
        }
        _cats = (d['cats'] as List?) ?? [];
        _total = ((d['stats'] as Map?)?['total'] as num?)?.toInt() ?? 0;
        _pages = (d['pages'] as num?)?.toInt() ?? 1;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = '加载失败：$e';
        _loading = false;
      });
    }
  }

  void _doSearch(String v) {
    _q = v.trim();
    _page = 1;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // 顶栏
          _buildTopBar(),
          // 内容
          Expanded(
            child: _loading
                ? _buildSkeleton()
                : _error != null
                    ? _buildError()
                    : _buildList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.78),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.9)),
        boxShadow: [
          BoxShadow(
            color: kInk.withOpacity(0.07),
            blurRadius: 18,
            offset: const Offset(0, 2),
            spreadRadius: -8,
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          // 品牌标记
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5B9BFF), Color(0xFF2B6FFF)],
              ),
            ),
          ),
          const SizedBox(width: 9),
          if (!_searchMode)
            const Expanded(
              child: Text(
                '凌度的小窝',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: kInk,
                ),
              ),
            )
          else
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                style: const TextStyle(fontSize: 13.5, color: kInk),
                decoration: const InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: '搜索…',
                  hintStyle: TextStyle(fontSize: 13.5, color: kInk3),
                ),
                onSubmitted: _doSearch,
                onChanged: (v) {
                  if (v.isEmpty && _q.isNotEmpty) _doSearch('');
                },
              ),
            ),
          // 搜索按钮
          GestureDetector(
            onTap: () {
              if (_searchMode) {
                _doSearch(_searchCtrl.text);
              } else {
                setState(() => _searchMode = true);
              }
            },
            child: Container(
              width: 36,
              height: 36,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: kBrand,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                _searchMode ? Icons.check_rounded : Icons.search_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 0),
      children: [
        _sk(width: 110, height: 28),
        const SizedBox(height: 8),
        _sk(width: 70, height: 12),
        const SizedBox(height: 20),
        _sk(width: double.infinity, height: 190, radius: 18),
        const SizedBox(height: 12),
        _sk(width: double.infinity, height: 200, radius: 16),
      ],
    );
  }

  Widget _sk({
    required double width,
    required double height,
    double radius = 8,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFFE9ECF2),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 40, color: kInk3),
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(fontSize: 13, color: kInk2)),
          const SizedBox(height: 14),
          TextButton(
            onPressed: () => _load(),
            child: const Text('重试', style: TextStyle(color: kBrand)),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    final first = _items.isNotEmpty ? _items[0] : null;
    final rest = _items.length > 1 ? _items.sublist(1) : [];

    return RefreshIndicator(
      color: kBrand,
      onRefresh: () async {
        _page = 1;
        await _load();
      },
      child: CustomScrollView(
        controller: _scroll,
        slivers: [
          // 大标题
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: Duration.zero,
                    style: TextStyle(
                      fontSize: _titleSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.9,
                      color: kInk,
                      height: 1.2,
                    ),
                    child: Text(_q.isEmpty ? '发现' : '「$_q」'),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$_total 个条目${_q.isNotEmpty ? ' · 匹配 ${_items.length} 个' : ''}',
                    style: const TextStyle(fontSize: 12.5, color: kInk3),
                  ),
                ],
              ),
            ),
          ),

          // 分类横滑
          SliverToBoxAdapter(
            child: SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: _cats.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final isAll = i == 0;
                  final on = isAll ? _cat.isEmpty : _cat == _cats[i - 1]['category'];
                  final label = isAll ? '全部' : _cats[i - 1]['category'] as String;
                  final n = isAll ? null : _cats[i - 1]['c'];
                  return GestureDetector(
                    onTap: () {
                      _cat = isAll ? '' : (_cats[i - 1]['category'] as String);
                      _page = 1;
                      _load();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: on ? kBrand : Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: on ? kBrand : kLine,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                              color: on ? Colors.white : kInk2,
                            ),
                          ),
                          if (n != null) ...[
                            const SizedBox(width: 5),
                            Text(
                              '$n',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: on
                                    ? Colors.white.withOpacity(0.75)
                                    : kInk3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),

          // 首条大卡
          if (first != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: _HeroCard(item: first),
              ),
            ),

          // 其余列表
          if (rest.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
              sliver: SliverToBoxAdapter(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kLine),
                  ),
                  child: Column(
                    children: List.generate(rest.length, (i) {
                      return _RowItem(
                        item: rest[i],
                        isLast: i == rest.length - 1,
                      );
                    }),
                  ),
                ),
              ),
            ),

          // 加载更多
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 130),
              child: _page < _pages
                  ? Center(
                      child: TextButton(
                        onPressed: () {
                          _page++;
                          _load(append: true);
                        },
                        child: const Text(
                          '加载更多',
                          style: TextStyle(color: kBrand),
                        ),
                      ),
                    )
                  : Center(
                      child: Text(
                        _items.isEmpty ? '' : '— 已经到底了 —',
                        style: const TextStyle(fontSize: 11.5, color: kInk3),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
//  首条大卡
// ============================================================
class _HeroCard extends StatelessWidget {
  final dynamic item;
  const _HeroCard({required this.item});

  static const _kindTxt = {
    'software': '软件',
    'script': '脚本',
    'resource': '资源',
  };

  @override
  Widget build(BuildContext context) {
    final kind = (item['kind'] ?? '') as String;
    final cat = (item['category'] ?? '') as String;

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DetailPage(slug: item['slug'])),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kLine),
          boxShadow: [
            BoxShadow(
              color: kInk.withOpacity(0.07),
              blurRadius: 18,
              offset: const Offset(0, 3),
              spreadRadius: -10,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 封面
            Container(
              height: 100,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF4F7CFF), Color(0xFF93AAFF)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _KindTag(kind: kind, text: _kindTxt[kind] ?? '其他'),
                      if (cat.isNotEmpty) ...[
                        const SizedBox(width: 7),
                        Text(
                          cat,
                          style: const TextStyle(fontSize: 11, color: kInk3),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    (item['title'] ?? '') as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.25,
                      height: 1.4,
                      color: kInk,
                    ),
                  ),
                  if ((item['summary'] ?? '') != '') ...[
                    const SizedBox(height: 6),
                    Text(
                      item['summary'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: kInk2,
                        height: 1.6,
                      ),
                    ),
                  ],
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      if ((item['stars'] ?? '') != '')
                        Text(
                          '★ ${item['stars']}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFE8A100),
                          ),
                        ),
                      const Spacer(),
                      Text(
                        (item['time_text'] ?? '') as String,
                        style: const TextStyle(fontSize: 11.5, color: kInk3),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
//  列表行
// ============================================================
class _RowItem extends StatelessWidget {
  final dynamic item;
  final bool isLast;
  const _RowItem({required this.item, required this.isLast});

  static const _kindTxt = {
    'software': '软件',
    'script': '脚本',
    'resource': '资源',
  };

  @override
  Widget build(BuildContext context) {
    final kind = (item['kind'] ?? '') as String;
    final cat = (item['category'] ?? '') as String;
    final sum = (item['summary'] ?? '') as String;
    final stars = (item['stars'] ?? '') as String;

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DetailPage(slug: item['slug'])),
        );
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(
                  bottom: BorderSide(
                    color: Colors.black.withOpacity(0.045),
                    width: 1,
                  ),
                ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _KindTag(kind: kind, text: _kindTxt[kind] ?? '其他', small: true),
                      if (cat.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Text(
                          cat,
                          style: const TextStyle(fontSize: 10.5, color: kInk3),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    (item['title'] ?? '') as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.8,
                      fontWeight: FontWeight.w600,
                      height: 1.42,
                      color: kInk,
                    ),
                  ),
                  if (sum.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      sum,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.8, color: kInk3),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (stars.isNotEmpty)
                  Text(
                    '★ $stars',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE8A100),
                    ),
                  ),
                const SizedBox(height: 5),
                Text(
                  (item['time_text'] ?? '') as String,
                  style: const TextStyle(fontSize: 10.5, color: kInk3),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KindTag extends StatelessWidget {
  final String kind;
  final String text;
  final bool small;
  const _KindTag({required this.kind, required this.text, this.small = false});

  @override
  Widget build(BuildContext context) {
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
      padding: EdgeInsets.symmetric(
        horizontal: small ? 7 : 8,
        vertical: small ? 2 : 2.5,
      ),
      decoration: BoxDecoration(
        color: c.withOpacity(0.10),
        borderRadius: BorderRadius.circular(small ? 5 : 6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: small ? 10 : 10.5,
          fontWeight: FontWeight.w700,
          color: c,
        ),
      ),
    );
  }
}