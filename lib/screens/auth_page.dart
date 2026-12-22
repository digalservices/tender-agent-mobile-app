import 'dart:async';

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
    this.now,
  });
  final AuthService auth;
  final VoidCallback onSignUp;
  final ApiClient? api;

  /// Sends and checks the OTP (Firebase Phone Authentication); tests pass their own.
  final PhoneOtp? phoneOtp;

  /// The clock for the resend wait; tests pass their own.
  final DateTime Function()? now;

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

  // How often an OTP may be asked for (the same rules as the website): 30 seconds between two, and 4 in all (the
  // first one and 3 resends) to one number in 10 minutes; then the visitor waits, or logs in with email.
  static const _resendAfter = 30;
  static const _maxSends = 4;
  static const _sendWindow = 600;
  final _sends = <String, int>{}; // number -> OTPs sent to it lately
  final _lastSent = <String, DateTime>{}; // number -> when the last one was sent
  Timer? _ticker; // draws the page once a second while a wait is on

  bool get _busy => _busyKey != null;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void dispose() {
    _ticker?.cancel();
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
  /// The number was edited: the code sent before belongs to the old number, so the page goes back to the start
  /// (button "Send OTP", no "OTP sent to ..." line, no code box) and the old resend ticket is forgotten.
  void _numberEdited(String _) {
    _sms.forget();
    setState(() {
      _sentTo = null;
      _returning = false;
      _error = null;
      _otp.clear();
    });
    _syncTicker();
  }

  /// The number typed, as its last 10 digits (so "+91 93480 27883" and "9348027883" are the same number).
  String _numberKey() {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
  }

  /// Seconds before an OTP may be asked for again: the 30 seconds after one was sent to this number, or, once it has
  /// had [_maxSends] of them, 10 minutes after the last one. 0 when there is nothing to wait for.
  int _waitFor(String key, {required bool sent}) {
    final last = _lastSent[key];
    if (last == null) return 0;
    final since = _now().difference(last).inSeconds;
    final limited = (_sends[key] ?? 0) >= _maxSends;
    final gap = limited ? _sendWindow : (sent ? _resendAfter : 0);
    final left = gap - since;
    return left > 0 ? left : 0;
  }

  int _waitLeft() => _waitFor(_numberKey(), sent: _sentTo != null);

  bool _limited() => (_sends[_numberKey()] ?? 0) >= _maxSends && _waitLeft() > 0;

  String _clockText(int seconds) => seconds >= 60
      ? '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}'
      : '${seconds}s';

  void _registerSend(String key) {
    final now = _now();
    final last = _lastSent[key];
    if (last == null || now.difference(last).inSeconds >= _sendWindow) _sends[key] = 0;
    _sends[key] = (_sends[key] ?? 0) + 1;
    _lastSent[key] = now;
  }

  /// Draws the page again once a second while there is a wait (so the button counts down), and stops when it is over.
  void _syncTicker() {
    _ticker?.cancel();
    _ticker = null;
    if (_waitLeft() <= 0) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {});
      if (_waitLeft() <= 0) timer.cancel();
    });
  }

  Future<void> _sendOtp() async {
    if (_waitLeft() > 0) return; // (the button is off during the wait; this is only for safety)
    final key = _numberKey();
    final typed = _phone.text.trim();
    setState(() {
      _busyKey = 'sending';
      _error = null;
    });
    try {
      // The server only says whether the number is new (no SMS); Firebase itself texts the OTP, as on the website.
      final info = await _api.checkPhone(typed);
      await _sms.send(
        info.phone.replaceAll(' ', ''),
        onAutoCode: (code) {
          // The phone read the SMS by itself: fill the code box (unless the number was changed meanwhile).
          if (!mounted || _phone.text.trim() != typed) return;
          setState(() => _otp.text = code);
        },
      );
      if (!mounted) return;
      _registerSend(key);
      setState(() {
        _sentTo = info.phone;
        _returning = info.returning;
        _busyKey = null;
      });
      _syncTicker();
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
            onChanged: _numberEdited,
            keyboardType: TextInputType.phone,
            style: const TextStyle(fontSize: 15),
            decoration: _deco('+91 98765 43210'),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton(
          onPressed: (_busy || _waitLeft() > 0) ? null : _sendOtp,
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
              : Text(
                  _sentTo == null
                      ? t('sendOtp')
                      : (_waitLeft() > 0
                            ? t('resendIn', {'s': _clockText(_waitLeft())})
                            : t('resendOtp')),
                ),
        ),
      ],
    ),
    if (_limited())
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          t('errOtpLimit'),
          style: const TextStyle(fontSize: 12, color: Color(0xFFB45309)),
        ),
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
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          t('otpNoCode'),
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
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
        ? (_sentTo == null ? 640.0 : (_returning ? 726.0 : 816.0))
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
