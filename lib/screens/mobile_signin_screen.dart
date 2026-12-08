// import 'package:flutter/material.dart';

// import '../services/api_client.dart';
// import '../services/auth_service.dart';
// import 'landing_screen.dart';
// import '../l10n/l10n.dart';
// import '../widgets/language_picker.dart';

// /// Sign in with a mobile number and an OTP (the server sends and checks the code; the first time a number signs in its
// /// account is made with the company name typed here). "Sign up with company details" opens the email log-in.
// class MobileSignInScreen extends StatefulWidget {
//   const MobileSignInScreen({
//     super.key,
//     required this.signIn,
//     required this.onBack,
//     required this.onCompanyDetails,
//     this.api,
//   });

//   /// Signs in with the custom token the server returns after a correct OTP (AuthService.signInWithToken).
//   final Future<void> Function(String token) signIn;
//   final VoidCallback onBack, onCompanyDetails;

//   /// The server client; tests pass their own.
//   final ApiClient? api;

//   @override
//   State<MobileSignInScreen> createState() => _MobileSignInScreenState();
// }

// class _MobileSignInScreenState extends State<MobileSignInScreen> {
//   late final ApiClient _api = widget.api ?? ApiClient();
//   final _phone = TextEditingController();
//   final _otp = TextEditingController();
//   final _company = TextEditingController();
//   String? _sentTo; // the number an OTP was sent to, as the server shows it
//   bool _returning = false; // that number already has an account: no company name needed
//   String? _busy; // what is happening now ("Sending the OTP...")
//   String? _error;

//   /// The page is drawn this much smaller than its normal size on a short phone, so all of it fits the screen
//   /// without scrolling (see build). 1.0 on a tall phone.
//   double _k = 1.0;
//   static const _designHeight = 780.0; // the height the page needs at its normal size
//   double _s(double v) => v * _k;

//   @override
//   void dispose() {
//     _phone.dispose();
//     _otp.dispose();
//     _company.dispose();
//     super.dispose();
//   }

//   Future<void> _send() async {
//     setState(() {
//       _busy = 'Sending the OTP...';
//       _error = null;
//     });
//     try {
//       final sent = await _api.requestOtp(_phone.text.trim());
//       if (mounted) {
//         setState(() {
//           _sentTo = sent.phone;
//           _returning = sent.returning;
//         });
//       }
//     } on ApiException catch (e) {
//       if (mounted) setState(() => _error = e.message);
//     } finally {
//       if (mounted) setState(() => _busy = null);
//     }
//   }

//   Future<void> _continue() async {
//     if (_sentTo == null) {
//       setState(() => _error = 'Tap Send OTP first, then enter the code you get.');
//       return;
//     }
//     if (!_returning && _company.text.trim().isEmpty) {
//       setState(() => _error = 'Enter your company name.');
//       return;
//     }
//     if (!RegExp(r'^\d{6}$').hasMatch(_otp.text.trim())) {
//       setState(() => _error = 'Enter the 6-digit OTP.');
//       return;
//     }
//     setState(() {
//       _busy = 'Checking your OTP...';
//       _error = null;
//     });
//     try {
//       final token = await _api.verifyOtp(
//         _phone.text.trim(),
//         _otp.text.trim(),
//         _company.text.trim(),
//       );
//       if (mounted) setState(() => _busy = 'Signed in. Opening your bid check...');
//       await widget.signIn(token);
//     } on ApiException catch (e) {
//       if (mounted) setState(() => _error = e.message);
//       _busy = null;
//     } on AuthException catch (e) {
//       if (mounted) setState(() => _error = e.message);
//       _busy = null;
//     } finally {
//       if (mounted && _error != null) setState(() => _busy = null);
//     }
//   }

//   InputDecoration _decoration(String hint) => InputDecoration(
//     hintText: tr(hint),
//     filled: true,
//     fillColor: BidColors.field,
//     isDense: true,
//     contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: _s(14)),
//     border: OutlineInputBorder(
//       borderRadius: BorderRadius.circular(12),
//       borderSide: const BorderSide(color: BidColors.line),
//     ),
//     enabledBorder: OutlineInputBorder(
//       borderRadius: BorderRadius.circular(12),
//       borderSide: const BorderSide(color: BidColors.line),
//     ),
//   );

//   Widget _label(String text) => Padding(
//     padding: EdgeInsets.only(top: _s(14), bottom: _s(6)),
//     child: TrText(
//       text,
//       style: TextStyle(
//         color: BidColors.navy,
//         fontWeight: FontWeight.w600,
//         fontSize: _s(14),
//       ),
//     ),
//   );

//   TextStyle get _fieldStyle => TextStyle(fontSize: _s(16));

//   @override
//   Widget build(BuildContext context) {
//     final busy = _busy != null;
//     // The room the page has on this phone (the keyboard is not taken off, so the page does not jump when it opens).
//     final media = MediaQuery.of(context);
//     final room = media.size.height - media.padding.top - media.padding.bottom;
//     _k = (room / _designHeight).clamp(0.6, 1.0);
//     return Scaffold(
//       backgroundColor: BidColors.navy,
//       body: SafeArea(
//         child: SingleChildScrollView(
//           padding: EdgeInsets.fromLTRB(20, _s(8), 20, _s(24)),
//           child: ConstrainedBox(
//             constraints: const BoxConstraints(maxWidth: 520),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.stretch,
//               children: [
//                 Wrap(
//                   alignment: WrapAlignment.spaceBetween,
//                   crossAxisAlignment: WrapCrossAlignment.center,
//                   children: [
//                     TextButton.icon(
//                       key: const ValueKey('signin-back'),
//                       onPressed: busy ? null : widget.onBack,
//                       icon: Icon(Icons.arrow_back, color: BidColors.orange, size: _s(18)),
//                       label: TrText(
//                         'Back',
//                         style: TextStyle(color: BidColors.orange, fontSize: _s(16)),
//                       ),
//                     ),
//                     const LanguageToggle(),
//                     TextButton(
//                       key: const ValueKey('signin-company'),
//                       onPressed: busy ? null : widget.onCompanyDetails,
//                       child: TrText(
//                         'Sign up with company details',
//                         style: TextStyle(color: BidColors.orange, fontSize: _s(14)),
//                       ),
//                     ),
//                   ],
//                 ),
//                 SizedBox(height: _s(8)),
//                 Container(
//                   padding: EdgeInsets.fromLTRB(20, _s(22), 20, _s(22)),
//                   decoration: BoxDecoration(
//                     color: BidColors.cream,
//                     borderRadius: BorderRadius.circular(20),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.stretch,
//                     children: [
//                       TrText(
//                         'Sign in with your mobile',
//                         style: TextStyle(
//                           color: BidColors.navy,
//                           fontSize: _s(26),
//                           fontWeight: FontWeight.w800,
//                           height: 1.15,
//                         ),
//                       ),
//                       SizedBox(height: _s(8)),
//                       TrText(
//                         'No password, and no payment details needed for the free check.',
//                         style: TextStyle(color: BidColors.muted, fontSize: _s(15)),
//                       ),
//                       _label('Mobile number'),
//                       TextField(
//                         key: const ValueKey('mobile'),
//                         controller: _phone,
//                         enabled: !busy,
//                         keyboardType: TextInputType.phone,
//                         style: _fieldStyle,
//                         decoration: _decoration('+91 98765 43210'),
//                       ),
//                       SizedBox(height: _s(8)),
//                       Row(
//                         children: [
//                           Expanded(
//                             child: TrText(
//                               _sentTo == null ? '' : tr('OTP sent to {sentTo}', {'sentTo': _sentTo}),
//                               style: TextStyle(
//                                 color: BidColors.muted,
//                                 fontSize: _s(13),
//                               ),
//                             ),
//                           ),
//                           OutlinedButton(
//                             key: const ValueKey('send-otp'),
//                             onPressed: busy ? null : _send,
//                             style: OutlinedButton.styleFrom(
//                               visualDensity: _k < 0.85 ? VisualDensity.compact : null,
//                               foregroundColor: BidColors.navy,
//                               side: const BorderSide(color: BidColors.navy, width: 1.5),
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(10),
//                               ),
//                             ),
//                             child: TrText(
//                               _sentTo == null ? 'Send OTP' : 'Resend OTP',
//                               style: TextStyle(fontWeight: FontWeight.w600, fontSize: _s(14)),
//                             ),
//                           ),
//                         ],
//                       ),
//                       _label('OTP'),
//                       TextField(
//                         key: const ValueKey('otp'),
//                         controller: _otp,
//                         enabled: !busy,
//                         keyboardType: TextInputType.number,
//                         maxLength: 6,
//                         style: _fieldStyle,
//                         decoration: _decoration('6-digit code').copyWith(counterText: ''),
//                       ),
//                       if (_sentTo != null && _returning)
//                         Padding(
//                           padding: EdgeInsets.only(top: _s(14)),
//                           child: TrText(
//                             'Welcome back. This number already has an account - just enter the OTP.',
//                             key: const ValueKey('welcome-back'),
//                             style: TextStyle(color: BidColors.muted, fontSize: _s(14)),
//                           ),
//                         )
//                       else ...[
//                         _label('Company name'),
//                         TextField(
//                           key: const ValueKey('company'),
//                           controller: _company,
//                           enabled: !busy,
//                           textCapitalization: TextCapitalization.words,
//                           style: _fieldStyle,
//                           decoration: _decoration('As on your GST certificate'),
//                         ),
//                       ],
//                       SizedBox(height: _s(14)),
//                       Container(
//                         padding: EdgeInsets.all(_s(12)),
//                         decoration: BoxDecoration(
//                           color: const Color(0xFFECE8DE),
//                           borderRadius: BorderRadius.circular(10),
//                         ),
//                         child: Text.rich(
//                           TextSpan(
//                             children: [
//                               TextSpan(
//                                 text: tr('Free plan: '),
//                                 style: const TextStyle(fontWeight: FontWeight.w700),
//                               ),
//                               TextSpan(
//                                 text: tr('3 bid checks every month. Upgrade any time for your team.'),
//                               ),
//                             ],
//                           ),
//                           style: TextStyle(color: const Color(0xFF3D4560), fontSize: _s(14)),
//                         ),
//                       ),
//                       if (_error != null) ...[
//                         SizedBox(height: _s(12)),
//                         TrText(
//                           _error!,
//                           key: const ValueKey('signin-error'),
//                           style: const TextStyle(
//                             color: Color(0xFFB3261E),
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ],
//                       SizedBox(height: _s(16)),
//                       FilledButton(
//                         key: const ValueKey('signin-continue'),
//                         style: FilledButton.styleFrom(
//                           backgroundColor: BidColors.navy,
//                           foregroundColor: Colors.white,
//                           minimumSize: Size.fromHeight(_s(52)),
//                         ),
//                         onPressed: busy ? null : _continue,
//                         child: busy
//                             ? Row(
//                                 mainAxisAlignment: MainAxisAlignment.center,
//                                 children: [
//                                   const SizedBox(
//                                     width: 18,
//                                     height: 18,
//                                     child: CircularProgressIndicator(
//                                       strokeWidth: 2,
//                                       color: Colors.white,
//                                     ),
//                                   ),
//                                   const SizedBox(width: 12),
//                                   Flexible(child: TrText(_busy!)),
//                                 ],
//                               )
//                             : TrText(
//                                 'Continue',
//                                 style: TextStyle(
//                                   fontSize: _s(17),
//                                   fontWeight: FontWeight.w700,
//                                 ),
//                               ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../widgets/language_picker.dart';
import 'landing_screen.dart' show BidColors;

/// The whole sign-in, in 2 pages:
///  page 1 - "Your number": mobile OTP or email log-in (toggle)
///  page 2 - "Verify": enter the OTP (and the company name for a new number)
class MobileSignInScreen extends StatefulWidget {
  const MobileSignInScreen({
    super.key,
    required this.signIn,
    required this.auth,
    required this.onBack,
    this.onSignUp,
    this.api,
  });

  /// Signs in with the custom token the server returns after a correct OTP (AuthService.signInWithToken).
  final Future<void> Function(String token) signIn;
  final AuthService auth;
  final VoidCallback onBack;

  /// "Sign up" in the email log-in opens the sign-up wizard.
  final VoidCallback? onSignUp;

  /// The server client; tests pass their own.
  final ApiClient? api;

  @override
  State<MobileSignInScreen> createState() => _MobileSignInScreenState();
}

class _MobileSignInScreenState extends State<MobileSignInScreen> {
  late final ApiClient _api = widget.api ?? ApiClient();
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _company = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  int _page = 0; // 0 = your number, 1 = verify
  bool _emailMode = false;
  bool _hide = true;
  String? _sentTo; // the number an OTP was sent to, as the server shows it
  bool _returning = false; // that number already has an account: no company name needed
  String? _busy; // what is happening now ("Sending the OTP...")
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _otp.dispose();
    _company.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- actions

  Future<void> _send({required bool goToVerify}) async {
    if (_phone.text.trim().isEmpty) {
      setState(() => _error = 'Enter your mobile number.');
      return;
    }
    setState(() {
      _busy = 'Sending the OTP...';
      _error = null;
    });
    try {
      final sent = await _api.requestOtp(_phone.text.trim());
      if (mounted) {
        setState(() {
          _sentTo = sent.phone;
          _returning = sent.returning;
          if (goToVerify) _page = 1;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _verify() async {
    if (!_returning && _company.text.trim().isEmpty) {
      setState(() => _error = 'Enter your company name.');
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(_otp.text.trim())) {
      setState(() => _error = 'Enter the 6-digit OTP.');
      return;
    }
    setState(() {
      _busy = 'Checking your OTP...';
      _error = null;
    });
    try {
      final token = await _api.verifyOtp(
        _phone.text.trim(),
        _otp.text.trim(),
        _company.text.trim(),
      );
      if (mounted) setState(() => _busy = 'Signed in. Opening your bid check...');
      await widget.signIn(token);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted && _error != null) setState(() => _busy = null);
    }
  }

  Future<void> _emailLogin() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = 'Logging you in...';
      _error = null;
    });
    try {
      await widget.auth.signIn(_email.text, _password.text);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(
        () => _error = 'Enter your email first, then tap "Forgot password".',
      );
      return;
    }
    try {
      await widget.auth.sendPasswordReset(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TrText(
            'Password reset email sent to {email}.',
            args: {'email': email},
          ),
        ),
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _setMode(bool email) => setState(() {
    _emailMode = email;
    _error = null;
  });

  void _back() {
    if (_page == 1) {
      setState(() {
        _page = 0;
        _otp.clear();
        _error = null;
      });
    } else {
      widget.onBack();
    }
  }

  // ----------------------------------------------------------------- pieces

  InputDecoration _decoration(String hint, {Widget? suffix}) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );
    return InputDecoration(
      hintText: tr(hint),
      suffixIcon: suffix,
      filled: true,
      fillColor: BidColors.field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(BidColors.line),
      enabledBorder: border(BidColors.line),
      disabledBorder: border(BidColors.line),
      focusedBorder: border(BidColors.orange, 2),
      errorBorder: border(BidColors.orange),
      focusedErrorBorder: border(BidColors.orange, 2),
      errorStyle: const TextStyle(color: BidColors.orange, fontSize: 13),
    );
  }

  static const _fieldStyle = TextStyle(fontSize: 16, color: BidColors.navy);

  Widget _label(String text, double k) => Padding(
    padding: EdgeInsets.only(top: 14 * k, bottom: 6 * k),
    child: TrText(
      text,
      style: const TextStyle(
        color: BidColors.soft,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    ),
  );

  /// The two numbered bubbles (same look as the steps on the first page).
  Widget _stepper() {
    Widget bubble(int n, String label) {
      final on = _page >= n - 1;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: on ? BidColors.orange : BidColors.card,
            child: Text(
              '$n',
              style: TextStyle(
                color: on ? BidColors.navy : BidColors.soft,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TrText(
            label,
            style: TextStyle(
              color: on ? Colors.white : BidColors.soft,
              fontSize: 14,
              fontWeight: on ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        bubble(1, 'Your number'),
        Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            color: _page >= 1 ? BidColors.orange : BidColors.card,
          ),
        ),
        bubble(2, 'Verify'),
      ],
    );
  }

  Widget _modeToggle() {
    Widget tab(String text, bool email) {
      final on = _emailMode == email;
      return Expanded(
        child: GestureDetector(
          onTap: _busy != null ? null : () => _setMode(email),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: on ? BidColors.orange : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: TrText(
              text,
              style: TextStyle(
                color: on ? BidColors.navy : BidColors.soft,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: BidColors.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [tab('Mobile OTP', false), tab('Email', true)]),
    );
  }

  Widget _errorText() => _error == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TrText(
            _error!,
            key: const ValueKey('signin-error'),
            style: const TextStyle(
              color: BidColors.orange,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        );

  Widget _cta(String text, VoidCallback onTap, double k, Key key) {
    final busy = _busy != null;
    return SizedBox(
      width: double.infinity,
      height: 54 * k,
      child: FilledButton(
        key: key,
        style: FilledButton.styleFrom(
          backgroundColor: BidColors.orange,
          foregroundColor: BidColors.navy,
          disabledBackgroundColor: BidColors.orange,
          disabledForegroundColor: BidColors.navy,
        ),
        onPressed: busy ? null : onTap,
        child: busy
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: BidColors.navy,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(child: TrText(_busy!)),
                ],
              )
            : TrText(
                text,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }

  Widget _lockFooter() => const Center(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.lock_outline, size: 15, color: BidColors.soft),
        SizedBox(width: 6),
        TrText(
          'Private. Files auto-delete after the check.',
          style: TextStyle(color: BidColors.soft, fontSize: 13),
        ),
      ],
    ),
  );

  Widget _headline(String label, String title, String body, double k) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrText(
            label,
            style: const TextStyle(
              color: BidColors.orange,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
              fontSize: 13,
            ),
          ),
          SizedBox(height: 14 * k),
          TrText(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 38,
              height: 1.1,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 16 * k),
          TrText(
            body,
            style: const TextStyle(
              color: BidColors.soft,
              fontSize: 17,
              height: 1.5,
            ),
          ),
        ],
      );

  // ------------------------------------------------------------ page 1 body

  List<Widget> _pageNumber(double k) {
    final busy = _busy != null;
    if (!_emailMode) {
      return [
        _headline(
          'SIGN IN',
          'Enter your mobile number.',
          'No password, and no payment details needed for the free check.',
          k,
        ),
        SizedBox(height: 22 * k),
        _modeToggle(),
        _label('Mobile number', k),
        TextField(
          key: const ValueKey('mobile'),
          controller: _phone,
          enabled: !busy,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => busy ? null : _send(goToVerify: true),
          style: _fieldStyle,
          decoration: _decoration('+91 98765 43210'),
        ),
        _errorText(),
        const Spacer(),
        SizedBox(height: 20 * k),
        _cta(
          'Send OTP',
          () => _send(goToVerify: true),
          k,
          const ValueKey('send-otp'),
        ),
      ];
    }
    return [
      _headline(
        'LOG IN',
        'Welcome back.',
        'Log in with your company email and password.',
        k,
      ),
      SizedBox(height: 22 * k),
      _modeToggle(),
      SizedBox(height: 14 * k),
      Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const ValueKey('login-email'),
              controller: _email,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              style: _fieldStyle,
              decoration: _decoration('Email'),
              validator: (v) => (v == null || !v.contains('@'))
                  ? tr('Enter a valid email')
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('login-password'),
              controller: _password,
              enabled: !busy,
              obscureText: _hide,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              style: _fieldStyle,
              decoration: _decoration(
                'Password',
                suffix: IconButton(
                  icon: Icon(
                    _hide
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: BidColors.muted,
                  ),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              validator: (v) => (v == null || v.isEmpty)
                  ? tr('Enter your password')
                  : null,
              onFieldSubmitted: (_) => busy ? null : _emailLogin(),
            ),
          ],
        ),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          key: const ValueKey('login-forgot'),
          onPressed: busy ? null : _forgot,
          child: const TrText(
            'Forgot password?',
            style: TextStyle(color: BidColors.soft, fontSize: 15),
          ),
        ),
      ),
      _errorText(),
      const Spacer(),
      SizedBox(height: 20 * k),
      _cta('Log in', _emailLogin, k, const ValueKey('login-cta')),
      SizedBox(height: 8 * k),
      Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TrText(
              'New here?',
              style: TextStyle(color: BidColors.soft, fontSize: 15),
            ),
            TextButton(
              key: const ValueKey('login-signup'),
              onPressed: busy ? null : widget.onSignUp,
              child: const TrText(
                'Sign up',
                style: TextStyle(
                  color: BidColors.orange,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  // ------------------------------------------------------------ page 2 body

  List<Widget> _pageVerify(double k) {
    final busy = _busy != null;
    return [
      _headline(
        'VERIFY',
        'Enter the code.',
        tr('OTP sent to {sentTo}', {'sentTo': _sentTo ?? _phone.text.trim()}),
        k,
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          key: const ValueKey('change-number'),
          onPressed: busy ? null : _back,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: const TrText(
            'Change number',
            style: TextStyle(color: BidColors.orange, fontSize: 15),
          ),
        ),
      ),
      _label('OTP', k),
      TextField(
        key: const ValueKey('otp'),
        controller: _otp,
        enabled: !busy,
        keyboardType: TextInputType.number,
        maxLength: 6,
        style: _fieldStyle,
        decoration: _decoration('6-digit code').copyWith(counterText: ''),
      ),
      if (_returning)
        Padding(
          padding: EdgeInsets.only(top: 14 * k),
          child: const TrText(
            'Welcome back. This number already has an account - just enter the OTP.',
            key: ValueKey('welcome-back'),
            style: TextStyle(color: BidColors.soft, fontSize: 14),
          ),
        )
      else ...[
        _label('Company name', k),
        TextField(
          key: const ValueKey('company'),
          controller: _company,
          enabled: !busy,
          textCapitalization: TextCapitalization.words,
          style: _fieldStyle,
          decoration: _decoration('As on your GST certificate'),
        ),
      ],
      SizedBox(height: 16 * k),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: BidColors.card,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: tr('Free plan: '),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: BidColors.orange,
                ),
              ),
              TextSpan(
                text: tr(
                  '3 bid checks every month. Upgrade any time for your team.',
                ),
              ),
            ],
          ),
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
      ),
      _errorText(),
      const Spacer(),
      SizedBox(height: 20 * k),
      _cta('Verify and continue', _verify, k, const ValueKey('signin-continue')),
      SizedBox(height: 8 * k),
      Center(
        child: TextButton(
          key: const ValueKey('resend-otp'),
          onPressed: busy ? null : () => _send(goToVerify: false),
          child: const TrText(
            'Resend OTP',
            style: TextStyle(color: BidColors.soft, fontSize: 15),
          ),
        ),
      ),
    ];
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final busy = _busy != null;
    // On a short phone the whole page is drawn smaller, so it fits without scrolling.
    final media = MediaQuery.of(context);
    final room = media.size.height - media.padding.top - media.padding.bottom;
    final k = (room / 780.0).clamp(0.6, 1.0);
    return MediaQuery(
      data: media.copyWith(
        textScaler: TextScaler.linear(media.textScaler.scale(1) * k),
      ),
      child: Scaffold(
        backgroundColor: BidColors.navy,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TextButton.icon(
                            key: const ValueKey('signin-back'),
                            onPressed: busy ? null : _back,
                            icon: const Icon(
                              Icons.arrow_back,
                              size: 18,
                              color: BidColors.soft,
                            ),
                            label: const TrText(
                              'Back',
                              style: TextStyle(
                                color: BidColors.soft,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          const Spacer(),
                          const LanguageToggle(),
                        ],
                      ),
                      SizedBox(height: 12 * k),
                      _stepper(),
                      SizedBox(height: 24 * k),
                      ..._page == 0 ? _pageNumber(k) : _pageVerify(k),
                      SizedBox(height: 12 * k),
                      _lockFooter(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}