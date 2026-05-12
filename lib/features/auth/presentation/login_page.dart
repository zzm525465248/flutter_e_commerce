import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/network/dio_providers.dart';
import '../data/auth_providers.dart';

/// 登录页面，支持密码登录并保存 token；手机号登录暂仅保留 UI。
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  static const _tag = 'LoginPage';

  final _formKey = GlobalKey<FormState>();
  final _accountController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _smsCodeController = TextEditingController();
  final _imageCodeController = TextEditingController();

  int _tabIndex = 0;
  Timer? _timer;
  int _smsLeftSeconds = 0;
  bool _loggingIn = false;
  bool _loadingCaptcha = false;
  bool _sendingSms = false;
  String? _captchaId;
  String? _captchaDataUrl;

  @override
  void initState() {
    super.initState();
    _loadCaptcha();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _accountController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _smsCodeController.dispose();
    _imageCodeController.dispose();
    super.dispose();
  }

  void _startSmsCountDown() {
    if (_smsLeftSeconds > 0) return;
    setState(() => _smsLeftSeconds = 60);

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_smsLeftSeconds <= 1) {
        t.cancel();
        setState(() => _smsLeftSeconds = 0);
        return;
      }
      setState(() => _smsLeftSeconds -= 1);
    });
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _loadCaptcha() async {
    if (_loadingCaptcha) return;
    setState(() => _loadingCaptcha = true);

    try {
      AppLogger.i(_tag, '开始获取图片验证码');
      final dio = ref.read(dioProvider);
      final res = await dio.get<dynamic>(
        '/app/user/login/captcha',
        queryParameters: const {
          'type': 'blockPuzzle',
          'width': 150,
          'height': 50,
        },
        options: Options(
          headers: const <String, dynamic>{
            'Authorization': '',
          },
        ),
      );

      final json = res.data;
      final code = (json is Map) ? json['code'] : null;
      final data = (json is Map) ? json['data'] : null;

      if (code != 1000 || data is! Map) {
        final message = (json is Map ? (json['message']?.toString()) : null) ??
            '获取验证码失败';
        AppLogger.w(_tag, '获取图片验证码失败: $message');
        _showToast(message);
        return;
      }

      final captchaId = data['captchaId']?.toString();
      final captchaData = data['data']?.toString();
      if (captchaId == null || captchaId.isEmpty || captchaData == null) {
        AppLogger.w(_tag, '图片验证码返回数据不完整');
        _showToast('验证码返回异常，请重试');
        return;
      }

      setState(() {
        _captchaId = captchaId;
        _captchaDataUrl = captchaData;
      });
      AppLogger.i(_tag, '获取图片验证码成功');
    } catch (e, st) {
      AppLogger.e(_tag, '获取图片验证码异常', error: e, stackTrace: st);
      _showToast('获取验证码失败，请稍后重试');
    } finally {
      if (mounted) {
        setState(() => _loadingCaptcha = false);
      }
    }
  }

  Uint8List? _captchaImageBytes() {
    try {
      final dataUrl = _captchaDataUrl;
      if (dataUrl == null || dataUrl.isEmpty) return null;
      final commaIndex = dataUrl.indexOf(',');
      if (commaIndex <= 0 || commaIndex >= dataUrl.length - 1) return null;
      final base64Part = dataUrl.substring(commaIndex + 1);
      return base64Decode(base64Part);
    } catch (e, st) {
      AppLogger.e(_tag, '解析图片验证码失败', error: e, stackTrace: st);
      return null;
    }
  }

  Future<void> _sendSmsCode() async {
    if (_sendingSms) return;
    if (_smsLeftSeconds > 0) return;

    final phone = _phoneController.text.trim();
    final captchaId = _captchaId?.trim();
    final captchaCode = _imageCodeController.text.trim();

    if (phone.isEmpty || phone.length < 11) {
      _showToast('请先输入正确手机号');
      return;
    }
    if (captchaId == null || captchaId.isEmpty) {
      _showToast('请先获取图片验证码');
      return;
    }
    if (captchaCode.isEmpty) {
      _showToast('请输入图形验证码');
      return;
    }

    setState(() => _sendingSms = true);
    try {
      AppLogger.i(_tag, '开始请求短信验证码');
      final dio = ref.read(dioProvider);
      final res = await dio.post<dynamic>(
        '/app/user/login/smsCode',
        data: {
          'phone': phone,
          'captchaId': captchaId,
          'code': captchaCode,
        },
        options: Options(
          headers: const <String, dynamic>{
            'Authorization': '',
          },
        ),
      );

      final json = res.data;
      final code = (json is Map) ? json['code'] : null;
      final message = (json is Map ? (json['message']?.toString()) : null) ?? '';
      if (code != 1000) {
        AppLogger.w(_tag, '获取短信验证码失败: $message');
        _showToast(message.isEmpty ? '获取验证码失败' : message);
        await _loadCaptcha();
        return;
      }

      final sms = (json is Map) ? json['data']?.toString() : null;
      if (sms != null && sms.isNotEmpty) {
        _smsCodeController.text = sms;
      }

      _startSmsCountDown();
      _showToast('验证码已发送');
      AppLogger.i(_tag, '获取短信验证码成功');
    } catch (e, st) {
      AppLogger.e(_tag, '获取短信验证码异常', error: e, stackTrace: st);
      _showToast('获取验证码失败，请稍后重试');
    } finally {
      if (mounted) {
        setState(() => _sendingSms = false);
      }
    }
  }

  Future<void> _loginByPassword() async {
    if (_loggingIn) return;
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final phone = _accountController.text.trim();
    final password = _passwordController.text.trim();

    setState(() => _loggingIn = true);
    try {
      AppLogger.i(_tag, '开始密码登录');
      final dio = ref.read(dioProvider);
      final res = await dio.post<dynamic>(
        '/app/user/login/password',
        data: {
          'phone': phone,
          'password': password,
        },
        options: Options(
          headers: const <String, dynamic>{
            'Authorization': '',
          },
        ),
      );

      final json = res.data;
      final code = (json is Map) ? json['code'] : null;
      final message = (json is Map ? (json['message']?.toString()) : null) ?? '';

      if (code != 1000) {
        AppLogger.w(_tag, '密码登录失败: $message');
        _showToast(message.isEmpty ? '登录失败，请稍后重试' : message);
        return;
      }

      final data = (json is Map) ? json['data'] : null;
      final token = (data is Map) ? data['token']?.toString() : null;
      final refreshToken = (data is Map) ? data['refreshToken']?.toString() : null;

      if (token == null || token.isEmpty) {
        AppLogger.w(_tag, '密码登录成功但 token 为空');
        _showToast('登录失败，请稍后重试');
        return;
      }

      final auth = ref.read(authControllerProvider);
      await auth.saveTokens(accessToken: token, refreshToken: refreshToken);

      AppLogger.i(_tag, '密码登录成功');
      if (mounted) {
        _showToast('登录成功');
        context.go('/');
      }
    } catch (e, st) {
      AppLogger.e(_tag, '密码登录异常', error: e, stackTrace: st);
      _showToast('登录失败，请稍后重试');
    } finally {
      if (mounted) {
        setState(() => _loggingIn = false);
      }
    }
  }

  Future<void> _loginByPhone() async {
    if (_loggingIn) return;
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final phone = _phoneController.text.trim();
    final smsCode = _smsCodeController.text.trim();

    setState(() => _loggingIn = true);
    try {
      AppLogger.i(_tag, '开始手机号登录');
      final dio = ref.read(dioProvider);
      final res = await dio.post<dynamic>(
        '/app/user/login/phone',
        data: {
          'phone': phone,
          'smsCode': smsCode,
        },
        options: Options(
          headers: const <String, dynamic>{
            'Authorization': '',
          },
        ),
      );

      final json = res.data;
      final code = (json is Map) ? json['code'] : null;
      final message = (json is Map ? (json['message']?.toString()) : null) ?? '';

      if (code != 1000) {
        AppLogger.w(_tag, '手机号登录失败: $message');
        _showToast(message.isEmpty ? '登录失败，请稍后重试' : message);
        return;
      }

      final data = (json is Map) ? json['data'] : null;
      final token = (data is Map) ? data['token']?.toString() : null;
      final refreshToken =
          (data is Map) ? data['refreshToken']?.toString() : null;

      if (token == null || token.isEmpty) {
        AppLogger.w(_tag, '手机号登录成功但 token 为空');
        _showToast('登录失败，请稍后重试');
        return;
      }

      final auth = ref.read(authControllerProvider);
      await auth.saveTokens(accessToken: token, refreshToken: refreshToken);

      AppLogger.i(_tag, '手机号登录成功');
      if (mounted) {
        _showToast('登录成功');
        context.go('/');
      }
    } catch (e, st) {
      AppLogger.e(_tag, '手机号登录异常', error: e, stackTrace: st);
      _showToast('登录失败，请稍后重试');
    } finally {
      if (mounted) {
        setState(() => _loggingIn = false);
      }
    }
  }

  void _onSubmit() {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;
    if (_tabIndex == 0) {
      _loginByPassword();
      return;
    }

    _loginByPhone();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('用户登录'),
        actions: [
          TextButton(
            onPressed: () {
              context.go('/auth/register');
            },
            child: Text(
              '注册',
              style: TextStyle(
                color: color.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          children: [
            _LoginHeader(color: color),
            const SizedBox(height: 12),
            _AuthTabs(
              index: _tabIndex,
              onChanged: (i) => setState(() => _tabIndex = i),
            ),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: _tabIndex == 0
                  ? _PasswordLoginForm(
                      accountController: _accountController,
                      passwordController: _passwordController,
                    )
                  : _PhoneLoginForm(
                      phoneController: _phoneController,
                      smsCodeController: _smsCodeController,
                      smsLeftSeconds: _smsLeftSeconds,
                      imageCodeController: _imageCodeController,
                      captchaBytes: _captchaImageBytes(),
                      captchaLoading: _loadingCaptcha,
                      smsSending: _sendingSms,
                      onSendSms: _sendSmsCode,
                      onRefreshCaptcha: _loadCaptcha,
                    ),
            ),
            const SizedBox(height: 14),
            _PrimaryButton(
              text: _tabIndex == 0 ? '登录' : '登录/注册',
              onTap: _onSubmit,
              loading: _loggingIn,
            ),
            const SizedBox(height: 12),
            _AgreementHint(color: color),
            const SizedBox(height: 18),
            _ThirdPartyLogin(
              onWeChat: () {
                AppLogger.i(_tag, '点击微信授权登录（仅页面演示）');
                _showToast('微信授权登录（示例）');
              },
              onQQ: () {
                AppLogger.i(_tag, '点击QQ授权登录（仅页面演示）');
                _showToast('QQ授权登录（示例）');
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader({required this.color});

  final ColorScheme color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.lock_outline, color: color.primary),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '欢迎回来',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF111827),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '登录后可同步购物车、查看订单等',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthTabs extends StatelessWidget {
  const _AuthTabs({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _TabChip(
              selected: index == 0,
              text: '密码登录',
              onTap: () => onChanged(0),
              color: color,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _TabChip(
              selected: index == 1,
              text: '手机号登录',
              onTap: () => onChanged(1),
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.selected,
    required this.text,
    required this.onTap,
    required this.color,
  });

  final bool selected;
  final String text;
  final VoidCallback onTap;
  final ColorScheme color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF334155),
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PasswordLoginForm extends StatelessWidget {
  const _PasswordLoginForm({
    required this.accountController,
    required this.passwordController,
  });

  final TextEditingController accountController;
  final TextEditingController passwordController;

  @override
  Widget build(BuildContext context) {
    return _FormCard(
      children: [
        _LabeledField(
          label: '手机号',
          child: TextFormField(
            controller: accountController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              hintText: '请输入手机号',
              border: InputBorder.none,
            ),
            validator: (v) {
              final value = (v ?? '').trim();
              if (value.isEmpty) return '请输入手机号';
              if (value.length < 11) return '手机号格式不正确';
              return null;
            },
          ),
        ),
        const _DividerLine(),
        _LabeledField(
          label: '密码',
          child: TextFormField(
            controller: passwordController,
            obscureText: true,
            decoration: const InputDecoration(
              hintText: '请输入密码',
              border: InputBorder.none,
            ),
            validator: (v) {
              final value = (v ?? '').trim();
              if (value.isEmpty) return '请输入密码';
              if (value.length < 6) return '密码长度至少6位';
              return null;
            },
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          '提示：当前为 UI 演示版本，不会真正请求接口。',
          style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
        ),
      ],
    );
  }
}

class _PhoneLoginForm extends StatelessWidget {
  const _PhoneLoginForm({
    required this.phoneController,
    required this.smsCodeController,
    required this.smsLeftSeconds,
    required this.imageCodeController,
    required this.captchaBytes,
    required this.captchaLoading,
    required this.smsSending,
    required this.onSendSms,
    required this.onRefreshCaptcha,
  });

  final TextEditingController phoneController;
  final TextEditingController smsCodeController;
  final TextEditingController imageCodeController;
  final int smsLeftSeconds;
  final Uint8List? captchaBytes;
  final bool captchaLoading;
  final bool smsSending;
  final VoidCallback onSendSms;
  final VoidCallback onRefreshCaptcha;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    final canSend = smsLeftSeconds == 0 && !smsSending;
    return _FormCard(
      children: [
        _LabeledField(
          label: '手机号',
          child: TextFormField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              hintText: '请输入手机号',
              border: InputBorder.none,
            ),
            validator: (v) {
              final value = (v ?? '').trim();
              if (value.isEmpty) return '请输入手机号';
              if (value.length < 11) return '手机号格式不正确';
              return null;
            },
          ),
        ),
        const _DividerLine(),
        _CaptchaRow(
          controller: imageCodeController,
          captchaBytes: captchaBytes,
          loading: captchaLoading,
          onRefresh: onRefreshCaptcha,
        ),
        const _DividerLine(),
        _LabeledField(
          label: '验证码',
          child: Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: smsCodeController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: '请输入短信验证码',
                    border: InputBorder.none,
                  ),
                  validator: (v) {
                    final value = (v ?? '').trim();
                    if (value.isEmpty) return '请输入验证码';
                    if (value.length < 4) return '验证码格式不正确';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              TextButton(
                onPressed: canSend ? onSendSms : null,
                style: TextButton.styleFrom(
                  foregroundColor: color.primary,
                ),
                child: Text(
                  smsLeftSeconds > 0
                      ? '${smsLeftSeconds}s'
                      : (smsSending ? '发送中' : '获取验证码'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          '提示：手机号登录需先输入图形验证码获取短信验证码。',
          style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
        ),
      ],
    );
  }
}

class _CaptchaRow extends StatelessWidget {
  const _CaptchaRow({
    required this.controller,
    required this.captchaBytes,
    required this.loading,
    required this.onRefresh,
  });

  final TextEditingController controller;
  final Uint8List? captchaBytes;
  final bool loading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return _LabeledField(
      label: '图形码',
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: controller,
              keyboardType: TextInputType.text,
              decoration: const InputDecoration(
                hintText: '请输入图形验证码',
                border: InputBorder.none,
              ),
              validator: (v) {
                final value = (v ?? '').trim();
                if (value.isEmpty) return '请输入图形验证码';
                return null;
              },
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: onRefresh,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 110,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: color.primary.withValues(alpha: 0.10),
              ),
              alignment: Alignment.center,
              child: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : (captchaBytes == null
                      ? Text(
                          '点击刷新',
                          style: TextStyle(
                            color: color.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        )
                      : Image.memory(captchaBytes!, fit: BoxFit.cover)),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: Column(
        children: children,
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 56,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _DividerLine extends StatelessWidget {
  const _DividerLine();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 6),
      child: Divider(height: 1, color: Color(0xFFE5EAF3)),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.text,
    required this.onTap,
    required this.loading,
  });

  final String text;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: loading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                text,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
              ),
      ),
    );
  }
}

class _AgreementHint extends StatelessWidget {
  const _AgreementHint({required this.color});

  final ColorScheme color;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          const TextSpan(
            text: '登录即代表同意 ',
            style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          TextSpan(
            text: '《用户协议》',
            style: TextStyle(
              fontSize: 12,
              color: color.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const TextSpan(
            text: ' 与 ',
            style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          TextSpan(
            text: '《隐私政策》',
            style: TextStyle(
              fontSize: 12,
              color: color.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _ThirdPartyLogin extends StatelessWidget {
  const _ThirdPartyLogin({
    required this.onWeChat,
    required this.onQQ,
  });

  final VoidCallback onWeChat;
  final VoidCallback onQQ;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Column(
      children: [
        const Row(
          children: [
            Expanded(child: Divider(color: Color(0xFFE5EAF3))),
            SizedBox(width: 10),
            Text(
              '第三方登录',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF94A3B8),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 10),
            Expanded(child: Divider(color: Color(0xFFE5EAF3))),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _OutlineButton(
                icon: Icons.wechat,
                text: '微信登录',
                onTap: onWeChat,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _OutlineButton(
                icon: Icons.chat_bubble_outline,
                text: 'QQ登录',
                onTap: onQQ,
                color: color,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({
    required this.icon,
    required this.text,
    required this.onTap,
    required this.color,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;
  final ColorScheme color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18, color: color.primary),
        label: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: color.primary,
          side: const BorderSide(color: Color(0xFFE5EAF3)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          backgroundColor: Colors.white,
        ),
      ),
    );
  }
}
