import 'package:flutter/material.dart';
import '../services/api.dart';
import '../main.dart';

/// 登录 / 注册页
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _isRegister = false;
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  bool _busy = false;
  String? _err;

  Future<void> _submit() async {
    final u = _userCtrl.text.trim();
    final p = _passCtrl.text;
    final em = _emailCtrl.text.trim();

    if (u.isEmpty || p.isEmpty) {
      setState(() => _err = '请填写用户名和密码');
      return;
    }

    setState(() {
      _busy = true;
      _err = null;
    });

    String? e;
    if (_isRegister) {
      e = await Api.register(u, p, email: em);
    } else {
      e = await Api.login(u, p);
    }

    if (!mounted) return;

    if (e == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _err = e;
        _busy = false;
      });
    }
  }

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 20, color: kInk),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 品牌
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF5B9BFF), Color(0xFF2B6FFF)],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '凌度的小窝',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: kInk,
                      ),
                    ),
                    Text(
                      '软件 · 脚本 · 资源',
                      style: TextStyle(fontSize: 10.5, color: kInk3),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 26),

            Text(
              _isRegister ? '创建账号' : '欢迎回来',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: kInk,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _isRegister ? '注册后可收藏条目、同步浏览记录' : '登录后可收藏条目',
              style: const TextStyle(fontSize: 12.5, color: kInk2),
            ),
            const SizedBox(height: 22),

            if (_err != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE11D48).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFE11D48).withOpacity(0.18),
                  ),
                ),
                child: Text(
                  _err!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFFE11D48),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            _field(
              label: '用户名',
              ctrl: _userCtrl,
              hint: '3-20 位字母或数字',
              extra: const TextInputType.numberWithOptions(),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 13),

            if (_isRegister) ...[
              _field(
                label: '邮箱（可选）',
                ctrl: _emailCtrl,
                hint: '用于找回密码',
                type: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 13),
            ],

            _field(
              label: '密码',
              ctrl: _passCtrl,
              hint: _isRegister ? '至少 6 位' : '输入密码',
              obscure: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 22),

            GestureDetector(
              onTap: _busy ? null : _submit,
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2B6FFF), Color(0xFF5B9BFF)],
                  ),
                  borderRadius: BorderRadius.circular(13),
                  boxShadow: [
                    BoxShadow(
                      color: kBrand.withOpacity(0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                      spreadRadius: -8,
                    ),
                  ],
                ),
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isRegister ? '注 册' : '登 录',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 18),

            Center(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _isRegister = !_isRegister;
                    _err = null;
                  });
                },
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 12.5, color: kInk2),
                    children: [
                      TextSpan(
                        text: _isRegister ? '已有账号？' : '还没有账号？',
                      ),
                      TextSpan(
                        text: _isRegister ? ' 去登录' : ' 立即注册',
                        style: const TextStyle(
                          color: kBrand,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController ctrl,
    String hint = '',
    bool obscure = false,
    TextInputType? type,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    TextInputType? extra,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: kInk2,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8FA),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: const Color(0xFFE4E7EC)),
          ),
          child: TextField(
            controller: ctrl,
            obscureText: obscure,
            keyboardType: type ?? extra,
            textInputAction: textInputAction,
            onSubmitted: onSubmitted,
            style: const TextStyle(fontSize: 14, color: kInk),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 13),
              border: InputBorder.none,
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 13.5, color: kInk3),
            ),
          ),
        ),
      ],
    );
  }
}