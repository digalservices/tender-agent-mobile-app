import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../strings.dart';
import '../theme.dart';

/// The first page for a signed-out visitor: short intro, then one card with Email / Mobile sign-in.
/// "Create a company account" opens the sign-up wizard (page 2). English and Hindi.
class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    required this.auth,
    required this.onSignUp,
    this.api,
  });
  final AuthService auth;
  final VoidCallback onSignUp;
  final ApiClient? api;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  late final ApiClient _api = widget.api ?? ApiClient();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _company = TextEditingController();

  bool _mobile = false; // false = Email tab, true = Mobile tab
  bool _hide = true;
  String? _busyKey; // 'sending', 'checking' or 'login' while something runs
  String? _error;
  String? _sentTo;
  bool _returning = false;

  bool get _busy => _busyKey != null;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _otp.dispose();
    _company.dispose();
    super.dispose();
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
      _busyKey = null;
    });
  }

  // ---------- email ----------
  Future<void> _logIn() async {
    final email = _email.text.trim();
    if (!email.contains('@')) return _fail(t('errEmail'));
    if (_password.text.isEmpty) return _fail(t('errPassword'));
    setState(() {
      _busyKey = 'login';
      _error = null;
    });
    try {
      await widget.auth.signIn(email, _password.text);
    } on AuthException catch (e) {
      _fail(e.message);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (email.isEmpty) return _fail(t('errEmailFirst'));
    try {
      await widget.auth.sendPasswordReset(email);
      if (!mounted) return;
      setState(() => _error = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t('resetSent', {'e': email}))),
      );
    } on AuthException catch (e) {
      _fail(e.message);
    }
  }

  // ---------- mobile ----------
  Future<void> _sendOtp() async {
    setState(() {
      _busyKey = 'sending';
      _error = null;
    });
    try {
      final sent = await _api.requestOtp(_phone.text.trim());
      if (!mounted) return;
      setState(() {
        _sentTo = sent.phone;
        _returning = sent.returning;
        _busyKey = null;
      });
    } on ApiException catch (e) {
      _fail(e.message);
    }
  }

  Future<void> _continue() async {
    if (_sentTo == null) return _fail(t('errSendOtp'));
    if (!_returning && _company.text.trim().isEmpty) {
      return _fail(t('errCompany'));
    }
    if (!RegExp(r'^\d{6}$').hasMatch(_otp.text.trim())) {
      return _fail(t('errOtp'));
    }
    setState(() {
      _busyKey = 'checking';
      _error = null;
    });
    try {
      final token = await _api.verifyOtp(
        _phone.text.trim(),
        _otp.text.trim(),
        _company.text.trim(),
      );
      await widget.auth.signInWithToken(token);
    } on ApiException catch (e) {
      _fail(e.message);
    } on AuthException catch (e) {
      _fail(e.message);
    }
  }

  // ---------- pieces ----------
  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.ink,
      ),
    ),
  );

  InputDecoration _deco(String hint, {Widget? suffix}) => InputDecoration(
    hintText: hint,
    isDense: true,
    suffixIcon: suffix,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );

  Widget _primary(String label, VoidCallback onPressed) => FilledButton(
    onPressed: _busy ? null : onPressed,
    child: _busy
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              if (_busyKey != 'login') ...[
                const SizedBox(width: 10),
                Text(t(_busyKey!)),
              ],
            ],
          )
        : Text(label),
  );

  Widget _langToggle(String current) {
    Widget item(String code, String label) {
      final on = current == code;
      return InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() {
          AppLang.code.value = code;
          _error = null;
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: on ? AppColors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: on ? Colors.white : AppColors.muted,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [item('en', 'English'), item('hi', 'हिन्दी')],
      ),
    );
  }

  Widget _tabs() {
    Widget tab(String label, bool selected, VoidCallback onTap) => Expanded(
      child: GestureDetector(
        onTap: _busy ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected ? AppColors.line : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: selected ? AppColors.ink : AppColors.muted,
            ),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.soft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          tab(t('tabEmail'), !_mobile, () => setState(() {
            _mobile = false;
            _error = null;
          })),
          tab(t('tabMobile'), _mobile, () => setState(() {
            _mobile = true;
            _error = null;
          })),
        ],
      ),
    );
  }

  Widget _step(int n, String text) => Expanded(
    child: Column(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line),
          ),
          child: Text('$n', style: const TextStyle(fontSize: 12)),
        ),
        const SizedBox(height: 6),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    ),
  );

  List<Widget> _emailForm() => [
    _label(t('email')),
    TextField(
      controller: _email,
      enabled: !_busy,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      decoration: _deco('you@company.com'),
    ),
    _label(t('password')),
    TextField(
      controller: _password,
      enabled: !_busy,
      obscureText: _hide,
      autofillHints: const [AutofillHints.password],
      onSubmitted: (_) => _logIn(),
      decoration: _deco(
        '',
        suffix: IconButton(
          icon: Icon(
            _hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 20,
          ),
          onPressed: () => setState(() => _hide = !_hide),
        ),
      ),
    ),
    ..._errorLine(),
    const SizedBox(height: 16),
    _primary(t('login'), _logIn),
    Center(
      child: TextButton(
        onPressed: _busy ? null : _forgot,
        child: Text(
          t('forgot'),
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
      ),
    ),
  ];

  List<Widget> _mobileForm() => [
    _label(t('mobileNumber')),
    Row(
      children: [
        Expanded(
          child: TextField(
            controller: _phone,
            enabled: !_busy,
            keyboardType: TextInputType.phone,
            decoration: _deco('+91 98765 43210'),
          ),
        ),
        const SizedBox(width: 8),
        OutlinedButton(
          onPressed: _busy ? null : _sendOtp,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: Text(_sentTo == null ? t('sendOtp') : t('resendOtp')),
        ),
      ],
    ),
    if (_sentTo != null)
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          t('otpSentTo', {'p': _sentTo!}),
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ),
    _label(t('otp')),
    TextField(
      controller: _otp,
      enabled: !_busy,
      keyboardType: TextInputType.number,
      maxLength: 6,
      decoration: _deco(t('otpHint')).copyWith(counterText: ''),
    ),
    if (_sentTo != null && _returning)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(
          t('welcomeBack'),
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      )
    else ...[
      _label(t('company')),
      TextField(
        controller: _company,
        enabled: !_busy,
        textCapitalization: TextCapitalization.words,
        decoration: _deco(t('companyHint')),
      ),
    ],
    const SizedBox(height: 10),
    Text(
      t('freePlan'),
      style: const TextStyle(fontSize: 12, color: AppColors.muted),
    ),
    ..._errorLine(),
    const SizedBox(height: 14),
    _primary(t('continue'), _continue),
  ];

  List<Widget> _errorLine() => [
    if (_error != null)
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(
          _error!,
          style: const TextStyle(
            color: Color(0xFFB3261E),
            fontSize: 13,
          ),
        ),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppLang.code,
      builder: (context, lang, _) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.ink,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Text(
                            'T',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Tender Agent',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        _langToggle(lang),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Text(
                      t('badge'),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t('headline'),
                      style: const TextStyle(
                        fontSize: 28,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t('sub'),
                      style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _step(1, t('step1')),
                        _step(2, t('step2')),
                        _step(3, t('step3')),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _tabs(),
                          ...(_mobile ? _mobileForm() : _emailForm()),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          t('newHere'),
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.muted,
                          ),
                        ),
                        TextButton(
                          onPressed: _busy ? null : widget.onSignUp,
                          child: Text(
                            t('create'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Center(
                      child: Text(
                        t('privacy'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}