// import 'package:flutter/material.dart';

// import '../services/api_client.dart';
// import '../services/auth_service.dart';

// /// Colours of this page (the same blue look as the website's first page).
// class _C {
//   static const blue = Color(0xFF2563EB);
//   static const ink = Color(0xFF111A2E);
//   static const muted = Color(0xFF5B6478);
//   static const field = Color(0xFFF6F8FD);
//   static const line = Color(0xFFD9E1F2);
//   static const tabBg = Color(0xFFEEF3FF);
//   static const yellow = Color(0xFFFFE08A);
//   static const error = Color(0xFFB3261E);
// }

// /// PAGE 1 of 2 - the first page, as on the website but for a phone:
// /// blue gradient, "Free bid check" text and steps, then ONE card with two tabs:
// /// "Log in with email" and "Sign in with mobile" (OTP).
// /// PAGE 2 is the company sign-up wizard (SignupScreen), opened with "Sign up" / "Create a company account".
// class AuthHomeScreen extends StatefulWidget {
//   const AuthHomeScreen({
//     super.key,
//     required this.signInWithEmail,
//     required this.sendPasswordReset,
//     required this.signIn,
//     required this.onSignUp,
//     this.api,
//   });

//   /// Email + password log-in (AuthService.signIn). Throws AuthException with a readable message.
//   final Future<void> Function(String email, String password) signInWithEmail;

//   /// "Forgot password?" (AuthService.sendPasswordReset).
//   final Future<void> Function(String email) sendPasswordReset;

//   /// Signs in with the custom token the server returns after a correct OTP (AuthService.signInWithToken).
//   final Future<void> Function(String token) signIn;

//   /// Opens page 2, the company sign-up wizard.
//   final VoidCallback onSignUp;

//   /// The server client; tests pass their own.
//   final ApiClient? api;

//   @override
//   State<AuthHomeScreen> createState() => _AuthHomeScreenState();
// }

// class _AuthHomeScreenState extends State<AuthHomeScreen> {
//   late final ApiClient _api = widget.api ?? ApiClient();
//   final _cardKey = GlobalKey();

//   bool _mobileTab = false; // false = "Log in with email", true = "Sign in with mobile"

//   // email tab
//   final _email = TextEditingController();
//   final _password = TextEditingController();
//   bool _hide = true;
//   bool _emailBusy = false;
//   String? _emailError;

//   // mobile tab
//   final _phone = TextEditingController();
//   final _otp = TextEditingController();
//   final _company = TextEditingController();
//   String? _sentTo; // the number an OTP was sent to, as the server shows it
//   bool _returning = false; // that number already has an account: no company name needed
//   String? _busy; // what is happening now ("Sending the OTP...")
//   String? _mobileError;

//   static const _steps = [
//     'Upload the tender paper',
//     'Upload your technical bid',
//     'Get your score and fixes',
//   ];

//   bool get _anyBusy => _busy != null || _emailBusy;

//   @override
//   void dispose() {
//     _email.dispose();
//     _password.dispose();
//     _phone.dispose();
//     _otp.dispose();
//     _company.dispose();
//     super.dispose();
//   }

//   /// Switch the card's tab and bring the card into view.
//   void _pick(bool mobile) {
//     if (_anyBusy) return;
//     setState(() {
//       _mobileTab = mobile;
//       _emailError = null;
//       _mobileError = null;
//     });
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       final c = _cardKey.currentContext;
//       if (c != null && c.mounted) {
//         Scrollable.ensureVisible(
//           c,
//           duration: const Duration(milliseconds: 300),
//           curve: Curves.easeOut,
//           alignment: 0.04,
//         );
//       }
//     });
//   }

//   // ---------------------------------------------------------------- email log-in

//   Future<void> _loginEmail() async {
//     final email = _email.text.trim();
//     if (!email.contains('@')) {
//       setState(() => _emailError = 'Enter a valid email');
//       return;
//     }
//     if (_password.text.isEmpty) {
//       setState(() => _emailError = 'Enter your password');
//       return;
//     }
//     setState(() {
//       _emailBusy = true;
//       _emailError = null;
//     });
//     try {
//       await widget.signInWithEmail(email, _password.text);
//     } on AuthException catch (e) {
//       if (mounted) setState(() => _emailError = e.message);
//     } finally {
//       if (mounted) setState(() => _emailBusy = false);
//     }
//   }

//   Future<void> _forgot() async {
//     final email = _email.text.trim();
//     if (email.isEmpty) {
//       setState(
//         () => _emailError = 'Enter your email first, then tap "Forgot password".',
//       );
//       return;
//     }
//     try {
//       await widget.sendPasswordReset(email);
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Password reset email sent to $email.')),
//       );
//     } on AuthException catch (e) {
//       if (mounted) setState(() => _emailError = e.message);
//     }
//   }

//   // ---------------------------------------------------------------- mobile OTP sign-in

//   Future<void> _send() async {
//     setState(() {
//       _busy = 'Sending the OTP...';
//       _mobileError = null;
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
//       if (mounted) setState(() => _mobileError = e.message);
//     } finally {
//       if (mounted) setState(() => _busy = null);
//     }
//   }

//   Future<void> _continue() async {
//     if (_sentTo == null) {
//       setState(() => _mobileError = 'Tap Send OTP first, then enter the code you get.');
//       return;
//     }
//     if (!_returning && _company.text.trim().isEmpty) {
//       setState(() => _mobileError = 'Enter your company name.');
//       return;
//     }
//     if (!RegExp(r'^\d{6}$').hasMatch(_otp.text.trim())) {
//       setState(() => _mobileError = 'Enter the 6-digit OTP.');
//       return;
//     }
//     setState(() {
//       _busy = 'Checking your OTP...';
//       _mobileError = null;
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
//       if (mounted) setState(() { _mobileError = e.message; _busy = null; });
//     } on AuthException catch (e) {
//       if (mounted) setState(() { _mobileError = e.message; _busy = null; });
//     }
//   }

//   // ---------------------------------------------------------------- small pieces

//   InputDecoration _decoration(String hint) => InputDecoration(
//         hintText: hint,
//         hintStyle: const TextStyle(color: Color(0xFF8A93A8)),
//         filled: true,
//         fillColor: _C.field,
//         isDense: true,
//         contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
//         border: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: _C.line),
//         ),
//         enabledBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: _C.line),
//         ),
//         focusedBorder: OutlineInputBorder(
//           borderRadius: BorderRadius.circular(12),
//           borderSide: const BorderSide(color: _C.blue, width: 1.5),
//         ),
//       );

//   Widget _label(String text) => Padding(
//         padding: const EdgeInsets.only(top: 14, bottom: 6),
//         child: Text(
//           text,
//           style: const TextStyle(
//             color: _C.ink,
//             fontWeight: FontWeight.w600,
//             fontSize: 14,
//           ),
//         ),
//       );

//   Widget _title(String title, String subtitle) => Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const SizedBox(height: 18),
//           Text(
//             title,
//             style: const TextStyle(
//               color: _C.ink,
//               fontSize: 24,
//               fontWeight: FontWeight.w800,
//               height: 1.15,
//             ),
//           ),
//           const SizedBox(height: 6),
//           Text(subtitle, style: const TextStyle(color: _C.muted, fontSize: 15)),
//         ],
//       );

//   Widget _errorLine(String? message, Key key) => message == null
//       ? const SizedBox.shrink()
//       : Padding(
//           padding: const EdgeInsets.only(top: 12),
//           child: Text(
//             message,
//             key: key,
//             style: const TextStyle(color: _C.error, fontWeight: FontWeight.w600),
//           ),
//         );

//   Widget _primary({
//     required Key key,
//     required VoidCallback? onPressed,
//     required Widget child,
//   }) =>
//       FilledButton(
//         key: key,
//         style: FilledButton.styleFrom(
//           backgroundColor: _C.blue,
//           foregroundColor: Colors.white,
//           minimumSize: const Size.fromHeight(52),
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
//         ),
//         onPressed: onPressed,
//         child: child,
//       );

//   Widget _spinnerRow(String text) => Row(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           const SizedBox(
//             width: 18,
//             height: 18,
//             child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
//           ),
//           const SizedBox(width: 12),
//           Flexible(child: Text(text)),
//         ],
//       );

//   Widget _tab(String label, bool selected, Key key, VoidCallback onTap) => Expanded(
//         child: GestureDetector(
//           key: key,
//           behavior: HitTestBehavior.opaque,
//           onTap: onTap,
//           child: AnimatedContainer(
//             duration: const Duration(milliseconds: 180),
//             padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
//             decoration: BoxDecoration(
//               color: selected ? Colors.white : Colors.transparent,
//               borderRadius: BorderRadius.circular(12),
//               boxShadow: selected
//                   ? const [
//                       BoxShadow(
//                         color: Color(0x1F2563EB),
//                         blurRadius: 8,
//                         offset: Offset(0, 2),
//                       ),
//                     ]
//                   : null,
//             ),
//             child: Center(
//               child: FittedBox(
//                 fit: BoxFit.scaleDown,
//                 child: Text(
//                   label,
//                   maxLines: 1,
//                   style: TextStyle(
//                     color: selected ? _C.blue : _C.muted,
//                     fontWeight: FontWeight.w600,
//                     fontSize: 14,
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ),
//       );

//   /// "New to Tender Agent?  Create a company account" - opens page 2.
//   Widget _footer() => Column(
//         children: [
//           const Divider(height: 30, color: Color(0xFFE6EBF5)),
//           Wrap(
//             alignment: WrapAlignment.spaceBetween,
//             crossAxisAlignment: WrapCrossAlignment.center,
//             children: [
//               const Text(
//                 'New to Tender Agent?',
//                 style: TextStyle(color: _C.muted, fontSize: 14),
//               ),
//               TextButton(
//                 key: const ValueKey('create-account'),
//                 onPressed: _anyBusy ? null : widget.onSignUp,
//                 child: const Text(
//                   'Create a company account',
//                   style: TextStyle(
//                     color: _C.blue,
//                     fontWeight: FontWeight.w600,
//                     fontSize: 14,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       );

//   // ---------------------------------------------------------------- the two tabs

//   List<Widget> _emailForm() => [
//         _title('Welcome back', 'Log in to continue to your dashboard.'),
//         _label('Email address'),
//         TextField(
//           key: const ValueKey('email'),
//           controller: _email,
//           enabled: !_emailBusy,
//           keyboardType: TextInputType.emailAddress,
//           autofillHints: const [AutofillHints.email],
//           textInputAction: TextInputAction.next,
//           style: const TextStyle(fontSize: 16),
//           decoration: _decoration('you@company.com'),
//         ),
//         _label('Password'),
//         TextField(
//           key: const ValueKey('password'),
//           controller: _password,
//           enabled: !_emailBusy,
//           obscureText: _hide,
//           autofillHints: const [AutofillHints.password],
//           onSubmitted: (_) => _loginEmail(),
//           style: const TextStyle(fontSize: 16),
//           decoration: _decoration('Password').copyWith(
//             suffixIcon: IconButton(
//               key: const ValueKey('toggle-password'),
//               icon: Icon(
//                 _hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
//                 color: _C.muted,
//               ),
//               onPressed: () => setState(() => _hide = !_hide),
//             ),
//           ),
//         ),
//         _errorLine(_emailError, const ValueKey('login-error')),
//         const SizedBox(height: 16),
//         _primary(
//           key: const ValueKey('login-submit'),
//           onPressed: _emailBusy ? null : _loginEmail,
//           child: _emailBusy
//               ? _spinnerRow('Logging in...')
//               : const Text(
//                   'Log in',
//                   style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
//                 ),
//         ),
//         Center(
//           child: TextButton(
//             key: const ValueKey('forgot'),
//             onPressed: _emailBusy ? null : _forgot,
//             child: const Text(
//               'Forgot password?',
//               style: TextStyle(color: _C.blue, fontWeight: FontWeight.w600),
//             ),
//           ),
//         ),
//         _footer(),
//       ];

//   List<Widget> _mobileForm() {
//     final busy = _busy != null;
//     return [
//       _title(
//         'Sign in with your mobile',
//         'No password, and no payment details needed for the free check.',
//       ),
//       _label('Mobile number'),
//       TextField(
//         key: const ValueKey('mobile'),
//         controller: _phone,
//         enabled: !busy,
//         keyboardType: TextInputType.phone,
//         style: const TextStyle(fontSize: 16),
//         decoration: _decoration('+91 98765 43210'),
//       ),
//       const SizedBox(height: 8),
//       Row(
//         children: [
//           Expanded(
//             child: Text(
//               _sentTo == null ? '' : 'OTP sent to $_sentTo',
//               style: const TextStyle(color: _C.muted, fontSize: 13),
//             ),
//           ),
//           OutlinedButton(
//             key: const ValueKey('send-otp'),
//             onPressed: busy ? null : _send,
//             style: OutlinedButton.styleFrom(
//               foregroundColor: _C.blue,
//               side: const BorderSide(color: _C.blue, width: 1.4),
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
//             ),
//             child: Text(
//               _sentTo == null ? 'Send OTP' : 'Resend OTP',
//               style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
//             ),
//           ),
//         ],
//       ),
//       _label('OTP'),
//       TextField(
//         key: const ValueKey('otp'),
//         controller: _otp,
//         enabled: !busy,
//         keyboardType: TextInputType.number,
//         maxLength: 6,
//         style: const TextStyle(fontSize: 16),
//         decoration: _decoration('6-digit code').copyWith(counterText: ''),
//       ),
//       if (_sentTo != null && _returning)
//         const Padding(
//           padding: EdgeInsets.only(top: 14),
//           child: Text(
//             'Welcome back. This number already has an account - just enter the OTP.',
//             key: ValueKey('welcome-back'),
//             style: TextStyle(color: _C.muted, fontSize: 14),
//           ),
//         )
//       else ...[
//         _label('Company name'),
//         TextField(
//           key: const ValueKey('company'),
//           controller: _company,
//           enabled: !busy,
//           textCapitalization: TextCapitalization.words,
//           style: const TextStyle(fontSize: 16),
//           decoration: _decoration('As on your GST certificate'),
//         ),
//       ],
//       const SizedBox(height: 14),
//       Container(
//         padding: const EdgeInsets.all(12),
//         decoration: BoxDecoration(
//           color: _C.tabBg,
//           borderRadius: BorderRadius.circular(10),
//           border: Border.all(color: const Color(0xFFDCE6FB)),
//         ),
//         child: const Text.rich(
//           TextSpan(
//             children: [
//               TextSpan(
//                 text: 'Free plan: ',
//                 style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1E40AF)),
//               ),
//               TextSpan(text: '3 bid checks every month. Upgrade any time for your team.'),
//             ],
//           ),
//           style: TextStyle(color: Color(0xFF3D4560), fontSize: 14),
//         ),
//       ),
//       _errorLine(_mobileError, const ValueKey('signin-error')),
//       const SizedBox(height: 16),
//       _primary(
//         key: const ValueKey('signin-continue'),
//         onPressed: busy ? null : _continue,
//         child: busy
//             ? _spinnerRow(_busy!)
//             : const Text(
//                 'Continue',
//                 style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
//               ),
//       ),
//       _footer(),
//     ];
//   }

//   // ---------------------------------------------------------------- the page

//   Widget _header() => Column(
//         children: [
//           Row(
//             children: [
//               Container(
//                 width: 40,
//                 height: 40,
//                 decoration: BoxDecoration(
//                   color: Colors.white,
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: const Center(
//                   child: Text(
//                     'T',
//                     style: TextStyle(
//                       color: _C.blue,
//                       fontSize: 20,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               const Flexible(
//                 child: Text.rich(
//                   TextSpan(
//                     children: [
//                       TextSpan(text: 'Tender', style: TextStyle(color: Colors.white)),
//                       TextSpan(text: 'Agent', style: TextStyle(color: Color(0xFFDCEBFF))),
//                     ],
//                   ),
//                   style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
//                   overflow: TextOverflow.ellipsis,
//                 ),
//               ),
//               const Spacer(),
//               TextButton(
//                 key: const ValueKey('header-login'),
//                 onPressed: _anyBusy ? null : () => _pick(false),
//                 child: const Text(
//                   'Log in',
//                   style: TextStyle(color: Colors.white, fontSize: 15),
//                 ),
//               ),
//               const SizedBox(width: 4),
//               FilledButton(
//                 key: const ValueKey('header-signup'),
//                 style: FilledButton.styleFrom(
//                   backgroundColor: Colors.white,
//                   foregroundColor: _C.blue,
//                   minimumSize: const Size(0, 40),
//                   padding: const EdgeInsets.symmetric(horizontal: 16),
//                   shape: const StadiumBorder(),
//                 ),
//                 onPressed: _anyBusy ? null : widget.onSignUp,
//                 child: const Text('Sign up', style: TextStyle(fontWeight: FontWeight.w600)),
//               ),
//             ],
//           ),
//           const SizedBox(height: 12),
//           const Divider(height: 1, color: Color(0x40FFFFFF)),
//         ],
//       );

//   List<Widget> _hero() => [
//         Align(
//           alignment: Alignment.centerLeft,
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
//             decoration: BoxDecoration(
//               color: const Color(0x1FFFFFFF),
//               borderRadius: BorderRadius.circular(20),
//               border: Border.all(color: const Color(0x66FFFFFF)),
//             ),
//             child: const Text(
//               'FREE BID CHECK',
//               style: TextStyle(
//                 color: Colors.white,
//                 fontWeight: FontWeight.w700,
//                 letterSpacing: 1.6,
//                 fontSize: 12,
//               ),
//             ),
//           ),
//         ),
//         const SizedBox(height: 16),
//         const Text.rich(
//           TextSpan(
//             children: [
//               TextSpan(text: 'Check your bid '),
//               TextSpan(text: 'before you submit.', style: TextStyle(color: _C.yellow)),
//             ],
//           ),
//           style: TextStyle(
//             color: Colors.white,
//             fontSize: 34,
//             height: 1.12,
//             fontWeight: FontWeight.w800,
//           ),
//         ),
//         const SizedBox(height: 14),
//         const Text(
//           'Upload the tender and your bid. Get a score out of 10 and see what could get you rejected, in 5 minutes.',
//           style: TextStyle(color: Color(0xFFEAF2FF), fontSize: 16, height: 1.5),
//         ),
//         const SizedBox(height: 18),
//         for (var i = 0; i < _steps.length; i++)
//           Container(
//             margin: const EdgeInsets.only(bottom: 8),
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//             decoration: BoxDecoration(
//               color: const Color(0x26FFFFFF),
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(color: const Color(0x4DFFFFFF)),
//             ),
//             child: Row(
//               children: [
//                 CircleAvatar(
//                   radius: 14,
//                   backgroundColor: Colors.white,
//                   child: Text(
//                     '${i + 1}',
//                     style: const TextStyle(
//                       color: _C.blue,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 14),
//                 Expanded(
//                   child: Text(
//                     _steps[i],
//                     style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 15,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         const SizedBox(height: 10),
//         FilledButton(
//           key: const ValueKey('landing-cta'),
//           style: FilledButton.styleFrom(
//             backgroundColor: Colors.white,
//             foregroundColor: _C.blue,
//             minimumSize: const Size.fromHeight(54),
//             shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//           ),
//           onPressed: _anyBusy ? null : () => _pick(true),
//           child: const Text(
//             'Check my bid free',
//             style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
//           ),
//         ),
//         const SizedBox(height: 10),
//         const Center(
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Icon(Icons.lock_outline, size: 15, color: Color(0xFFEAF2FF)),
//               SizedBox(width: 6),
//               Flexible(
//                 child: Text(
//                   'Private. Files auto-delete after the check.',
//                   style: TextStyle(color: Color(0xFFEAF2FF), fontSize: 13),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ];

//   Widget _card() => Container(
//         key: _cardKey,
//         padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(24),
//           boxShadow: const [
//             BoxShadow(color: Color(0x33102A6B), blurRadius: 24, offset: Offset(0, 10)),
//           ],
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             Container(
//               padding: const EdgeInsets.all(4),
//               decoration: BoxDecoration(
//                 color: _C.tabBg,
//                 borderRadius: BorderRadius.circular(16),
//               ),
//               child: Row(
//                 children: [
//                   _tab('Log in with email', !_mobileTab, const ValueKey('tab-email'),
//                       () => _pick(false)),
//                   _tab('Sign in with mobile', _mobileTab, const ValueKey('tab-mobile'),
//                       () => _pick(true)),
//                 ],
//               ),
//             ),
//             ..._mobileTab ? _mobileForm() : _emailForm(),
//           ],
//         ),
//       );

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: _C.blue,
//       body: Container(
//         decoration: const BoxDecoration(
//           gradient: LinearGradient(
//             begin: Alignment.topLeft,
//             end: Alignment.bottomRight,
//             colors: [Color(0xFF5AA2F8), Color(0xFF2F7BEF), Color(0xFF1F5BD8)],
//           ),
//         ),
//         child: SafeArea(
//           child: SingleChildScrollView(
//             padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
//             child: Center(
//               child: ConstrainedBox(
//                 constraints: const BoxConstraints(maxWidth: 520),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.stretch,
//                   children: [
//                     _header(),
//                     const SizedBox(height: 22),
//                     ..._hero(),
//                     const SizedBox(height: 22),
//                     _card(),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/auth_service.dart';

/// Colours of this page (the same blue look as the website's first page).
class _C {
  static const blue = Color(0xFF1E3A8A); // dark blue: buttons, links, selected tab
  static const navy = Color(0xFF0B1635); // page background
  static const ink = Color(0xFF111A2E);
  static const muted = Color(0xFF5B6478);
  static const field = Color(0xFFF6F8FD);
  static const line = Color(0xFFD9E1F2);
  static const tabBg = Color(0xFFEEF3FF);
  static const accent = Color(0xFF9EC5FF); // light blue for "before you submit."
  static const error = Color(0xFFB3261E);
}

/// PAGE 1 of 2 - the first page, as on the website but for a phone:
/// blue gradient, "Free bid check" text and steps, then ONE card with two tabs:
/// "Log in with email" and "Sign in with mobile" (OTP).
/// PAGE 2 is the company sign-up wizard (SignupScreen), opened with "Sign up" / "Create a company account".
class AuthHomeScreen extends StatefulWidget {
  const AuthHomeScreen({
    super.key,
    required this.signInWithEmail,
    required this.sendPasswordReset,
    required this.signIn,
    required this.onSignUp,
    this.api,
  });

  /// Email + password log-in (AuthService.signIn). Throws AuthException with a readable message.
  final Future<void> Function(String email, String password) signInWithEmail;

  /// "Forgot password?" (AuthService.sendPasswordReset).
  final Future<void> Function(String email) sendPasswordReset;

  /// Signs in with the custom token the server returns after a correct OTP (AuthService.signInWithToken).
  final Future<void> Function(String token) signIn;

  /// Opens page 2, the company sign-up wizard.
  final VoidCallback onSignUp;

  /// The server client; tests pass their own.
  final ApiClient? api;

  @override
  State<AuthHomeScreen> createState() => _AuthHomeScreenState();
}

class _AuthHomeScreenState extends State<AuthHomeScreen> {
  late final ApiClient _api = widget.api ?? ApiClient();
  final _cardKey = GlobalKey();

  bool _mobileTab = false; // false = "Log in with email", true = "Sign in with mobile"

  // email tab
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _emailBusy = false;
  String? _emailError;

  // mobile tab
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _company = TextEditingController();
  String? _sentTo; // the number an OTP was sent to, as the server shows it
  bool _returning = false; // that number already has an account: no company name needed
  String? _busy; // what is happening now ("Sending the OTP...")
  String? _mobileError;

  static const _steps = [
    'Upload the tender paper',
    'Upload your technical bid',
    'Get your score and fixes',
  ];

  bool get _anyBusy => _busy != null || _emailBusy;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _otp.dispose();
    _company.dispose();
    super.dispose();
  }

  /// Switch the card's tab and bring the card into view.
  void _pick(bool mobile) {
    if (_anyBusy) return;
    setState(() {
      _mobileTab = mobile;
      _emailError = null;
      _mobileError = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _cardKey.currentContext;
      if (c != null && c.mounted) {
        Scrollable.ensureVisible(
          c,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          alignment: 0.04,
        );
      }
    });
  }

  // ---------------------------------------------------------------- email log-in

  Future<void> _loginEmail() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _emailError = 'Enter a valid email');
      return;
    }
    if (_password.text.isEmpty) {
      setState(() => _emailError = 'Enter your password');
      return;
    }
    setState(() {
      _emailBusy = true;
      _emailError = null;
    });
    try {
      await widget.signInWithEmail(email, _password.text);
    } on AuthException catch (e) {
      if (mounted) setState(() => _emailError = e.message);
    } finally {
      if (mounted) setState(() => _emailBusy = false);
    }
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      setState(
        () => _emailError = 'Enter your email first, then tap "Forgot password".',
      );
      return;
    }
    try {
      await widget.sendPasswordReset(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password reset email sent to $email.')),
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _emailError = e.message);
    }
  }

  // ---------------------------------------------------------------- mobile OTP sign-in

  Future<void> _send() async {
    setState(() {
      _busy = 'Sending the OTP...';
      _mobileError = null;
    });
    try {
      final sent = await _api.requestOtp(_phone.text.trim());
      if (mounted) {
        setState(() {
          _sentTo = sent.phone;
          _returning = sent.returning;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _mobileError = e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _continue() async {
    if (_sentTo == null) {
      setState(() => _mobileError = 'Tap Send OTP first, then enter the code you get.');
      return;
    }
    if (!_returning && _company.text.trim().isEmpty) {
      setState(() => _mobileError = 'Enter your company name.');
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(_otp.text.trim())) {
      setState(() => _mobileError = 'Enter the 6-digit OTP.');
      return;
    }
    setState(() {
      _busy = 'Checking your OTP...';
      _mobileError = null;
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
      if (mounted) setState(() { _mobileError = e.message; _busy = null; });
    } on AuthException catch (e) {
      if (mounted) setState(() { _mobileError = e.message; _busy = null; });
    }
  }

  // ---------------------------------------------------------------- small pieces

  InputDecoration _decoration(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF8A93A8)),
        filled: true,
        fillColor: _C.field,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _C.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _C.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _C.blue, width: 1.5),
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            color: _C.ink,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      );

  Widget _title(String title, String subtitle) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 18),
          Text(
            title,
            style: const TextStyle(
              color: _C.ink,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(subtitle, style: const TextStyle(color: _C.muted, fontSize: 15)),
        ],
      );

  Widget _errorLine(String? message, Key key) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            message,
            key: key,
            style: const TextStyle(color: _C.error, fontWeight: FontWeight.w600),
          ),
        );

  Widget _primary({
    required Key key,
    required VoidCallback? onPressed,
    required Widget child,
  }) =>
      FilledButton(
        key: key,
        style: FilledButton.styleFrom(
          backgroundColor: _C.blue,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: onPressed,
        child: child,
      );

  Widget _spinnerRow(String text) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Flexible(child: Text(text)),
        ],
      );

  Widget _tab(String label, bool selected, Key key, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          key: key,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              boxShadow: selected
                  ? const [
                      BoxShadow(
                        color: Color(0x1F1E3A8A),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: selected ? _C.blue : _C.muted,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  /// "New to Tender Agent?  Create a company account" - opens page 2.
  Widget _footer() => Column(
        children: [
          const Divider(height: 30, color: Color(0xFFE6EBF5)),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'New to Tender Agent?',
                style: TextStyle(color: _C.muted, fontSize: 14),
              ),
              TextButton(
                key: const ValueKey('create-account'),
                onPressed: _anyBusy ? null : widget.onSignUp,
                child: const Text(
                  'Create a company account',
                  style: TextStyle(
                    color: _C.blue,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
      );

  // ---------------------------------------------------------------- the two tabs

  List<Widget> _emailForm() => [
        _title('Welcome back', 'Log in to continue to your dashboard.'),
        _label('Email address'),
        TextField(
          key: const ValueKey('email'),
          controller: _email,
          enabled: !_emailBusy,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
          style: const TextStyle(fontSize: 16),
          decoration: _decoration('you@company.com'),
        ),
        _label('Password'),
        TextField(
          key: const ValueKey('password'),
          controller: _password,
          enabled: !_emailBusy,
          obscureText: _hide,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => _loginEmail(),
          style: const TextStyle(fontSize: 16),
          decoration: _decoration('Password').copyWith(
            suffixIcon: IconButton(
              key: const ValueKey('toggle-password'),
              icon: Icon(
                _hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: _C.muted,
              ),
              onPressed: () => setState(() => _hide = !_hide),
            ),
          ),
        ),
        _errorLine(_emailError, const ValueKey('login-error')),
        const SizedBox(height: 16),
        _primary(
          key: const ValueKey('login-submit'),
          onPressed: _emailBusy ? null : _loginEmail,
          child: _emailBusy
              ? _spinnerRow('Logging in...')
              : const Text(
                  'Log in',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
        ),
        Center(
          child: TextButton(
            key: const ValueKey('forgot'),
            onPressed: _emailBusy ? null : _forgot,
            child: const Text(
              'Forgot password?',
              style: TextStyle(color: _C.blue, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        _footer(),
      ];

  List<Widget> _mobileForm() {
    final busy = _busy != null;
    return [
      _title(
        'Sign in with your mobile',
        'No password, and no payment details needed for the free check.',
      ),
      _label('Mobile number'),
      TextField(
        key: const ValueKey('mobile'),
        controller: _phone,
        enabled: !busy,
        keyboardType: TextInputType.phone,
        style: const TextStyle(fontSize: 16),
        decoration: _decoration('+91 98765 43210'),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: Text(
              _sentTo == null ? '' : 'OTP sent to $_sentTo',
              style: const TextStyle(color: _C.muted, fontSize: 13),
            ),
          ),
          OutlinedButton(
            key: const ValueKey('send-otp'),
            onPressed: busy ? null : _send,
            style: OutlinedButton.styleFrom(
              foregroundColor: _C.blue,
              side: const BorderSide(color: _C.blue, width: 1.4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              _sentTo == null ? 'Send OTP' : 'Resend OTP',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
          ),
        ],
      ),
      _label('OTP'),
      TextField(
        key: const ValueKey('otp'),
        controller: _otp,
        enabled: !busy,
        keyboardType: TextInputType.number,
        maxLength: 6,
        style: const TextStyle(fontSize: 16),
        decoration: _decoration('6-digit code').copyWith(counterText: ''),
      ),
      if (_sentTo != null && _returning)
        const Padding(
          padding: EdgeInsets.only(top: 14),
          child: Text(
            'Welcome back. This number already has an account - just enter the OTP.',
            key: ValueKey('welcome-back'),
            style: TextStyle(color: _C.muted, fontSize: 14),
          ),
        )
      else ...[
        _label('Company name'),
        TextField(
          key: const ValueKey('company'),
          controller: _company,
          enabled: !busy,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(fontSize: 16),
          decoration: _decoration('As on your GST certificate'),
        ),
      ],
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _C.tabBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFDCE6FB)),
        ),
        child: const Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Free plan: ',
                style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1E40AF)),
              ),
              TextSpan(text: '3 bid checks every month. Upgrade any time for your team.'),
            ],
          ),
          style: TextStyle(color: Color(0xFF3D4560), fontSize: 14),
        ),
      ),
      _errorLine(_mobileError, const ValueKey('signin-error')),
      const SizedBox(height: 16),
      _primary(
        key: const ValueKey('signin-continue'),
        onPressed: busy ? null : _continue,
        child: busy
            ? _spinnerRow(_busy!)
            : const Text(
                'Continue',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
      ),
      _footer(),
    ];
  }

  // ---------------------------------------------------------------- the page

  Widget _header() => Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text(
                    'T',
                    style: TextStyle(
                      color: _C.blue,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: 'Tender', style: TextStyle(color: Colors.white)),
                      TextSpan(text: 'Agent', style: TextStyle(color: Color(0xFFDCEBFF))),
                    ],
                  ),
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Spacer(),
              TextButton(
                key: const ValueKey('header-login'),
                onPressed: _anyBusy ? null : () => _pick(false),
                child: const Text(
                  'Log in',
                  style: TextStyle(color: Colors.white, fontSize: 15),
                ),
              ),
              const SizedBox(width: 4),
              FilledButton(
                key: const ValueKey('header-signup'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: _C.blue,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: const StadiumBorder(),
                ),
                onPressed: _anyBusy ? null : widget.onSignUp,
                child: const Text('Sign up', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0x40FFFFFF)),
        ],
      );

  List<Widget> _hero() => [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0x1FFFFFFF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0x66FFFFFF)),
            ),
            child: const Text(
              'FREE BID CHECK',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.6,
                fontSize: 12,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text.rich(
          TextSpan(
            children: [
              TextSpan(text: 'Check your bid '),
              TextSpan(text: 'before you submit.', style: TextStyle(color: _C.accent)),
            ],
          ),
          style: TextStyle(
            color: Colors.white,
            fontSize: 34,
            height: 1.12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Upload the tender and your bid. Get a score out of 10 and see what could get you rejected, in 5 minutes.',
          style: TextStyle(color: Color(0xFFEAF2FF), fontSize: 16, height: 1.5),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < _steps.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0x26FFFFFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x4DFFFFFF)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.white,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: _C.blue,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    _steps[i],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        FilledButton(
          key: const ValueKey('landing-cta'),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: _C.blue,
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          onPressed: _anyBusy ? null : () => _pick(true),
          child: const Text(
            'Check my bid free',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 10),
        const Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 15, color: Color(0xFFEAF2FF)),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Private. Files auto-delete after the check.',
                  style: TextStyle(color: Color(0xFFEAF2FF), fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ];

  Widget _card() => Container(
        key: _cardKey,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 10)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _C.tabBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  _tab('Log in with email', !_mobileTab, const ValueKey('tab-email'),
                      () => _pick(false)),
                  _tab('Sign in with mobile', _mobileTab, const ValueKey('tab-mobile'),
                      () => _pick(true)),
                ],
              ),
            ),
            ..._mobileTab ? _mobileForm() : _emailForm(),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.navy,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B1635), Color(0xFF10224F), Color(0xFF162E6B)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(),
                    const SizedBox(height: 22),
                    ..._hero(),
                    const SizedBox(height: 22),
                    _card(),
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