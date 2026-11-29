import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// API 客户端 + 会话管理
class Api {
  static const String base = 'https://lingdun.icu';

  static String? _token;
  static Map<String, dynamic>? _user;

  static String? get token => _token;
  static Map<String, dynamic>? get user => _user;
  static bool get loggedIn => _token != null && _token!.isNotEmpty;

  /// 启动时恢复会话
  static Future<void> restore() async {
    final sp = await SharedPreferences.getInstance();
    _token = sp.getString('token');
    final u = sp.getString('user');
    if (u != null && u.isNotEmpty) {
      try {
        _user = jsonDecode(u) as Map<String, dynamic>;
      } catch (_) {}
    }
  }

  static Future<void> _save(String token, Map<String, dynamic> user) async {
    _token = token;
    _user = user;
    final sp = await SharedPreferences.getInstance();
    await sp.setString('token', token);
    await sp.setString('user', jsonEncode(user));
  }

  static Future<void> logout() async {
    _token = null;
    _user = null;
    final sp = await SharedPreferences.getInstance();
    await sp.remove('token');
    await sp.remove('user');
  }

  static Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (_token != null && _token!.isNotEmpty)
          'Authorization': 'Bearer $_token',
      };

  // ---------- 列表 ----------
  static Future<Map<String, dynamic>> list({
    String kind = '',
    String cat = '',
    String q = '',
    int page = 1,
  }) async {
    final qs = <String>[];
    if (kind.isNotEmpty) qs.add('kind=${Uri.encodeComponent(kind)}');
    if (cat.isNotEmpty) qs.add('cat=${Uri.encodeComponent(cat)}');
    if (q.isNotEmpty) qs.add('q=${Uri.encodeComponent(q)}');
    if (page > 1) qs.add('p=$page');

    final url = '$base/api/list${qs.isEmpty ? '' : '?' + qs.join('&')}';
    final r = await http.get(Uri.parse(url), headers: _headers).timeout(
          const Duration(seconds: 15),
        );
    if (r.statusCode != 200) {
      throw Exception('HTTP ${r.statusCode}');
    }
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }

  // ---------- 详情 ----------
  static Future<Map<String, dynamic>> detail(String slug) async {
    final url = '$base/api/item/${Uri.encodeComponent(slug)}';
    final r = await http.get(Uri.parse(url), headers: _headers).timeout(
          const Duration(seconds: 15),
        );
    if (r.statusCode != 200) {
      throw Exception('HTTP ${r.statusCode}');
    }
    return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
  }

  // ---------- 登录 ----------
  static Future<String?> login(String username, String password) async {
    try {
      final r = await http.post(
        Uri.parse('$base/api/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      ).timeout(const Duration(seconds: 15));

      final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      if (d['ok'] == true) {
        await _save(d['token'] as String, d['user'] as Map<String, dynamic>);
        return null;
      }
      return (d['msg'] ?? '登录失败').toString();
    } catch (e) {
      return '网络错误：$e';
    }
  }

  // ---------- 收藏：切换 ----------
  static Future<bool?> toggleFav(int itemId) async {
    if (!loggedIn) return null;
    try {
      final r = await http.post(
        Uri.parse('$base/api/fav'),
        headers: {..._headers, 'Content-Type': 'application/json'},
        body: jsonEncode({'item_id': itemId}),
      ).timeout(const Duration(seconds: 10));
      final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      if (d['ok'] == true) return d['fav'] == true;
      return null;
    } catch (_) {
      return null;
    }
  }

  // ---------- 收藏：查询状态 ----------
  static Future<bool> favState(int itemId) async {
    if (!loggedIn) return false;
    try {
      final r = await http.get(
        Uri.parse('$base/api/fav-state?item_id=$itemId'),
        headers: _headers,
      ).timeout(const Duration(seconds: 8));
      final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      return d['fav'] == true;
    } catch (_) {
      return false;
    }
  }

  // ---------- 收藏列表 ----------
  static Future<List<dynamic>> favs() async {
    if (!loggedIn) return [];
    try {
      final r = await http.get(
        Uri.parse('$base/api/favs'),
        headers: _headers,
      ).timeout(const Duration(seconds: 10));
      final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      if (d['ok'] == true) return (d['items'] as List?) ?? [];
      return [];
    } catch (_) {
      return [];
    }
  }

  // ---------- 登出（服务端） ----------
  static Future<void> logoutServer() async {
    try {
      await http.post(
        Uri.parse('$base/api/logout'),
        headers: _headers,
      ).timeout(const Duration(seconds: 6));
    } catch (_) {}
    await logout();
  }

  // ---------- 注册 ----------
  static Future<String?> register(
    String username,
    String password, {
    String email = '',
  }) async {
    try {
      final r = await http.post(
        Uri.parse('$base/api/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password': password,
          'email': email,
        }),
      ).timeout(const Duration(seconds: 15));

      final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      if (d['ok'] == true) {
        await _save(d['token'] as String, d['user'] as Map<String, dynamic>);
        return null;
      }
      return (d['msg'] ?? '注册失败').toString();
    } catch (e) {
      return '网络错误：$e';
    }
  }
}