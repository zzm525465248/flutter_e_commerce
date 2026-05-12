import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../data/auth_providers.dart';

/// 注册页面，基于接口完成注册流程（图片验证码 -> 短信验证码 -> 注册）。
///
/// 接口：
/// - GET /app/user/login/captcha
/// - POST /app/user/login/smsCode
/// - POST /app/user/login/register
class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key});

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  static const _tag = 'RegisterPage';
  static const _baseUrl = 'https://mall.dusksnow.top';

  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _captchaController = TextEditingController();
  final _smsCodeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: <String, dynamic>{
        'Accept': 'application/json',
      },
    ),
  );

  String? _captchaId;
  String? _captchaDataUrl;
  bool _loadingCaptcha = false;
  bool _sendingSms = false;
  bool _registering = false;
  int _smsLeftSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadCaptcha();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    _nicknameController.dispose();
    _captchaController.dispose();
    _smsCodeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _dio.close(force: true);
    super.dispose();
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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

  Future<void> _loadCaptcha() async {
    if (_loadingCaptcha) return;
    setState(() => _loadingCaptcha = true);

    try {
      AppLogger.i(_tag, '开始获取图片验证码');
      final res = await _dio.get<dynamic>(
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
    final captchaCode = _captchaController.text.trim();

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
      final res = await _dio.post<dynamic>(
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

  Future<void> _onSubmit() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final phone = _phoneController.text.trim();
    final smsCode = _smsCodeController.text.trim();
    final password = _passwordController.text.trim();
    final confirm = _confirmController.text.trim();

    setState(() => _registering = true);
    try {
      AppLogger.i(_tag, '开始请求注册接口');
      final res = await _dio.post<dynamic>(
        '/app/user/login/register',
        data: {
          'phone': phone,
          'smsCode': smsCode,
          'password': password,
          'confirmPassword': confirm,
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
        AppLogger.w(_tag, '注册失败: $message');
        _showToast(message.isEmpty ? '注册失败，请稍后重试' : message);
        return;
      }

      final data = (json is Map) ? json['data'] : null;
      final token = (data is Map) ? data['token']?.toString() : null;
      final refreshToken = (data is Map) ? data['refreshToken']?.toString() : null;
      if (token != null && token.isNotEmpty) {
        try {
          final controller = ref.read(authControllerProvider);
          await controller.saveTokens(
            accessToken: token,
            refreshToken: refreshToken,
          );
          AppLogger.i(_tag, '注册成功，已保存 token');
        } catch (e, st) {
          AppLogger.e(_tag, '保存 token 失败', error: e, stackTrace: st);
        }
      } else {
        AppLogger.w(_tag, '注册成功但 token 为空');
      }

      _showToast('注册成功');
      if (mounted) {
        Navigator.of(context).maybePop();
      }
    } catch (e, st) {
      AppLogger.e(_tag, '注册接口异常', error: e, stackTrace: st);
      _showToast('注册失败，请稍后重试');
    } finally {
      if (mounted) {
        setState(() => _registering = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('用户注册'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          children: [
            Container(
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
                    child: Icon(Icons.person_add_alt_1, color: color.primary),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '创建新账号',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF111827),
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '注册后可领取新人券并享受专属权益',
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
            ),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE5EAF3)),
                ),
                child: Column(
                  children: [
                    _LabeledField(
                      label: '手机号',
                      child: TextFormField(
                        controller: _phoneController,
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
                      label: '图形码',
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _captchaController,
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
                            onTap: _loadingCaptcha ? null : _loadCaptcha,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: 110,
                              height: 36,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                color: color.primary.withValues(alpha: 0.08),
                              ),
                              alignment: Alignment.center,
                              child: _loadingCaptcha
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : Builder(
                                      builder: (context) {
                                        final bytes = _captchaImageBytes();
                                        if (bytes == null) {
                                          return Text(
                                            '点击刷新',
                                            style: TextStyle(
                                              color: color.primary,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          );
                                        }
                                        return Image.memory(bytes, fit: BoxFit.cover);
                                      },
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _DividerLine(),
                    _LabeledField(
                      label: '验证码',
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _smsCodeController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: '请输入短信验证码',
                                border: InputBorder.none,
                              ),
                              validator: (v) {
                                final value = (v ?? '').trim();
                                if (value.isEmpty) return '请输入短信验证码';
                                if (value.length < 4) return '验证码格式不正确';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          TextButton(
                            onPressed:
                                (_smsLeftSeconds == 0 && !_sendingSms) ? _sendSmsCode : null,
                            style: TextButton.styleFrom(
                              foregroundColor: color.primary,
                            ),
                            child: Text(
                              _smsLeftSeconds == 0
                                  ? (_sendingSms ? '发送中' : '获取验证码')
                                  : '${_smsLeftSeconds}s',
                              style: const TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _DividerLine(),
                    _LabeledField(
                      label: '昵称',
                      child: TextFormField(
                        controller: _nicknameController,
                        decoration: const InputDecoration(
                          hintText: '请输入昵称（可选）',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    const _DividerLine(),
                    _LabeledField(
                      label: '密码',
                      child: TextFormField(
                        controller: _passwordController,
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
                    const _DividerLine(),
                    _LabeledField(
                      label: '确认',
                      child: TextFormField(
                        controller: _confirmController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          hintText: '请再次输入密码',
                          border: InputBorder.none,
                        ),
                        validator: (v) {
                          final value = (v ?? '').trim();
                          if (value.isEmpty) return '请再次输入密码';
                          if (value != _passwordController.text.trim()) {
                            return '两次密码不一致';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '提示：页面已按接口补齐逻辑，但可能受后端策略/风控影响。',
                      style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _registering ? null : _onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: color.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  _registering ? '提交中...' : '注册',
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(
                  '已有账号？去登录',
                  style: TextStyle(
                    color: color.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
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
