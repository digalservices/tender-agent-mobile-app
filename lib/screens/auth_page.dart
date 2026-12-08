import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../l10n/l10n.dart';
import '../services/auth_service.dart';
import '../services/phone_otp.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/language_picker.dart';

/// The first page for a signed-out visitor: short intro, then one card with Email / Mobile sign-in.
/// "Create a company account" opens the sign-up wizard (page 2). English and Hindi (the app's language, picked on the
/// language page the first time and saved; the EN | हिं switch at the top changes it).
// Colours of the bubble look (soft blue page, orange language switch).
const _orange = Color(0xFFF4A259);
const _fieldLine = Color(0xFFC9DDF3);
const _tabBg = Color(0xFFE6F0FC);

class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    required this.auth,
    required this.onSignUp,
    this.api,
    this.phoneOtp,
  });
  final AuthService auth;
  final VoidCallback onSignUp;
  final ApiClient? api;

  /// Sends and checks the OTP (Firebase Phone Authentication); tests pass their own.
  final PhoneOtp? phoneOtp;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  late final ApiClient _api = widget.api ?? ApiClient();
  late final PhoneOtp _sms = widget.phoneOtp ?? PhoneOtp();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _company = TextEditingController();

  bool _mobile = true; // true = Mobile OTP tab (first), false = Email tab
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
      // The server only says whether the number is new (no SMS); Firebase itself texts the OTP, as on the website.
      final info = await _api.checkPhone(_phone.text.trim());
      await _sms.send(info.phone.replaceAll(' ', ''));
      if (!mounted) return;
      setState(() {
        _sentTo = info.phone;
        _returning = info.returning;
        _busyKey = null;
      });
    } on ApiException catch (e) {
      _fail(e.message);
    } on PhoneOtpException catch (e) {
      _fail(t(e.key));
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
      final proof = await _sms.verify(_otp.text.trim()); // Firebase checks the code
      final token = await _api.verifyPhone(_sentTo!, proof, _company.text.trim());
      await widget.auth.signInWithToken(token);
    } on PhoneOtpException catch (e) {
      _fail(t(e.key));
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

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide(color: c, width: w),
  );

  InputDecoration _deco(String hint, {Widget? suffix}) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(fontSize: 15, color: Color(0xFF55627A)),
    isDense: true,
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    border: _border(_fieldLine),
    enabledBorder: _border(_fieldLine),
    focusedBorder: _border(AppColors.blue, 1.5),
  );

  Widget _primary(String label, VoidCallback onPressed) => FilledButton(
    onPressed: _busy ? null : onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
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

  Widget _tabs() {
    Widget tab(String label, bool selected, VoidCallback onTap) => Expanded(
      child: GestureDetector(
        onTap: _busy ? null : onTap,
        child: Container(
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.blue : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : const Color(0xFF3F5575),
            ),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _tabBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          tab(t('tabMobile'), _mobile, () => setState(() {
            _mobile = true;
            _error = null;
          })),
          tab(t('tabEmail'), !_mobile, () => setState(() {
            _mobile = false;
            _error = null;
          })),
        ],
      ),
    );
  }

  Widget _step(int n, String text, double k) => Expanded(
    child: Column(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFDCE9FB),
          ),
          child: Text(
            '$n',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.blue,
            ),
          ),
        ),
        SizedBox(height: 7 * k),
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5 * k,
            height: 1.31,
            color: AppColors.ink,
          ),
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
      style: const TextStyle(fontSize: 15),
            decoration: _deco('you@company.com'),
    ),
    _label(t('password')),
    TextField(
      controller: _password,
      enabled: !_busy,
      obscureText: _hide,
      autofillHints: const [AutofillHints.password],
      onSubmitted: (_) => _logIn(),
      style: const TextStyle(fontSize: 15),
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
    const SizedBox(height: 12),
    Row(
      children: [
        Expanded(
          child: TextField(
            controller: _phone,
            enabled: !_busy,
            keyboardType: TextInputType.phone,
            style: const TextStyle(fontSize: 15),
            decoration: _deco('+91 98765 43210'),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: _busy ? null : _sendOtp,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 46),
            padding: const EdgeInsets.symmetric(horizontal: 22),
            foregroundColor: AppColors.blue,
            backgroundColor: Colors.white,
            side: const BorderSide(color: AppColors.blue, width: 1.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: _busyKey == 'sending'
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    Text(t('sending')),
                  ],
                )
              : Text(_sentTo == null ? t('sendOtp') : t('resendOtp')),
        ),
      ],
    ),
    // The code box, company name and Continue come only after "Send OTP" (as on the website).
    // The company name is asked only for a new number; a returning user just enters the code.
    if (_sentTo != null) ...[
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          t('otpSentTo', {'p': _sentTo!}),
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _otp,
        enabled: !_busy,
        keyboardType: TextInputType.number,
        maxLength: 6,
        style: const TextStyle(fontSize: 15),
        decoration: _deco(t('otpHint')).copyWith(counterText: ''),
      ),
      if (_returning)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            t('welcomeBack'),
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        )
      else ...[
        const SizedBox(height: 10),
        TextField(
          controller: _company,
          enabled: !_busy,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(fontSize: 15),
          decoration: _deco(t('companyField')),
        ),
      ],
    ],
    ..._errorLine(),
    if (_sentTo != null) ...[
      const SizedBox(height: 12),
      _primary(t('continue'), _continue),
    ],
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
    final headline = t('headline');
    // The page is made for the whole screen, so the keyboard opening must not make it smaller: the height is the
    // screen's, and with the keyboard open the page can be moved up instead.
    final screen = MediaQuery.of(context);
    final fullHeight = screen.size.height - screen.padding.top - screen.padding.bottom;
    // Roughly how tall the page is (in logical pixels) before and after the OTP is sent; on a short screen the
    // texts and gaps are made a little smaller (k) so the page fits without being scaled down as a whole.
    final needed = _mobile
        ? (_sentTo == null ? 640.0 : (_returning ? 700.0 : 790.0))
        : 700.0;
    final k = (fullHeight / needed).clamp(0.8, 1.0).toDouble();
    return ValueListenableBuilder<AppLang?>(
      valueListenable: Lang.notifier,   // (the page is drawn again when the language is changed, here or anywhere)
      builder: (context, chosen, child) => Scaffold(
        backgroundColor: Colors.transparent,
        body: BubbleBackground(
          child: SafeArea(
            // One screen, no scrolling: the content is made smaller if the phone is small. (Only when the
            // keyboard is open the page can be moved up, so the field being typed in stays visible.)
            child: LayoutBuilder(
              builder: (context, box) {
                final pageHeight = screen.viewInsets.bottom > 0
                    ? fullHeight
                    : box.maxHeight;
                final contentWidth = (box.maxWidth - 48).clamp(0.0, 440.0);
                return SingleChildScrollView(
                  child: SizedBox(
                    width: box.maxWidth,
                    height: pageHeight,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          child: SizedBox(
                            width: contentWidth,
                            child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Tender Mitra',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 20.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const _LangSwitch(),
                        ],
                      ),
                      SizedBox(height: 15 * k),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 17,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Text(
                            t('badge').toUpperCase(),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5,
                              color: AppColors.blue,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 9 * k),
                      Text(
                        headline.endsWith('.') || headline.endsWith('।')
                            ? headline
                            : '$headline.',
                        style: TextStyle(
                          fontSize: 31.5 * k,
                          height: 1.11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      SizedBox(height: 8 * k),
                      Text(
                        t('sub'),
                        style: TextStyle(
                          fontSize: 14 * k,
                          height: 1.4,
                          color: AppColors.muted,
                        ),
                      ),
                      SizedBox(height: 13 * k),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _step(1, t('step1'), k),
                          _step(2, t('step2'), k),
                          _step(3, t('step3'), k),
                        ],
                      ),
                      SizedBox(height: 13 * k),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xF7FFFFFF),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: const Color(0xFFDCE9FB)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _tabs(),
                            ...(_mobile ? _mobileForm() : _emailForm()),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            t('newUser'),
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.muted,
                            ),
                          ),
                          TextButton(
                            onPressed: _busy ? null : widget.onSignUp,
                            child: Text(
                              t('registerCompany'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.blue,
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
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The "EN | हिं" switch of this page: orange for the chosen language, soft white for the other.
class _LangSwitch extends StatelessWidget {
  const _LangSwitch();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLang?>(
      valueListenable: Lang.notifier,
      builder: (context, chosen, child) {
        final current = chosen ?? AppLang.en;
        return Container(
          decoration: BoxDecoration(
            color: const Color(0x99FFFFFF),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xCCFFFFFF)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final l in AppLang.values)
                InkWell(
                  key: ValueKey('toggle-${l.code}'),
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => Lang.set(l),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: l == current ? _orange : null,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      l == AppLang.en ? 'EN' : 'हिं',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: l == current
                            ? Colors.white
                            : const Color(0xFF3F5575),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
