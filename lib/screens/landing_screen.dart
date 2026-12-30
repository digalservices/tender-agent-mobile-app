// // import 'package:flutter/material.dart';
// // import '../l10n/l10n.dart';
// // import '../widgets/language_picker.dart';

// // /// Colours of the free Bid Check screens (the same navy / cream / orange as the website's first page).
// // class BidColors {
// //   static const navy = Color(0xFF141F3D);
// //   static const card = Color(0xFF1D2A52);
// //   static const cream = Color(0xFFF5F3EE);
// //   static const field = Color(0xFFFDFCF8);
// //   static const line = Color(0xFFD9D4C7);
// //   static const orange = Color(0xFFF4A65A);
// //   static const brown = Color(0xFFB04A1C);
// //   static const soft = Color(0xFFD5DBEE);
// //   static const muted = Color(0xFF4A5470);
// // }

// // /// The first screen for someone who is not signed in: "Check your bid before you submit".
// // class LandingScreen extends StatelessWidget {
// //   const LandingScreen({super.key, required this.onStart});

// //   /// "Sign in" and "Check my bid free" both open the mobile sign-in screen.
// //   final VoidCallback onStart;

// //   static const _steps = [
// //     'Upload the tender paper',
// //     'Upload your technical bid',
// //     'Get your score and fixes',
// //   ];

// //   @override
// //   Widget build(BuildContext context) {
// //     // On a short phone the whole page is drawn smaller (text and gaps), so it fits without scrolling.
// //     final media = MediaQuery.of(context);
// //     final room = media.size.height - media.padding.top - media.padding.bottom;
// //     final k = (room / 780.0).clamp(0.6, 1.0);
// //     return MediaQuery(
// //       data: media.copyWith(
// //         textScaler: TextScaler.linear(media.textScaler.scale(1) * k),
// //       ),
// //       child: Scaffold(
// //       backgroundColor: BidColors.navy,
// //       body: SafeArea(
// //         child: CustomScrollView(
// //           slivers: [
// //             SliverFillRemaining(
// //               hasScrollBody: false,
// //               child: Padding(
// //                 padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
// //                 child: Column(
// //                   crossAxisAlignment: CrossAxisAlignment.start,
// //                   children: [
// //                     Row(
// //                       children: [
// //                         const TrText(
// //                           'Tender Agent',
// //                           style: TextStyle(
// //                             color: Colors.white,
// //                             fontSize: 22,
// //                             fontWeight: FontWeight.w800,
// //                           ),
// //                         ),
// //                         const Spacer(),
// //                         const LanguageToggle(),
// //                         const SizedBox(width: 4),
// //                         TextButton(
// //                           key: const ValueKey('landing-signin'),
// //                           onPressed: onStart,
// //                           child: const TrText(
// //                             'Sign in',
// //                             style: TextStyle(
// //                               color: BidColors.soft,
// //                               fontSize: 16,
// //                             ),
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //                     SizedBox(height: 28 * k),
// //                     const TrText(
// //                       'FREE BID CHECK',
// //                       style: TextStyle(
// //                         color: BidColors.orange,
// //                         fontWeight: FontWeight.w800,
// //                         letterSpacing: 2,
// //                         fontSize: 13,
// //                       ),
// //                     ),
// //                     SizedBox(height: 14 * k),
// //                     const TrText(
// //                       'Check your bid before you submit.',
// //                       style: TextStyle(
// //                         color: Colors.white,
// //                         fontSize: 38,
// //                         height: 1.1,
// //                         fontWeight: FontWeight.w800,
// //                       ),
// //                     ),
// //                     SizedBox(height: 16 * k),
// //                     const TrText(
// //                       'Upload the tender and your bid. Get a score out of 10 and see what could get you rejected, in 5 minutes.',
// //                       style: TextStyle(
// //                         color: BidColors.soft,
// //                         fontSize: 17,
// //                         height: 1.5,
// //                       ),
// //                     ),
// //                     SizedBox(height: 24 * k),
// //                     for (var i = 0; i < _steps.length; i++)
// //                       Container(
// //                         margin: const EdgeInsets.only(bottom: 10),
// //                         padding: const EdgeInsets.symmetric(
// //                           horizontal: 14,
// //                           vertical: 12,
// //                         ),
// //                         decoration: BoxDecoration(
// //                           color: BidColors.card,
// //                           borderRadius: BorderRadius.circular(14),
// //                         ),
// //                         child: Row(
// //                           children: [
// //                             CircleAvatar(
// //                               radius: 15,
// //                               backgroundColor: BidColors.orange,
// //                               child: TrText(
// //                                 '${i + 1}',
// //                                 style: const TextStyle(
// //                                   color: BidColors.navy,
// //                                   fontWeight: FontWeight.w800,
// //                                 ),
// //                               ),
// //                             ),
// //                             const SizedBox(width: 14),
// //                             Expanded(
// //                               child: TrText(
// //                                 _steps[i],
// //                                 style: const TextStyle(
// //                                   color: Colors.white,
// //                                   fontSize: 16,
// //                                 ),
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //                       ),
// //                     const Spacer(),
// //                     SizedBox(height: 20 * k),
// //                     SizedBox(
// //                       width: double.infinity,
// //                       height: 54 * k,
// //                       child: FilledButton(
// //                         key: const ValueKey('landing-cta'),
// //                         style: FilledButton.styleFrom(
// //                           backgroundColor: BidColors.orange,
// //                           foregroundColor: BidColors.navy,
// //                         ),
// //                         onPressed: onStart,
// //                         child: const TrText(
// //                           'Check my bid free',
// //                           style: TextStyle(
// //                             fontSize: 18,
// //                             fontWeight: FontWeight.w700,
// //                           ),
// //                         ),
// //                       ),
// //                     ),
// //                     SizedBox(height: 12 * k),
// //                     const Center(
// //                       child: Row(
// //                         mainAxisSize: MainAxisSize.min,
// //                         children: [
// //                           Icon(
// //                             Icons.lock_outline,
// //                             size: 15,
// //                             color: BidColors.soft,
// //                           ),
// //                           SizedBox(width: 6),
// //                           TrText(
// //                             'Private. Files auto-delete after the check.',
// //                             style: TextStyle(
// //                               color: BidColors.soft,
// //                               fontSize: 13,
// //                             ),
// //                           ),
// //                         ],
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               ),
// //             ),
// //           ],
// //         ),
// //       ),
// //     ),
// //     );
// //   }
// // }
// import 'package:flutter/material.dart';

// import '../l10n/l10n.dart';
// import '../theme.dart';
// import '../widgets/language_picker.dart';

// /// Colours of the free Bid Check screens (other screens still use these).
// class BidColors {
//   static const navy = Color(0xFF141F3D);
//   static const card = Color(0xFF1D2A52);
//   static const cream = Color(0xFFF5F3EE);
//   static const field = Color(0xFFFDFCF8);
//   static const line = Color(0xFFD9D4C7);
//   static const orange = Color(0xFFF4A65A);
//   static const brown = Color(0xFFB04A1C);
//   static const soft = Color(0xFFD5DBEE);
//   static const muted = Color(0xFF4A5470);
// }

// /// Page 1 for someone who is not signed in: "Check your bid before you submit".
// class LandingScreen extends StatelessWidget {
//   const LandingScreen({super.key, required this.onStart});

//   /// "Sign in" and "Check my bid free" both open the sign-in page.
//   final VoidCallback onStart;

//   static const _steps = [
//     'Upload the tender paper',
//     'Upload your technical bid',
//     'Get your score and fixes',
//   ];

//   @override
//   Widget build(BuildContext context) {
//     // On a short phone the page is drawn a little smaller so it fits without scrolling.
//     final media = MediaQuery.of(context);
//     final room = media.size.height - media.padding.top - media.padding.bottom;
//     final k = (room / 780.0).clamp(0.6, 1.0);
//     return MediaQuery(
//       data: media.copyWith(
//         textScaler: TextScaler.linear(media.textScaler.scale(1) * k),
//       ),
//       child: Scaffold(
//         body: BubbleBackground(
//           child: SafeArea(
//             child: CustomScrollView(
//               slivers: [
//                 SliverFillRemaining(
//                   hasScrollBody: false,
//                   child: Padding(
//                     padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           children: [
//                             const TrText(
//                               'Tender Mitra',
//                               style: TextStyle(
//                                 color: AppColors.navy,
//                                 fontSize: 22,
//                                 fontWeight: FontWeight.w800,
//                               ),
//                             ),
//                             const Spacer(),
//                             const LanguageToggle(onDark: false),
//                           ],
//                         ),
//                         SizedBox(height: 32 * k),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 12,
//                             vertical: 6,
//                           ),
//                           decoration: BoxDecoration(
//                             color: Colors.white.withValues(alpha: 0.8),
//                             borderRadius: BorderRadius.circular(20),
//                           ),
//                           child: const TrText(
//                             'FREE BID CHECK',
//                             style: TextStyle(
//                               color: AppColors.blue,
//                               fontWeight: FontWeight.w800,
//                               letterSpacing: 1.5,
//                               fontSize: 12,
//                             ),
//                           ),
//                         ),
//                         SizedBox(height: 16 * k),
//                         const TrText(
//                           'Check your bid before you submit.',
//                           style: TextStyle(
//                             color: AppColors.navy,
//                             fontSize: 36,
//                             height: 1.12,
//                             fontWeight: FontWeight.w800,
//                           ),
//                         ),
//                         SizedBox(height: 14 * k),
//                         TrText(
//                           'Upload the tender and your bid. Get a score out of 10 and see what could get you rejected, in 5 minutes.',
//                           style: TextStyle(
//                             color: AppColors.navy.withValues(alpha: 0.7),
//                             fontSize: 16,
//                             height: 1.5,
//                           ),
//                         ),
//                         SizedBox(height: 24 * k),
//                         for (var i = 0; i < _steps.length; i++)
//                           Container(
//                             margin: const EdgeInsets.only(bottom: 10),
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 14,
//                               vertical: 12,
//                             ),
//                             decoration: BoxDecoration(
//                               color: Colors.white.withValues(alpha: 0.92),
//                               borderRadius: BorderRadius.circular(14),
//                               border: Border.all(
//                                 color: const Color(0xFFBBD9F5),
//                               ),
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: AppColors.blue.withValues(alpha: 0.10),
//                                   blurRadius: 14,
//                                   offset: const Offset(0, 4),
//                                 ),
//                               ],
//                             ),
//                             child: Row(
//                               children: [
//                                 CircleAvatar(
//                                   radius: 15,
//                                   backgroundColor: const Color(0xFFE3F1FD),
//                                   child: TrText(
//                                     '${i + 1}',
//                                     style: const TextStyle(
//                                       color: AppColors.blue,
//                                       fontWeight: FontWeight.w800,
//                                     ),
//                                   ),
//                                 ),
//                                 const SizedBox(width: 14),
//                                 Expanded(
//                                   child: TrText(
//                                     _steps[i],
//                                     style: const TextStyle(
//                                       color: AppColors.ink,
//                                       fontSize: 16,
//                                       fontWeight: FontWeight.w500,
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         const Spacer(),
//                         SizedBox(height: 20 * k),
//                         SizedBox(
//                           width: double.infinity,
//                           height: 54 * k,
//                           child: FilledButton(
//                             key: const ValueKey('landing-cta'),
//                             style: FilledButton.styleFrom(
//                               backgroundColor: AppColors.blue,
//                               foregroundColor: Colors.white,
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(14),
//                               ),
//                             ),
//                             onPressed: onStart,
//                             child: const TrText(
//                               'Check my bid free',
//                               style: TextStyle(
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.w700,
//                               ),
//                             ),
//                           ),
//                         ),
//                         SizedBox(height: 6 * k),
//                         Center(
//                           child: Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               TrText(
//                                 'Already have an account?',
//                                 style: TextStyle(
//                                   color: AppColors.navy.withValues(alpha: 0.7),
//                                   fontSize: 14,
//                                 ),
//                               ),
//                               TextButton(
//                                 key: const ValueKey('landing-signin'),
//                                 onPressed: onStart,
//                                 child: const TrText(
//                                   'Sign in',
//                                   style: TextStyle(
//                                     color: AppColors.blue,
//                                     fontWeight: FontWeight.w700,
//                                     fontSize: 14,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                         SizedBox(height: 4 * k),
//                         Center(
//                           child: Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               Icon(
//                                 Icons.lock_outline,
//                                 size: 15,
//                                 color: AppColors.navy.withValues(alpha: 0.55),
//                               ),
//                               const SizedBox(width: 6),
//                               TrText(
//                                 'Private. Files auto-delete after the check.',
//                                 style: TextStyle(
//                                   color: AppColors.navy.withValues(alpha: 0.55),
//                                   fontSize: 13,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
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
// import 'package:flutter/material.dart';

// import '../l10n/l10n.dart';
// import '../services/api_client.dart';
// import '../services/auth_service.dart';
// import '../widgets/language_picker.dart';

// /// Colours of the Bid Check screens (kept: bid_check_screen.dart uses these).
// class BidColors {
//   static const navy = Color(0xFF141F3D);
//   static const card = Color(0xFF1D2A52);
//   static const cream = Color(0xFFF5F3EE);
//   static const field = Color(0xFFFDFCF8);
//   static const line = Color(0xFFD9D4C7);
//   static const orange = Color(0xFFF4A65A);
//   static const brown = Color(0xFFB04A1C);
//   static const soft = Color(0xFFD5DBEE);
//   static const muted = Color(0xFF4A5470);
// }

// /// Colours of the light-blue first page.
// class BidLight {
//   static const blue = Color(0xFF2563EB);
//   static const ink = Color(0xFF0F1B3D);
//   static const text = Color(0xFF55607A);
//   static const chip = Color(0xFFE3EFFC);
//   static const border = Color(0xFFBCD6F3);
//   static const top = Color(0xFFF2F8FF);
//   static const bottom = Color(0xFFB9D6F4);
//   static const error = Color(0xFFB3261E);
// }

// /// The first page, all in one: check your bid, log in (mobile OTP or email) or register a new company.
// class LandingScreen extends StatefulWidget {
//   const LandingScreen({
//     super.key,
//     required this.auth,
//     required this.signIn,
//     required this.onSignUp,
//     this.api,
//   });

//   final AuthService auth;

//   /// Signs in with the custom token the server returns after a correct OTP (AuthService.signInWithToken).
//   final Future<void> Function(String token) signIn;

//   /// "Register with company details" opens the sign-up wizard.
//   final VoidCallback onSignUp;

//   /// The server client; tests pass their own.
//   final ApiClient? api;

//   @override
//   State<LandingScreen> createState() => _LandingScreenState();
// }

// class _LandingScreenState extends State<LandingScreen> {
//   late final ApiClient _api = widget.api ?? ApiClient();
//   final _form = GlobalKey<FormState>();
//   final _phone = TextEditingController();
//   final _otp = TextEditingController();
//   final _company = TextEditingController();
//   final _email = TextEditingController();
//   final _password = TextEditingController();

//   bool _emailMode = false;
//   bool _hide = true;
//   String? _sentTo; // the number an OTP was sent to, as the server shows it
//   bool _returning = false; // that number already has an account: no company name needed
//   String? _busy; // what is happening now ("Sending the OTP...")
//   String? _error;

//   static const _steps = [
//     'Upload the tender paper',
//     'Upload your technical bid',
//     'Get your score and fixes',
//   ];

//   @override
//   void dispose() {
//     _phone.dispose();
//     _otp.dispose();
//     _company.dispose();
//     _email.dispose();
//     _password.dispose();
//     super.dispose();
//   }

//   // ---------------------------------------------------------------- actions

//   Future<void> _send() async {
//     if (_phone.text.trim().isEmpty) {
//       setState(() => _error = 'Enter your mobile number.');
//       return;
//     }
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
//     } on AuthException catch (e) {
//       if (mounted) setState(() => _error = e.message);
//     } finally {
//       if (mounted && _error != null) setState(() => _busy = null);
//     }
//   }

//   Future<void> _emailLogin() async {
//     if (!_form.currentState!.validate()) return;
//     setState(() {
//       _busy = 'Logging you in...';
//       _error = null;
//     });
//     try {
//       await widget.auth.signIn(_email.text, _password.text);
//     } on AuthException catch (e) {
//       if (mounted) setState(() => _error = e.message);
//     } finally {
//       if (mounted) setState(() => _busy = null);
//     }
//   }

//   Future<void> _forgot() async {
//     final email = _email.text.trim();
//     if (email.isEmpty) {
//       setState(
//         () => _error = 'Enter your email first, then tap "Forgot password".',
//       );
//       return;
//     }
//     try {
//       await widget.auth.sendPasswordReset(email);
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: TrText(
//             'Password reset email sent to {email}.',
//             args: {'email': email},
//           ),
//         ),
//       );
//     } on AuthException catch (e) {
//       if (mounted) setState(() => _error = e.message);
//     }
//   }

//   void _setMode(bool email) => setState(() {
//     _emailMode = email;
//     _error = null;
//   });

//   // ----------------------------------------------------------------- pieces

//   InputDecoration _decoration(String hint, {Widget? suffix}) {
//     OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
//       borderRadius: BorderRadius.circular(12),
//       borderSide: BorderSide(color: c, width: w),
//     );
//     return InputDecoration(
//       hintText: tr(hint),
//       suffixIcon: suffix,
//       filled: true,
//       fillColor: Colors.white,
//       isDense: true,
//       contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
//       border: border(BidLight.border),
//       enabledBorder: border(BidLight.border),
//       disabledBorder: border(BidLight.border),
//       focusedBorder: border(BidLight.blue, 2),
//       errorBorder: border(BidLight.error),
//       focusedErrorBorder: border(BidLight.error, 2),
//     );
//   }

//   static const _fieldStyle = TextStyle(fontSize: 16, color: BidLight.ink);

//   Widget _modeToggle() {
//     Widget tab(String text, bool email) {
//       final on = _emailMode == email;
//       return Expanded(
//         child: GestureDetector(
//           onTap: _busy != null ? null : () => _setMode(email),
//           child: Container(
//             padding: const EdgeInsets.symmetric(vertical: 10),
//             alignment: Alignment.center,
//             decoration: BoxDecoration(
//               color: on ? BidLight.blue : Colors.transparent,
//               borderRadius: BorderRadius.circular(10),
//             ),
//             child: TrText(
//               text,
//               style: TextStyle(
//                 color: on ? Colors.white : BidLight.text,
//                 fontWeight: FontWeight.w700,
//                 fontSize: 14,
//               ),
//             ),
//           ),
//         ),
//       );
//     }

//     return Container(
//       padding: const EdgeInsets.all(4),
//       decoration: BoxDecoration(
//         color: BidLight.chip,
//         borderRadius: BorderRadius.circular(14),
//       ),
//       child: Row(children: [tab('Mobile OTP', false), tab('Email', true)]),
//     );
//   }

//   Widget _errorText() => _error == null
//       ? const SizedBox.shrink()
//       : Padding(
//           padding: const EdgeInsets.only(top: 10),
//           child: TrText(
//             _error!,
//             key: const ValueKey('signin-error'),
//             style: const TextStyle(
//               color: BidLight.error,
//               fontWeight: FontWeight.w600,
//               fontSize: 14,
//             ),
//           ),
//         );

//   Widget _cta(String text, VoidCallback onTap, Key key) {
//     final busy = _busy != null;
//     return SizedBox(
//       width: double.infinity,
//       height: 52,
//       child: FilledButton(
//         key: key,
//         style: FilledButton.styleFrom(
//           backgroundColor: BidLight.blue,
//           foregroundColor: Colors.white,
//           disabledBackgroundColor: BidLight.blue,
//           disabledForegroundColor: Colors.white,
//           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//         ),
//         onPressed: busy ? null : onTap,
//         child: busy
//             ? Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   const SizedBox(
//                     width: 18,
//                     height: 18,
//                     child: CircularProgressIndicator(
//                       strokeWidth: 2,
//                       color: Colors.white,
//                     ),
//                   ),
//                   const SizedBox(width: 12),
//                   Flexible(child: TrText(_busy!)),
//                 ],
//               )
//             : TrText(
//                 text,
//                 style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
//               ),
//       ),
//     );
//   }

//   Widget _stepsRow() => Row(
//     children: [
//       for (var i = 0; i < _steps.length; i++)
//         Expanded(
//           child: Column(
//             children: [
//               CircleAvatar(
//                 radius: 14,
//                 backgroundColor: BidLight.chip,
//                 child: Text(
//                   '${i + 1}',
//                   style: const TextStyle(
//                     color: BidLight.blue,
//                     fontWeight: FontWeight.w800,
//                   ),
//                 ),
//               ),
//               const SizedBox(height: 6),
//               TrText(
//                 _steps[i],
//                 textAlign: TextAlign.center,
//                 style: const TextStyle(color: BidLight.ink, fontSize: 12),
//               ),
//             ],
//           ),
//         ),
//     ],
//   );

//   // ------------------------------------------------------------ mobile form

//   List<Widget> _mobileForm() {
//     final busy = _busy != null;
//     return [
//       Row(
//         children: [
//           Expanded(
//             child: TextField(
//               key: const ValueKey('mobile'),
//               controller: _phone,
//               enabled: !busy,
//               keyboardType: TextInputType.phone,
//               style: _fieldStyle,
//               decoration: _decoration('+91 98765 43210'),
//             ),
//           ),
//           const SizedBox(width: 8),
//           OutlinedButton(
//             key: const ValueKey('send-otp'),
//             onPressed: busy ? null : _send,
//             style: OutlinedButton.styleFrom(
//               foregroundColor: BidLight.blue,
//               minimumSize: const Size(0, 48),
//               side: const BorderSide(color: BidLight.blue, width: 1.5),
//               shape: RoundedRectangleBorder(
//                 borderRadius: BorderRadius.circular(12),
//               ),
//             ),
//             child: TrText(
//               _sentTo == null ? 'Send OTP' : 'Resend OTP',
//               style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
//             ),
//           ),
//         ],
//       ),
//       if (_sentTo != null)
//         Padding(
//           padding: const EdgeInsets.only(top: 6),
//           child: TrText(
//             'OTP sent to {sentTo}',
//             args: {'sentTo': _sentTo},
//             style: const TextStyle(color: BidLight.text, fontSize: 13),
//           ),
//         ),
//       const SizedBox(height: 10),
//       TextField(
//         key: const ValueKey('otp'),
//         controller: _otp,
//         enabled: !busy,
//         keyboardType: TextInputType.number,
//         maxLength: 6,
//         style: _fieldStyle,
//         decoration: _decoration('6-digit code').copyWith(counterText: ''),
//       ),
//       if (_sentTo != null && _returning)
//         const Padding(
//           padding: EdgeInsets.only(top: 10),
//           child: TrText(
//             'Welcome back. This number already has an account - just enter the OTP.',
//             key: ValueKey('welcome-back'),
//             style: TextStyle(color: BidLight.text, fontSize: 13),
//           ),
//         )
//       else ...[
//         const SizedBox(height: 10),
//         TextField(
//           key: const ValueKey('company'),
//           controller: _company,
//           enabled: !busy,
//           textCapitalization: TextCapitalization.words,
//           style: _fieldStyle,
//           decoration: _decoration('Company name (as on your GST certificate)'),
//         ),
//       ],
//       _errorText(),
//       const SizedBox(height: 12),
//       _cta('Continue', _continue, const ValueKey('signin-continue')),
//     ];
//   }

//   // ------------------------------------------------------------- email form

//   List<Widget> _emailForm() {
//     final busy = _busy != null;
//     return [
//       Form(
//         key: _form,
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.stretch,
//           children: [
//             TextFormField(
//               key: const ValueKey('login-email'),
//               controller: _email,
//               enabled: !busy,
//               keyboardType: TextInputType.emailAddress,
//               autofillHints: const [AutofillHints.email],
//               textInputAction: TextInputAction.next,
//               style: _fieldStyle,
//               decoration: _decoration('Email'),
//               validator: (v) => (v == null || !v.contains('@'))
//                   ? tr('Enter a valid email')
//                   : null,
//             ),
//             const SizedBox(height: 10),
//             TextFormField(
//               key: const ValueKey('login-password'),
//               controller: _password,
//               enabled: !busy,
//               obscureText: _hide,
//               autofillHints: const [AutofillHints.password],
//               textInputAction: TextInputAction.done,
//               style: _fieldStyle,
//               decoration: _decoration(
//                 'Password',
//                 suffix: IconButton(
//                   icon: Icon(
//                     _hide
//                         ? Icons.visibility_outlined
//                         : Icons.visibility_off_outlined,
//                     color: BidLight.text,
//                   ),
//                   onPressed: () => setState(() => _hide = !_hide),
//                 ),
//               ),
//               validator: (v) =>
//                   (v == null || v.isEmpty) ? tr('Enter your password') : null,
//               onFieldSubmitted: (_) => busy ? null : _emailLogin(),
//             ),
//           ],
//         ),
//       ),
//       Align(
//         alignment: Alignment.centerRight,
//         child: TextButton(
//           key: const ValueKey('login-forgot'),
//           onPressed: busy ? null : _forgot,
//           child: const TrText(
//             'Forgot password?',
//             style: TextStyle(color: BidLight.blue, fontSize: 14),
//           ),
//         ),
//       ),
//       _errorText(),
//       const SizedBox(height: 6),
//       _cta('Log in', _emailLogin, const ValueKey('login-cta')),
//     ];
//   }

//   // ------------------------------------------------------------------ build

//   @override
//   Widget build(BuildContext context) {
//     final busy = _busy != null;
//     // On a short phone the whole page is drawn smaller (text and gaps), so it fits without scrolling.
//     final media = MediaQuery.of(context);
//     final room = media.size.height - media.padding.top - media.padding.bottom;
//     final k = (room / 780.0).clamp(0.6, 1.0);
//     return MediaQuery(
//       data: media.copyWith(
//         textScaler: TextScaler.linear(media.textScaler.scale(1) * k),
//       ),
//       child: Scaffold(
//         body: Container(
//           decoration: const BoxDecoration(
//             gradient: LinearGradient(
//               begin: Alignment.topCenter,
//               end: Alignment.bottomCenter,
//               colors: [BidLight.top, BidLight.bottom],
//             ),
//           ),
//           child: Stack(
//             children: [
//               const Positioned.fill(child: CustomPaint(painter: _BubblesPainter())),
//               SafeArea(
//                 child: CustomScrollView(
//                   slivers: [
//                     SliverFillRemaining(
//                       hasScrollBody: false,
//                       child: Padding(
//                         padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             const Row(
//                               children: [
//                                 TrText(
//                                   'Tender Mitra',
//                                   style: TextStyle(
//                                     color: BidLight.ink,
//                                     fontSize: 22,
//                                     fontWeight: FontWeight.w800,
//                                   ),
//                                 ),
//                                 Spacer(),
//                                 LanguageToggle(),
//                               ],
//                             ),
//                             SizedBox(height: 16 * k),
//                             Container(
//                               padding: const EdgeInsets.symmetric(
//                                 horizontal: 16,
//                                 vertical: 9,
//                               ),
//                               decoration: BoxDecoration(
//                                 color: Colors.white.withValues(alpha: 0.85),
//                                 borderRadius: BorderRadius.circular(999),
//                               ),
//                               child: const TrText(
//                                 'FREE BID CHECK',
//                                 style: TextStyle(
//                                   color: BidLight.blue,
//                                   fontWeight: FontWeight.w800,
//                                   letterSpacing: 2,
//                                   fontSize: 12,
//                                 ),
//                               ),
//                             ),
//                             SizedBox(height: 12 * k),
//                             const TrText(
//                               'Check your bid before you submit.',
//                               style: TextStyle(
//                                 color: BidLight.ink,
//                                 fontSize: 34,
//                                 height: 1.1,
//                                 fontWeight: FontWeight.w800,
//                               ),
//                             ),
//                             SizedBox(height: 10 * k),
//                             const TrText(
//                               'Upload the tender and your bid. Get a score out of 10 and see what could get you rejected, in 5 minutes.',
//                               style: TextStyle(
//                                 color: BidLight.text,
//                                 fontSize: 15,
//                                 height: 1.45,
//                               ),
//                             ),
//                             SizedBox(height: 14 * k),
//                             _stepsRow(),
//                             SizedBox(height: 14 * k),
//                             Container(
//                               padding: const EdgeInsets.all(14),
//                               decoration: BoxDecoration(
//                                 color: Colors.white.withValues(alpha: 0.92),
//                                 borderRadius: BorderRadius.circular(20),
//                                 border: Border.all(color: BidLight.border),
//                               ),
//                               child: Column(
//                                 crossAxisAlignment: CrossAxisAlignment.stretch,
//                                 children: [
//                                   _modeToggle(),
//                                   const SizedBox(height: 12),
//                                   ...(_emailMode ? _emailForm() : _mobileForm()),
//                                 ],
//                               ),
//                             ),
//                             const Spacer(),
//                             SizedBox(height: 8 * k),
//                             Center(
//                               child: Wrap(
//                                 crossAxisAlignment: WrapCrossAlignment.center,
//                                 children: [
//                                   const TrText(
//                                     'New user?',
//                                     style: TextStyle(
//                                       color: BidLight.text,
//                                       fontSize: 15,
//                                     ),
//                                   ),
//                                   TextButton(
//                                     key: const ValueKey('landing-signup'),
//                                     onPressed: busy ? null : widget.onSignUp,
//                                     child: const TrText(
//                                       'Register with company details',
//                                       style: TextStyle(
//                                         color: BidLight.blue,
//                                         fontSize: 15,
//                                         fontWeight: FontWeight.w700,
//                                       ),
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                             const Center(
//                               child: Row(
//                                 mainAxisSize: MainAxisSize.min,
//                                 children: [
//                                   Icon(
//                                     Icons.lock_outline,
//                                     size: 15,
//                                     color: BidLight.text,
//                                   ),
//                                   SizedBox(width: 6),
//                                   TrText(
//                                     'Private. Files auto-delete after the check.',
//                                     style: TextStyle(
//                                       color: BidLight.text,
//                                       fontSize: 13,
//                                     ),
//                                   ),
//                                 ],
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// /// The soft bubbles in the background.
// class _BubblesPainter extends CustomPainter {
//   const _BubblesPainter();

//   // x and y as a share of the screen, radius in pixels
//   static const _bubbles = [
//     (0.55, 0.02, 60.0),
//     (0.45, 0.17, 62.0),
//     (0.95, 0.22, 26.0),
//     (0.02, 0.37, 24.0),
//     (0.65, 0.31, 56.0),
//     (0.25, 0.62, 58.0),
//     (0.47, 0.67, 24.0),
//     (0.72, 0.77, 36.0),
//     (0.93, 0.86, 44.0),
//     (0.12, 0.97, 58.0),
//   ];

//   @override
//   void paint(Canvas canvas, Size size) {
//     final fill = Paint()..color = Colors.white.withValues(alpha: 0.28);
//     final edge = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeWidth = 1.5
//       ..color = Colors.white.withValues(alpha: 0.7);
//     final dot = Paint()..color = Colors.white.withValues(alpha: 0.9);
//     for (final (x, y, r) in _bubbles) {
//       final c = Offset(size.width * x, size.height * y);
//       canvas.drawCircle(c, r, fill);
//       canvas.drawCircle(c, r, edge);
//       canvas.drawCircle(c.translate(-r * 0.3, -r * 0.35), r * 0.1, dot);
//     }
//   }

//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// }

// // import 'package:flutter/material.dart';
// // import '../l10n/l10n.dart';
// // import '../widgets/language_picker.dart';

// // /// Colours of the free Bid Check screens (the same navy / cream / orange as the website's first page).
// // class BidColors {
// //   static const navy = Color(0xFF141F3D);
// //   static const card = Color(0xFF1D2A52);
// //   static const cream = Color(0xFFF5F3EE);
// //   static const field = Color(0xFFFDFCF8);
// //   static const line = Color(0xFFD9D4C7);
// //   static const orange = Color(0xFFF4A65A);
// //   static const brown = Color(0xFFB04A1C);
// //   static const soft = Color(0xFFD5DBEE);
// //   static const muted = Color(0xFF4A5470);
// // }

// // /// The first screen for someone who is not signed in: "Check your bid before you submit".
// // class LandingScreen extends StatelessWidget {
// //   const LandingScreen({super.key, required this.onStart});

// //   /// "Sign in" and "Check my bid free" both open the mobile sign-in screen.
// //   final VoidCallback onStart;

// //   static const _steps = [
// //     'Upload the tender paper',
// //     'Upload your technical bid',
// //     'Get your score and fixes',
// //   ];

// //   @override
// //   Widget build(BuildContext context) {
// //     // On a short phone the whole page is drawn smaller (text and gaps), so it fits without scrolling.
// //     final media = MediaQuery.of(context);
// //     final room = media.size.height - media.padding.top - media.padding.bottom;
// //     final k = (room / 780.0).clamp(0.6, 1.0);
// //     return MediaQuery(
// //       data: media.copyWith(
// //         textScaler: TextScaler.linear(media.textScaler.scale(1) * k),
// //       ),
// //       child: Scaffold(
// //       backgroundColor: BidColors.navy,
// //       body: SafeArea(
// //         child: CustomScrollView(
// //           slivers: [
// //             SliverFillRemaining(
// //               hasScrollBody: false,
// //               child: Padding(
// //                 padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
// //                 child: Column(
// //                   crossAxisAlignment: CrossAxisAlignment.start,
// //                   children: [
// //                     Row(
// //                       children: [
// //                         const TrText(
// //                           'Tender Agent',
// //                           style: TextStyle(
// //                             color: Colors.white,
// //                             fontSize: 22,
// //                             fontWeight: FontWeight.w800,
// //                           ),
// //                         ),
// //                         const Spacer(),
// //                         const LanguageToggle(),
// //                         const SizedBox(width: 4),
// //                         TextButton(
// //                           key: const ValueKey('landing-signin'),
// //                           onPressed: onStart,
// //                           child: const TrText(
// //                             'Sign in',
// //                             style: TextStyle(
// //                               color: BidColors.soft,
// //                               fontSize: 16,
// //                             ),
// //                           ),
// //                         ),
// //                       ],
// //                     ),
// //                     SizedBox(height: 28 * k),
// //                     const TrText(
// //                       'FREE BID CHECK',
// //                       style: TextStyle(
// //                         color: BidColors.orange,
// //                         fontWeight: FontWeight.w800,
// //                         letterSpacing: 2,
// //                         fontSize: 13,
// //                       ),
// //                     ),
// //                     SizedBox(height: 14 * k),
// //                     const TrText(
// //                       'Check your bid before you submit.',
// //                       style: TextStyle(
// //                         color: Colors.white,
// //                         fontSize: 38,
// //                         height: 1.1,
// //                         fontWeight: FontWeight.w800,
// //                       ),
// //                     ),
// //                     SizedBox(height: 16 * k),
// //                     const TrText(
// //                       'Upload the tender and your bid. Get a score out of 10 and see what could get you rejected, in 5 minutes.',
// //                       style: TextStyle(
// //                         color: BidColors.soft,
// //                         fontSize: 17,
// //                         height: 1.5,
// //                       ),
// //                     ),
// //                     SizedBox(height: 24 * k),
// //                     for (var i = 0; i < _steps.length; i++)
// //                       Container(
// //                         margin: const EdgeInsets.only(bottom: 10),
// //                         padding: const EdgeInsets.symmetric(
// //                           horizontal: 14,
// //                           vertical: 12,
// //                         ),
// //                         decoration: BoxDecoration(
// //                           color: BidColors.card,
// //                           borderRadius: BorderRadius.circular(14),
// //                         ),
// //                         child: Row(
// //                           children: [
// //                             CircleAvatar(
// //                               radius: 15,
// //                               backgroundColor: BidColors.orange,
// //                               child: TrText(
// //                                 '${i + 1}',
// //                                 style: const TextStyle(
// //                                   color: BidColors.navy,
// //                                   fontWeight: FontWeight.w800,
// //                                 ),
// //                               ),
// //                             ),
// //                             const SizedBox(width: 14),
// //                             Expanded(
// //                               child: TrText(
// //                                 _steps[i],
// //                                 style: const TextStyle(
// //                                   color: Colors.white,
// //                                   fontSize: 16,
// //                                 ),
// //                               ),
// //                             ),
// //                           ],
// //                         ),
// //                       ),
// //                     const Spacer(),
// //                     SizedBox(height: 20 * k),
// //                     SizedBox(
// //                       width: double.infinity,
// //                       height: 54 * k,
// //                       child: FilledButton(
// //                         key: const ValueKey('landing-cta'),
// //                         style: FilledButton.styleFrom(
// //                           backgroundColor: BidColors.orange,
// //                           foregroundColor: BidColors.navy,
// //                         ),
// //                         onPressed: onStart,
// //                         child: const TrText(
// //                           'Check my bid free',
// //                           style: TextStyle(
// //                             fontSize: 18,
// //                             fontWeight: FontWeight.w700,
// //                           ),
// //                         ),
// //                       ),
// //                     ),
// //                     SizedBox(height: 12 * k),
// //                     const Center(
// //                       child: Row(
// //                         mainAxisSize: MainAxisSize.min,
// //                         children: [
// //                           Icon(
// //                             Icons.lock_outline,
// //                             size: 15,
// //                             color: BidColors.soft,
// //                           ),
// //                           SizedBox(width: 6),
// //                           TrText(
// //                             'Private. Files auto-delete after the check.',
// //                             style: TextStyle(
// //                               color: BidColors.soft,
// //                               fontSize: 13,
// //                             ),
// //                           ),
// //                         ],
// //                       ),
// //                     ),
// //                   ],
// //                 ),
// //               ),
// //             ),
// //           ],
// //         ),
// //       ),
// //     ),
// //     );
// //   }
// // }
// import 'package:flutter/material.dart';

// import '../l10n/l10n.dart';
// import '../theme.dart';
// import '../widgets/language_picker.dart';

// /// Colours of the free Bid Check screens (other screens still use these).
// class BidColors {
//   static const navy = Color(0xFF141F3D);
//   static const card = Color(0xFF1D2A52);
//   static const cream = Color(0xFFF5F3EE);
//   static const field = Color(0xFFFDFCF8);
//   static const line = Color(0xFFD9D4C7);
//   static const orange = Color(0xFFF4A65A);
//   static const brown = Color(0xFFB04A1C);
//   static const soft = Color(0xFFD5DBEE);
//   static const muted = Color(0xFF4A5470);
// }

// /// Page 1 for someone who is not signed in: "Check your bid before you submit".
// class LandingScreen extends StatelessWidget {
//   const LandingScreen({super.key, required this.onStart});

//   /// "Sign in" and "Check my bid free" both open the sign-in page.
//   final VoidCallback onStart;

//   static const _steps = [
//     'Upload the tender paper',
//     'Upload your technical bid',
//     'Get your score and fixes',
//   ];

//   @override
//   Widget build(BuildContext context) {
//     // On a short phone the page is drawn a little smaller so it fits without scrolling.
//     final media = MediaQuery.of(context);
//     final room = media.size.height - media.padding.top - media.padding.bottom;
//     final k = (room / 780.0).clamp(0.6, 1.0);
//     return MediaQuery(
//       data: media.copyWith(
//         textScaler: TextScaler.linear(media.textScaler.scale(1) * k),
//       ),
//       child: Scaffold(
//         body: BubbleBackground(
//           child: SafeArea(
//             child: CustomScrollView(
//               slivers: [
//                 SliverFillRemaining(
//                   hasScrollBody: false,
//                   child: Padding(
//                     padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           children: [
//                             const TrText(
//                               'Tender Mitra',
//                               style: TextStyle(
//                                 color: AppColors.navy,
//                                 fontSize: 22,
//                                 fontWeight: FontWeight.w800,
//                               ),
//                             ),
//                             const Spacer(),
//                             const LanguageToggle(onDark: false),
//                           ],
//                         ),
//                         SizedBox(height: 32 * k),
//                         Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 12,
//                             vertical: 6,
//                           ),
//                           decoration: BoxDecoration(
//                             color: Colors.white.withValues(alpha: 0.8),
//                             borderRadius: BorderRadius.circular(20),
//                           ),
//                           child: const TrText(
//                             'FREE BID CHECK',
//                             style: TextStyle(
//                               color: AppColors.blue,
//                               fontWeight: FontWeight.w800,
//                               letterSpacing: 1.5,
//                               fontSize: 12,
//                             ),
//                           ),
//                         ),
//                         SizedBox(height: 16 * k),
//                         const TrText(
//                           'Check your bid before you submit.',
//                           style: TextStyle(
//                             color: AppColors.navy,
//                             fontSize: 36,
//                             height: 1.12,
//                             fontWeight: FontWeight.w800,
//                           ),
//                         ),
//                         SizedBox(height: 14 * k),
//                         TrText(
//                           'Upload the tender and your bid. Get a score out of 10 and see what could get you rejected, in 5 minutes.',
//                           style: TextStyle(
//                             color: AppColors.navy.withValues(alpha: 0.7),
//                             fontSize: 16,
//                             height: 1.5,
//                           ),
//                         ),
//                         SizedBox(height: 24 * k),
//                         for (var i = 0; i < _steps.length; i++)
//                           Container(
//                             margin: const EdgeInsets.only(bottom: 10),
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 14,
//                               vertical: 12,
//                             ),
//                             decoration: BoxDecoration(
//                               color: Colors.white.withValues(alpha: 0.92),
//                               borderRadius: BorderRadius.circular(14),
//                               border: Border.all(
//                                 color: const Color(0xFFBBD9F5),
//                               ),
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: AppColors.blue.withValues(alpha: 0.10),
//                                   blurRadius: 14,
//                                   offset: const Offset(0, 4),
//                                 ),
//                               ],
//                             ),
//                             child: Row(
//                               children: [
//                                 CircleAvatar(
//                                   radius: 15,
//                                   backgroundColor: const Color(0xFFE3F1FD),
//                                   child: TrText(
//                                     '${i + 1}',
//                                     style: const TextStyle(
//                                       color: AppColors.blue,
//                                       fontWeight: FontWeight.w800,
//                                     ),
//                                   ),
//                                 ),
//                                 const SizedBox(width: 14),
//                                 Expanded(
//                                   child: TrText(
//                                     _steps[i],
//                                     style: const TextStyle(
//                                       color: AppColors.ink,
//                                       fontSize: 16,
//                                       fontWeight: FontWeight.w500,
//                                     ),
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                         const Spacer(),
//                         SizedBox(height: 20 * k),
//                         SizedBox(
//                           width: double.infinity,
//                           height: 54 * k,
//                           child: FilledButton(
//                             key: const ValueKey('landing-cta'),
//                             style: FilledButton.styleFrom(
//                               backgroundColor: AppColors.blue,
//                               foregroundColor: Colors.white,
//                               shape: RoundedRectangleBorder(
//                                 borderRadius: BorderRadius.circular(14),
//                               ),
//                             ),
//                             onPressed: onStart,
//                             child: const TrText(
//                               'Check my bid free',
//                               style: TextStyle(
//                                 fontSize: 18,
//                                 fontWeight: FontWeight.w700,
//                               ),
//                             ),
//                           ),
//                         ),
//                         SizedBox(height: 6 * k),
//                         Center(
//                           child: Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               TrText(
//                                 'Already have an account?',
//                                 style: TextStyle(
//                                   color: AppColors.navy.withValues(alpha: 0.7),
//                                   fontSize: 14,
//                                 ),
//                               ),
//                               TextButton(
//                                 key: const ValueKey('landing-signin'),
//                                 onPressed: onStart,
//                                 child: const TrText(
//                                   'Sign in',
//                                   style: TextStyle(
//                                     color: AppColors.blue,
//                                     fontWeight: FontWeight.w700,
//                                     fontSize: 14,
//                                   ),
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                         SizedBox(height: 4 * k),
//                         Center(
//                           child: Row(
//                             mainAxisSize: MainAxisSize.min,
//                             children: [
//                               Icon(
//                                 Icons.lock_outline,
//                                 size: 15,
//                                 color: AppColors.navy.withValues(alpha: 0.55),
//                               ),
//                               const SizedBox(width: 6),
//                               TrText(
//                                 'Private. Files auto-delete after the check.',
//                                 style: TextStyle(
//                                   color: AppColors.navy.withValues(alpha: 0.55),
//                                   fontSize: 13,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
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

/// Colours of the Bid Check screens (kept: bid_check_screen.dart uses these).
class BidColors {
  static const navy = Color(0xFF141F3D);
  static const card = Color(0xFF1D2A52);
  static const cream = Color(0xFFF5F3EE);
  static const field = Color(0xFFFDFCF8);
  static const line = Color(0xFFD9D4C7);
  static const orange = Color(0xFFF4A65A);
  static const brown = Color(0xFFB04A1C);
  static const soft = Color(0xFFD5DBEE);
  static const muted = Color(0xFF4A5470);
}

/// Colours of the light-blue first page.
class BidLight {
  static const blue = Color(0xFF2563EB);
  static const ink = Color(0xFF0F1B3D);
  static const text = Color(0xFF55607A);
  static const chip = Color(0xFFE3EFFC);
  static const border = Color(0xFFBCD6F3);
  static const top = Color(0xFFF2F8FF);
  static const bottom = Color(0xFFB9D6F4);
  static const error = Color(0xFFB3261E);
}

/// The first page, all in one: check your bid, log in (mobile OTP or email) or register a new company.
class LandingScreen extends StatefulWidget {
  const LandingScreen({
    super.key,
    required this.auth,
    required this.signIn,
    required this.onSignUp,
    this.api,
  });

  final AuthService auth;

  /// Signs in with the custom token the server returns after a correct OTP (AuthService.signInWithToken).
  final Future<void> Function(String token) signIn;

  /// "Register with company details" opens the sign-up wizard.
  final VoidCallback onSignUp;

  /// The server client; tests pass their own.
  final ApiClient? api;

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  late final ApiClient _api = widget.api ?? ApiClient();
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _company = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _emailMode = false;
  bool _hide = true;
  String? _sentTo; // the number an OTP was sent to, as the server shows it
  bool _returning = false; // that number already has an account: no company name needed
  String? _busy; // what is happening now ("Sending the OTP...")
  String? _error;

  static const _steps = [
    'Upload the tender paper',
    'Upload your technical bid',
    'Get your score and fixes',
  ];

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

  Future<void> _send() async {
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
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _continue() async {
    if (_sentTo == null) {
      setState(() => _error = 'Tap Send OTP first, then enter the code you get.');
      return;
    }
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

  // ----------------------------------------------------------------- pieces

  InputDecoration _decoration(String hint, {Widget? suffix}) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c, width: w),
    );
    return InputDecoration(
      hintText: tr(hint),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(BidLight.border),
      enabledBorder: border(BidLight.border),
      disabledBorder: border(BidLight.border),
      focusedBorder: border(BidLight.blue, 2),
      errorBorder: border(BidLight.error),
      focusedErrorBorder: border(BidLight.error, 2),
    );
  }

  static const _fieldStyle = TextStyle(fontSize: 16, color: BidLight.ink);

  Widget _modeToggle() {
    Widget tab(String text, bool email) {
      final on = _emailMode == email;
      return Expanded(
        child: GestureDetector(
          onTap: _busy != null ? null : () => _setMode(email),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? BidLight.blue : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: TrText(
              text,
              style: TextStyle(
                color: on ? Colors.white : BidLight.text,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: BidLight.chip,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [tab('Mobile OTP', false), tab('Email', true)]),
    );
  }

  Widget _errorText() => _error == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 10),
          child: TrText(
            _error!,
            key: const ValueKey('signin-error'),
            style: const TextStyle(
              color: BidLight.error,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        );

  Widget _cta(String text, VoidCallback onTap, Key key) {
    final busy = _busy != null;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        key: key,
        style: FilledButton.styleFrom(
          backgroundColor: BidLight.blue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: BidLight.blue,
          disabledForegroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(child: TrText(_busy!)),
                ],
              )
            : TrText(
                text,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
      ),
    );
  }

  Widget _stepsRow() => Row(
    children: [
      for (var i = 0; i < _steps.length; i++)
        Expanded(
          child: Column(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: BidLight.chip,
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(
                    color: BidLight.blue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              TrText(
                _steps[i],
                textAlign: TextAlign.center,
                style: const TextStyle(color: BidLight.ink, fontSize: 12),
              ),
            ],
          ),
        ),
    ],
  );

  // ------------------------------------------------------------ mobile form

  List<Widget> _mobileForm() {
    final busy = _busy != null;
    return [
      Row(
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('mobile'),
              controller: _phone,
              enabled: !busy,
              keyboardType: TextInputType.phone,
              style: _fieldStyle,
              decoration: _decoration('+91 98765 43210'),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            key: const ValueKey('send-otp'),
            onPressed: busy ? null : _send,
            style: OutlinedButton.styleFrom(
              foregroundColor: BidLight.blue,
              minimumSize: const Size(0, 48),
              side: const BorderSide(color: BidLight.blue, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: TrText(
              _sentTo == null ? 'Send OTP' : 'Resend OTP',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
        ],
      ),
      if (_sentTo != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: TrText(
            'OTP sent to {sentTo}',
            args: {'sentTo': _sentTo},
            style: const TextStyle(color: BidLight.text, fontSize: 13),
          ),
        ),
      const SizedBox(height: 10),
      TextField(
        key: const ValueKey('otp'),
        controller: _otp,
        enabled: !busy,
        keyboardType: TextInputType.number,
        maxLength: 6,
        style: _fieldStyle,
        decoration: _decoration('6-digit code').copyWith(counterText: ''),
      ),
      if (_sentTo != null && _returning)
        const Padding(
          padding: EdgeInsets.only(top: 10),
          child: TrText(
            'Welcome back. This number already has an account - just enter the OTP.',
            key: ValueKey('welcome-back'),
            style: TextStyle(color: BidLight.text, fontSize: 13),
          ),
        )
      else ...[
        const SizedBox(height: 10),
        TextField(
          key: const ValueKey('company'),
          controller: _company,
          enabled: !busy,
          textCapitalization: TextCapitalization.words,
          style: _fieldStyle,
          decoration: _decoration('Company name (as on your GST certificate)'),
        ),
      ],
      _errorText(),
      const SizedBox(height: 12),
      _cta('Continue', _continue, const ValueKey('signin-continue')),
    ];
  }

  // ------------------------------------------------------------- email form

  List<Widget> _emailForm() {
    final busy = _busy != null;
    return [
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
            const SizedBox(height: 10),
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
                    color: BidLight.text,
                  ),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              validator: (v) =>
                  (v == null || v.isEmpty) ? tr('Enter your password') : null,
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
            style: TextStyle(color: BidLight.blue, fontSize: 14),
          ),
        ),
      ),
      _errorText(),
      const SizedBox(height: 6),
      _cta('Log in', _emailLogin, const ValueKey('login-cta')),
    ];
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final busy = _busy != null;
    // On a short phone the whole page is drawn smaller (text and gaps), so it fits without scrolling.
    final media = MediaQuery.of(context);
    final room = media.size.height - media.padding.top - media.padding.bottom;
    final k = (room / 780.0).clamp(0.6, 1.0);
    return MediaQuery(
      data: media.copyWith(
        textScaler: TextScaler.linear(media.textScaler.scale(1) * k),
      ),
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [BidLight.top, BidLight.bottom],
            ),
          ),
          child: Stack(
            children: [
              SafeArea(
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Expanded(
                                  child: TrText(
                                    'Tender Mitra',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: BidLight.ink,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                LanguageToggle(),
                              ],
                            ),
                            SizedBox(height: 16 * k),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const TrText(
                                'FREE BID CHECK',
                                style: TextStyle(
                                  color: BidLight.blue,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            SizedBox(height: 12 * k),
                            const TrText(
                              'Check your bid before you submit.',
                              style: TextStyle(
                                color: BidLight.ink,
                                fontSize: 34,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 10 * k),
                            const TrText(
                              'Upload the tender and your bid. Get a score out of 10 and see what could get you rejected, in 5 minutes.',
                              style: TextStyle(
                                color: BidLight.text,
                                fontSize: 15,
                                height: 1.45,
                              ),
                            ),
                            SizedBox(height: 14 * k),
                            _stepsRow(),
                            SizedBox(height: 14 * k),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: BidLight.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _modeToggle(),
                                  const SizedBox(height: 12),
                                  ...(_emailMode ? _emailForm() : _mobileForm()),
                                ],
                              ),
                            ),
                            const Spacer(),
                            SizedBox(height: 8 * k),
                            Center(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  const TrText(
                                    'New user?',
                                    style: TextStyle(
                                      color: BidLight.text,
                                      fontSize: 15,
                                    ),
                                  ),
                                  TextButton(
                                    key: const ValueKey('landing-signup'),
                                    onPressed: busy ? null : widget.onSignUp,
                                    child: const TrText(
                                      'Register with company details',
                                      style: TextStyle(
                                        color: BidLight.blue,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // (28 Dec: the line is made smaller when it is wider than the screen - it
                            // overflowed by 249 px in the tests - and is unchanged where it fits)
                            const Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.lock_outline,
                                      size: 15,
                                      color: BidLight.text,
                                    ),
                                    SizedBox(width: 6),
                                    TrText(
                                      'Private. Files auto-delete after the check.',
                                      style: TextStyle(
                                        color: BidLight.text,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}