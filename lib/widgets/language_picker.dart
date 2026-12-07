// import 'package:flutter/material.dart';

// import '../l10n/l10n.dart';
// import '../theme.dart';

// const _accent = Color(0xFFF4A65A);

// /// The very first screen: "Select your language". It is shown once, before anything else,
// /// so people choose English or Hindi and the whole app then speaks that language.
// ///
// /// Both languages are written out in full here (not through `tr`) because nothing is chosen yet.
// class LanguageSelectScreen extends StatelessWidget {
//   const LanguageSelectScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppColors.navy,
//       body: SafeArea(
//         child: Center(
//           child: SingleChildScrollView(
//             padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
//             child: ConstrainedBox(
//               constraints: const BoxConstraints(maxWidth: 440),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 crossAxisAlignment: CrossAxisAlignment.stretch,
//                 children: [
//                   const Icon(Icons.translate, size: 48, color: _accent),
//                   const SizedBox(height: 16),
//                   const Text(
//                     'Tender Mitra',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 30,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ),
//                   const SizedBox(height: 28),
//                   const Text(
//                     'Select your language',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 22,
//                       fontWeight: FontWeight.w700,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   const Text(
//                     'अपनी भाषा चुनें',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 22,
//                       fontWeight: FontWeight.w700,
//                     ),
//                   ),
//                   const SizedBox(height: 28),
//                   const _LanguageOption(
//                     lang: AppLang.en,
//                     mark: 'A',
//                     hint: 'Use the app in English',
//                   ),
//                   const SizedBox(height: 14),
//                   const _LanguageOption(
//                     lang: AppLang.hi,
//                     mark: 'अ',
//                     hint: 'ऐप हिन्दी में इस्तेमाल करें',
//                   ),
//                   const SizedBox(height: 28),
//                   const Text(
//                     'You can change this any time.\nआप इसे कभी भी बदल सकते हैं।',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       color: Color(0xFFB8C2E0),
//                       fontSize: 13,
//                       height: 1.5,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

// class _LanguageOption extends StatelessWidget {
//   const _LanguageOption({
//     required this.lang,
//     required this.mark,
//     required this.hint,
//   });

//   final AppLang lang;
//   final String mark;
//   final String hint;

//   @override
//   Widget build(BuildContext context) {
//     return Material(
//       color: Colors.white,
//       borderRadius: BorderRadius.circular(18),
//       child: InkWell(
//         key: ValueKey('language-${lang.code}'),
//         borderRadius: BorderRadius.circular(18),
//         onTap: () => Lang.set(lang),
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
//           child: Row(
//             children: [
//               CircleAvatar(
//                 radius: 24,
//                 backgroundColor: AppColors.navy,
//                 child: Text(
//                   mark,
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontSize: 22,
//                     fontWeight: FontWeight.w700,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 16),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       lang.nativeName,
//                       style: const TextStyle(
//                         color: AppColors.ink,
//                         fontSize: 22,
//                         fontWeight: FontWeight.w800,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       hint,
//                       style: const TextStyle(
//                         color: Colors.black54,
//                         fontSize: 14,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const Icon(Icons.arrow_forward_ios, size: 18),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// /// A small "EN | हिं" switch for the top of the sign-in screens. [onDark] is for dark backgrounds.
// class LanguageToggle extends StatelessWidget {
//   const LanguageToggle({super.key, this.onDark = true});

//   final bool onDark;

//   @override
//   Widget build(BuildContext context) {
//     final line = onDark ? Colors.white54 : Colors.black38;
//     return ValueListenableBuilder<AppLang?>(
//       valueListenable: Lang.notifier,
//       builder: (context, chosen, child) {
//         final current = chosen ?? AppLang.en;
//         return Container(
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(20),
//             border: Border.all(color: line),
//           ),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               for (final l in AppLang.values)
//                 _segment(l, selected: l == current, onDark: onDark),
//             ],
//           ),
//         );
//       },
//     );
//   }

//   Widget _segment(AppLang l, {required bool selected, required bool onDark}) {
//     final fill = selected ? (onDark ? _accent : AppColors.blue) : null;
//     final ink = selected
//         ? (onDark ? AppColors.navy : Colors.white)
//         : (onDark ? Colors.white70 : Colors.black87);
//     return InkWell(
//       key: ValueKey('toggle-${l.code}'),
//       borderRadius: BorderRadius.circular(20),
//       onTap: () => Lang.set(l),
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//         decoration: BoxDecoration(
//           color: fill,
//           borderRadius: BorderRadius.circular(20),
//         ),
//         child: Text(
//           l == AppLang.en ? 'EN' : 'हिं',
//           style: TextStyle(
//             color: ink,
//             fontSize: 13,
//             fontWeight: FontWeight.w700,
//           ),
//         ),
//       ),
//     );
//   }
// }

// /// The "Language" card in Settings.
// class LanguageCard extends StatelessWidget {
//   const LanguageCard({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Card(
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: const [
//                 Icon(Icons.translate, size: 20),
//                 SizedBox(width: 8),
//                 TrText(
//                   'Language',
//                   style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 4),
//             const TrText(
//               'Choose the language of the whole app.',
//               style: TextStyle(color: Colors.black54, fontSize: 13),
//             ),
//             const SizedBox(height: 12),
//             ValueListenableBuilder<AppLang?>(
//               valueListenable: Lang.notifier,
//               builder: (context, chosen, child) => SizedBox(
//                 width: double.infinity,
//                 child: SegmentedButton<AppLang>(
//                   showSelectedIcon: false,
//                   segments: [
//                     for (final l in AppLang.values)
//                       ButtonSegment<AppLang>(
//                         value: l,
//                         label: Text(l.nativeName),
//                       ),
//                   ],
//                   selected: {chosen ?? AppLang.en},
//                   onSelectionChanged: (s) => Lang.set(s.first),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// /// A bottom sheet to switch language from anywhere inside the app.
// Future<void> showLanguageSheet(BuildContext context) {
//   return showModalBottomSheet<void>(
//     context: context,
//     showDragHandle: true,
//     builder: (sheetContext) => SafeArea(
//       child: ValueListenableBuilder<AppLang?>(
//         valueListenable: Lang.notifier,
//         builder: (context, chosen, child) {
//           final current = chosen ?? AppLang.en;
//           return Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               const Padding(
//                 padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
//                 child: Align(
//                   alignment: Alignment.centerLeft,
//                   child: Text(
//                     'Language / भाषा',
//                     style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
//                   ),
//                 ),
//               ),
//               for (final l in AppLang.values)
//                 ListTile(
//                   key: ValueKey('sheet-${l.code}'),
//                   leading: Icon(
//                     l == current
//                         ? Icons.radio_button_checked
//                         : Icons.radio_button_unchecked,
//                     color: l == current ? AppColors.blue : null,
//                   ),
//                   title: Text(l.nativeName),
//                   onTap: () {
//                     Lang.set(l);
//                     Navigator.of(sheetContext).pop();
//                   },
//                 ),
//               const SizedBox(height: 8),
//             ],
//           );
//         },
//       ),
//     ),
//   );
// }
// import 'dart:math';

// import 'package:flutter/material.dart';

// import '../l10n/l10n.dart';
// import '../theme.dart';

// const _accent = Color(0xFFF4A65A);

// /// The very first screen: "Select your language". It is shown once, before anything else,
// /// so people choose English or Hindi and the whole app then speaks that language.
// ///
// /// Both languages are written out in full here (not through `tr`) because nothing is chosen yet.
// class LanguageSelectScreen extends StatelessWidget {
//   const LanguageSelectScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: BubbleBackground(
//         child: SafeArea(
//           child: Center(
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
//               child: ConstrainedBox(
//                 constraints: const BoxConstraints(maxWidth: 440),
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   crossAxisAlignment: CrossAxisAlignment.stretch,
//                   children: [
//                     const Text(
//                       'Tender Mitra',
//                       textAlign: TextAlign.center,
//                       style: TextStyle(
//                         color: AppColors.navy,
//                         fontSize: 30,
//                         fontWeight: FontWeight.w800,
//                       ),
//                     ),
//                     const SizedBox(height: 28),
//                     const Text(
//                       'Select your language',
//                       textAlign: TextAlign.center,
//                       style: TextStyle(
//                         color: AppColors.navy,
//                         fontSize: 20,
//                         fontWeight: FontWeight.w700,
//                       ),
//                     ),
//                     const SizedBox(height: 4),
//                     const Text(
//                       'अपनी भाषा चुनें',
//                       textAlign: TextAlign.center,
//                       style: TextStyle(
//                         color: AppColors.navy,
//                         fontSize: 20,
//                         fontWeight: FontWeight.w700,
//                       ),
//                     ),
//                     const SizedBox(height: 28),
//                     const _LanguageOption(
//                       lang: AppLang.en,
//                       mark: 'A',
//                       hint: 'Use the app in English',
//                     ),
//                     const SizedBox(height: 14),
//                     const _LanguageOption(
//                       lang: AppLang.hi,
//                       mark: 'अ',
//                       hint: 'ऐप हिन्दी में इस्तेमाल करें',
//                     ),
//                     const SizedBox(height: 28),
//                     Text(
//                       'You can change this any time.\nआप इसे कभी भी बदल सकते हैं।',
//                       textAlign: TextAlign.center,
//                       style: TextStyle(
//                         color: AppColors.navy.withValues(alpha: 0.6),
//                         fontSize: 13,
//                         height: 1.5,
//                       ),
//                     ),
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

// class _LanguageOption extends StatelessWidget {
//   const _LanguageOption({
//     required this.lang,
//     required this.mark,
//     required this.hint,
//   });

//   final AppLang lang;
//   final String mark;
//   final String hint;

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(18),
//         boxShadow: [
//           BoxShadow(
//             color: AppColors.blue.withValues(alpha: 0.14),
//             blurRadius: 18,
//             offset: const Offset(0, 6),
//           ),
//         ],
//       ),
//       child: Material(
//         color: Colors.white.withValues(alpha: 0.94),
//         borderRadius: BorderRadius.circular(18),
//         child: InkWell(
//           key: ValueKey('language-${lang.code}'),
//           borderRadius: BorderRadius.circular(18),
//           onTap: () => Lang.set(lang),
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(18),
//               border: Border.all(color: const Color(0xFFBBD9F5)),
//             ),
//             child: Row(
//               children: [
//                 CircleAvatar(
//                   radius: 24,
//                   backgroundColor: const Color(0xFFE3F1FD),
//                   child: Text(
//                     mark,
//                     style: const TextStyle(
//                       color: AppColors.blue,
//                       fontSize: 22,
//                       fontWeight: FontWeight.w700,
//                     ),
//                   ),
//                 ),
//                 const SizedBox(width: 16),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         lang.nativeName,
//                         style: const TextStyle(
//                           color: AppColors.ink,
//                           fontSize: 22,
//                           fontWeight: FontWeight.w800,
//                         ),
//                       ),
//                       const SizedBox(height: 2),
//                       Text(
//                         hint,
//                         style: const TextStyle(
//                           color: Colors.black54,
//                           fontSize: 14,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const Icon(
//                   Icons.arrow_forward_ios,
//                   size: 18,
//                   color: AppColors.blue,
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

// /// Soft light-blue gradient with slowly rising bubbles.
// /// Wrap any screen's body in this to get the same look.
// class BubbleBackground extends StatefulWidget {
//   const BubbleBackground({super.key, required this.child});

//   final Widget child;

//   @override
//   State<BubbleBackground> createState() => _BubbleBackgroundState();
// }

// class _BubbleBackgroundState extends State<BubbleBackground>
//     with SingleTickerProviderStateMixin {
//   late final AnimationController _controller = AnimationController(
//     vsync: this,
//     duration: const Duration(seconds: 60),
//   )..repeat();

//   late final List<_Bubble> _bubbles = () {
//     final r = Random(11);
//     return List.generate(
//       18,
//       (i) => _Bubble(
//         x: r.nextDouble(),
//         radius: 10 + r.nextDouble() * 38,
//         loops: 1 + r.nextInt(3), // whole numbers, so the loop is seamless
//         phase: r.nextDouble(),
//         sway: 6 + r.nextDouble() * 18,
//         tinted: i.isOdd,
//       ),
//     );
//   }();

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       decoration: const BoxDecoration(
//         gradient: LinearGradient(
//           begin: Alignment.topCenter,
//           end: Alignment.bottomCenter,
//           colors: [Color(0xFFF0F8FF), Color(0xFFD6EBFB), Color(0xFFBFDDF6)],
//         ),
//       ),
//       child: Stack(
//         fit: StackFit.expand,
//         children: [
//           RepaintBoundary(
//             child: CustomPaint(
//               painter: _BubblePainter(_controller, _bubbles),
//             ),
//           ),
//           widget.child,
//         ],
//       ),
//     );
//   }
// }

// class _Bubble {
//   const _Bubble({
//     required this.x,
//     required this.radius,
//     required this.loops,
//     required this.phase,
//     required this.sway,
//     required this.tinted,
//   });

//   final double x, radius, phase, sway;
//   final int loops;
//   final bool tinted;
// }

// class _BubblePainter extends CustomPainter {
//   _BubblePainter(this.animation, this.bubbles) : super(repaint: animation);

//   final Animation<double> animation;
//   final List<_Bubble> bubbles;

//   @override
//   void paint(Canvas canvas, Size size) {
//     final t = animation.value;
//     for (final b in bubbles) {
//       final p = (t * b.loops + b.phase) % 1.0;
//       final y = size.height + b.radius - p * (size.height + 2 * b.radius);
//       final x = b.x * size.width + sin(p * 2 * pi * 2) * b.sway;
//       final c = Offset(x, y);

//       // Body of the bubble.
//       canvas.drawCircle(
//         c,
//         b.radius,
//         Paint()
//           ..color = (b.tinted ? const Color(0xFF8EC5F5) : Colors.white)
//               .withValues(alpha: 0.30),
//       );
//       // Thin rim.
//       canvas.drawCircle(
//         c,
//         b.radius,
//         Paint()
//           ..style = PaintingStyle.stroke
//           ..strokeWidth = 1.5
//           ..color = Colors.white.withValues(alpha: 0.7),
//       );
//       // Small shine spot.
//       canvas.drawCircle(
//         c + Offset(-b.radius * 0.35, -b.radius * 0.35),
//         b.radius * 0.18,
//         Paint()..color = Colors.white.withValues(alpha: 0.8),
//       );
//     }
//   }

//   @override
//   bool shouldRepaint(covariant _BubblePainter old) => false;
// }

// /// A small "EN | हिं" switch for the top of the sign-in screens. [onDark] is for dark backgrounds.
// class LanguageToggle extends StatelessWidget {
//   const LanguageToggle({super.key, this.onDark = true});

//   final bool onDark;

//   @override
//   Widget build(BuildContext context) {
//     final line = onDark ? Colors.white54 : Colors.black38;
//     return ValueListenableBuilder<AppLang?>(
//       valueListenable: Lang.notifier,
//       builder: (context, chosen, child) {
//         final current = chosen ?? AppLang.en;
//         return Container(
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(20),
//             border: Border.all(color: line),
//           ),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               for (final l in AppLang.values)
//                 _segment(l, selected: l == current, onDark: onDark),
//             ],
//           ),
//         );
//       },
//     );
//   }

//   Widget _segment(AppLang l, {required bool selected, required bool onDark}) {
//     final fill = selected ? (onDark ? _accent : AppColors.blue) : null;
//     final ink = selected
//         ? (onDark ? AppColors.navy : Colors.white)
//         : (onDark ? Colors.white70 : Colors.black87);
//     return InkWell(
//       key: ValueKey('toggle-${l.code}'),
//       borderRadius: BorderRadius.circular(20),
//       onTap: () => Lang.set(l),
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//         decoration: BoxDecoration(
//           color: fill,
//           borderRadius: BorderRadius.circular(20),
//         ),
//         child: Text(
//           l == AppLang.en ? 'EN' : 'हिं',
//           style: TextStyle(
//             color: ink,
//             fontSize: 13,
//             fontWeight: FontWeight.w700,
//           ),
//         ),
//       ),
//     );
//   }
// }

// /// The "Language" card in Settings.
// class LanguageCard extends StatelessWidget {
//   const LanguageCard({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Card(
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: const [
//                 Icon(Icons.translate, size: 20),
//                 SizedBox(width: 8),
//                 TrText(
//                   'Language',
//                   style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 4),
//             const TrText(
//               'Choose the language of the whole app.',
//               style: TextStyle(color: Colors.black54, fontSize: 13),
//             ),
//             const SizedBox(height: 12),
//             ValueListenableBuilder<AppLang?>(
//               valueListenable: Lang.notifier,
//               builder: (context, chosen, child) => SizedBox(
//                 width: double.infinity,
//                 child: SegmentedButton<AppLang>(
//                   showSelectedIcon: false,
//                   segments: [
//                     for (final l in AppLang.values)
//                       ButtonSegment<AppLang>(
//                         value: l,
//                         label: Text(l.nativeName),
//                       ),
//                   ],
//                   selected: {chosen ?? AppLang.en},
//                   onSelectionChanged: (s) => Lang.set(s.first),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// /// A bottom sheet to switch language from anywhere inside the app.
// Future<void> showLanguageSheet(BuildContext context) {
//   return showModalBottomSheet<void>(
//     context: context,
//     showDragHandle: true,
//     builder: (sheetContext) => SafeArea(
//       child: ValueListenableBuilder<AppLang?>(
//         valueListenable: Lang.notifier,
//         builder: (context, chosen, child) {
//           final current = chosen ?? AppLang.en;
//           return Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               const Padding(
//                 padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
//                 child: Align(
//                   alignment: Alignment.centerLeft,
//                   child: Text(
//                     'Language / भाषा',
//                     style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
//                   ),
//                 ),
//               ),
//               for (final l in AppLang.values)
//                 ListTile(
//                   key: ValueKey('sheet-${l.code}'),
//                   leading: Icon(
//                     l == current
//                         ? Icons.radio_button_checked
//                         : Icons.radio_button_unchecked,
//                     color: l == current ? AppColors.blue : null,
//                   ),
//                   title: Text(l.nativeName),
//                   onTap: () {
//                     Lang.set(l);
//                     Navigator.of(sheetContext).pop();
//                   },
//                 ),
//               const SizedBox(height: 8),
//             ],
//           );
//         },
//       ),
//     ),
//   );
// }
// import 'package:flutter/material.dart';

// import '../l10n/l10n.dart';
// import '../theme.dart';

// const _accent = Color(0xFFF4A65A);

// /// The very first screen: "Select your language". It is shown once, before anything else,
// /// so people choose English or Hindi and the whole app then speaks that language.
// ///
// /// Both languages are written out in full here (not through `tr`) because nothing is chosen yet.
// class LanguageSelectScreen extends StatelessWidget {
//   const LanguageSelectScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: AppColors.navy,
//       body: SafeArea(
//         child: Center(
//           child: SingleChildScrollView(
//             padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
//             child: ConstrainedBox(
//               constraints: const BoxConstraints(maxWidth: 440),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 crossAxisAlignment: CrossAxisAlignment.stretch,
//                 children: [
//                   const Icon(Icons.translate, size: 48, color: _accent),
//                   const SizedBox(height: 16),
//                   const Text(
//                     'Tender Mitra',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 30,
//                       fontWeight: FontWeight.w800,
//                     ),
//                   ),
//                   const SizedBox(height: 28),
//                   const Text(
//                     'Select your language',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 22,
//                       fontWeight: FontWeight.w700,
//                     ),
//                   ),
//                   const SizedBox(height: 4),
//                   const Text(
//                     'अपनी भाषा चुनें',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 22,
//                       fontWeight: FontWeight.w700,
//                     ),
//                   ),
//                   const SizedBox(height: 28),
//                   const _LanguageOption(
//                     lang: AppLang.en,
//                     mark: 'A',
//                     hint: 'Use the app in English',
//                   ),
//                   const SizedBox(height: 14),
//                   const _LanguageOption(
//                     lang: AppLang.hi,
//                     mark: 'अ',
//                     hint: 'ऐप हिन्दी में इस्तेमाल करें',
//                   ),
//                   const SizedBox(height: 28),
//                   const Text(
//                     'You can change this any time.\nआप इसे कभी भी बदल सकते हैं।',
//                     textAlign: TextAlign.center,
//                     style: TextStyle(
//                       color: Color(0xFFB8C2E0),
//                       fontSize: 13,
//                       height: 1.5,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

// class _LanguageOption extends StatelessWidget {
//   const _LanguageOption({
//     required this.lang,
//     required this.mark,
//     required this.hint,
//   });

//   final AppLang lang;
//   final String mark;
//   final String hint;

//   @override
//   Widget build(BuildContext context) {
//     return Material(
//       color: Colors.white,
//       borderRadius: BorderRadius.circular(18),
//       child: InkWell(
//         key: ValueKey('language-${lang.code}'),
//         borderRadius: BorderRadius.circular(18),
//         onTap: () => Lang.set(lang),
//         child: Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
//           child: Row(
//             children: [
//               CircleAvatar(
//                 radius: 24,
//                 backgroundColor: AppColors.navy,
//                 child: Text(
//                   mark,
//                   style: const TextStyle(
//                     color: Colors.white,
//                     fontSize: 22,
//                     fontWeight: FontWeight.w700,
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 16),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       lang.nativeName,
//                       style: const TextStyle(
//                         color: AppColors.ink,
//                         fontSize: 22,
//                         fontWeight: FontWeight.w800,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       hint,
//                       style: const TextStyle(
//                         color: Colors.black54,
//                         fontSize: 14,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const Icon(Icons.arrow_forward_ios, size: 18),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// /// A small "EN | हिं" switch for the top of the sign-in screens. [onDark] is for dark backgrounds.
// class LanguageToggle extends StatelessWidget {
//   const LanguageToggle({super.key, this.onDark = true});

//   final bool onDark;

//   @override
//   Widget build(BuildContext context) {
//     final line = onDark ? Colors.white54 : Colors.black38;
//     return ValueListenableBuilder<AppLang?>(
//       valueListenable: Lang.notifier,
//       builder: (context, chosen, child) {
//         final current = chosen ?? AppLang.en;
//         return Container(
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(20),
//             border: Border.all(color: line),
//           ),
//           child: Row(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               for (final l in AppLang.values)
//                 _segment(l, selected: l == current, onDark: onDark),
//             ],
//           ),
//         );
//       },
//     );
//   }

//   Widget _segment(AppLang l, {required bool selected, required bool onDark}) {
//     final fill = selected ? (onDark ? _accent : AppColors.blue) : null;
//     final ink = selected
//         ? (onDark ? AppColors.navy : Colors.white)
//         : (onDark ? Colors.white70 : Colors.black87);
//     return InkWell(
//       key: ValueKey('toggle-${l.code}'),
//       borderRadius: BorderRadius.circular(20),
//       onTap: () => Lang.set(l),
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//         decoration: BoxDecoration(
//           color: fill,
//           borderRadius: BorderRadius.circular(20),
//         ),
//         child: Text(
//           l == AppLang.en ? 'EN' : 'हिं',
//           style: TextStyle(
//             color: ink,
//             fontSize: 13,
//             fontWeight: FontWeight.w700,
//           ),
//         ),
//       ),
//     );
//   }
// }

// /// The "Language" card in Settings.
// class LanguageCard extends StatelessWidget {
//   const LanguageCard({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Card(
//       child: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: const [
//                 Icon(Icons.translate, size: 20),
//                 SizedBox(width: 8),
//                 TrText(
//                   'Language',
//                   style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 4),
//             const TrText(
//               'Choose the language of the whole app.',
//               style: TextStyle(color: Colors.black54, fontSize: 13),
//             ),
//             const SizedBox(height: 12),
//             ValueListenableBuilder<AppLang?>(
//               valueListenable: Lang.notifier,
//               builder: (context, chosen, child) => SizedBox(
//                 width: double.infinity,
//                 child: SegmentedButton<AppLang>(
//                   showSelectedIcon: false,
//                   segments: [
//                     for (final l in AppLang.values)
//                       ButtonSegment<AppLang>(
//                         value: l,
//                         label: Text(l.nativeName),
//                       ),
//                   ],
//                   selected: {chosen ?? AppLang.en},
//                   onSelectionChanged: (s) => Lang.set(s.first),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// /// A bottom sheet to switch language from anywhere inside the app.
// Future<void> showLanguageSheet(BuildContext context) {
//   return showModalBottomSheet<void>(
//     context: context,
//     showDragHandle: true,
//     builder: (sheetContext) => SafeArea(
//       child: ValueListenableBuilder<AppLang?>(
//         valueListenable: Lang.notifier,
//         builder: (context, chosen, child) {
//           final current = chosen ?? AppLang.en;
//           return Column(
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               const Padding(
//                 padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
//                 child: Align(
//                   alignment: Alignment.centerLeft,
//                   child: Text(
//                     'Language / भाषा',
//                     style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
//                   ),
//                 ),
//               ),
//               for (final l in AppLang.values)
//                 ListTile(
//                   key: ValueKey('sheet-${l.code}'),
//                   leading: Icon(
//                     l == current
//                         ? Icons.radio_button_checked
//                         : Icons.radio_button_unchecked,
//                     color: l == current ? AppColors.blue : null,
//                   ),
//                   title: Text(l.nativeName),
//                   onTap: () {
//                     Lang.set(l);
//                     Navigator.of(sheetContext).pop();
//                   },
//                 ),
//               const SizedBox(height: 8),
//             ],
//           );
//         },
//       ),
//     ),
//   );
// }
import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme.dart';

const _accent = Color(0xFFF4A65A);

/// The very first screen: "Select your language". It is shown once, before anything else,
/// so people choose English or Hindi and the whole app then speaks that language.
///
/// Both languages are written out in full here (not through `tr`) because nothing is chosen yet.
class LanguageSelectScreen extends StatelessWidget {
  const LanguageSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BubbleBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Tender Mitra',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Select your language',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'अपनी भाषा चुनें',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.navy,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 28),
                    const _LanguageOption(
                      lang: AppLang.en,
                      mark: 'A',
                      hint: 'Use the app in English',
                    ),
                    const SizedBox(height: 14),
                    const _LanguageOption(
                      lang: AppLang.hi,
                      mark: 'अ',
                      hint: 'ऐप हिन्दी में इस्तेमाल करें',
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'You can change this any time.\nआप इसे कभी भी बदल सकते हैं।',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.navy.withValues(alpha: 0.6),
                        fontSize: 13,
                        height: 1.5,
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

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.lang,
    required this.mark,
    required this.hint,
  });

  final AppLang lang;
  final String mark;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.blue.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          key: ValueKey('language-${lang.code}'),
          borderRadius: BorderRadius.circular(18),
          onTap: () => Lang.set(lang),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFBBD9F5)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: const Color(0xFFE3F1FD),
                  child: Text(
                    mark,
                    style: const TextStyle(
                      color: AppColors.blue,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.nativeName,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hint,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 18,
                  color: AppColors.blue,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft light-blue gradient with slowly rising bubbles.
/// Wrap any screen's body in this to get the same look.
class BubbleBackground extends StatelessWidget {
  const BubbleBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF0F8FF), Color(0xFFD6EBFB), Color(0xFFBFDDF6)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const BubbleLayer(),
          child,
        ],
      ),
    );
  }
}

/// Only the slowly rising bubbles (no background colour), for screens that
/// already paint their own gradient.
class BubbleLayer extends StatefulWidget {
  const BubbleLayer({super.key});

  @override
  State<BubbleLayer> createState() => _BubbleLayerState();
}

class _BubbleLayerState extends State<BubbleLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();

  late final List<_Bubble> _bubbles = () {
    final r = Random(11);
    return List.generate(
      18,
      (i) => _Bubble(
        x: r.nextDouble(),
        radius: 10 + r.nextDouble() * 38,
        loops: 1 + r.nextInt(3), // whole numbers, so the loop is seamless
        phase: r.nextDouble(),
        sway: 6 + r.nextDouble() * 18,
        tinted: i.isOdd,
      ),
    );
  }();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _BubblePainter(_controller, _bubbles),
        ),
      ),
    );
  }
}

class _Bubble {
  const _Bubble({
    required this.x,
    required this.radius,
    required this.loops,
    required this.phase,
    required this.sway,
    required this.tinted,
  });

  final double x, radius, phase, sway;
  final int loops;
  final bool tinted;
}

class _BubblePainter extends CustomPainter {
  _BubblePainter(this.animation, this.bubbles) : super(repaint: animation);

  final Animation<double> animation;
  final List<_Bubble> bubbles;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    for (final b in bubbles) {
      final p = (t * b.loops + b.phase) % 1.0;
      final y = size.height + b.radius - p * (size.height + 2 * b.radius);
      final x = b.x * size.width + sin(p * 2 * pi * 2) * b.sway;
      final c = Offset(x, y);

      // Body of the bubble.
      canvas.drawCircle(
        c,
        b.radius,
        Paint()
          ..color = (b.tinted ? const Color(0xFF8EC5F5) : Colors.white)
              .withValues(alpha: 0.30),
      );
      // Thin rim.
      canvas.drawCircle(
        c,
        b.radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white.withValues(alpha: 0.7),
      );
      // Small shine spot.
      canvas.drawCircle(
        c + Offset(-b.radius * 0.35, -b.radius * 0.35),
        b.radius * 0.18,
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BubblePainter old) => false;
}

/// A small "EN | हिं" switch for the top of the sign-in screens. [onDark] is for dark backgrounds.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key, this.onDark = true});

  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final line = onDark ? Colors.white54 : Colors.black38;
    return ValueListenableBuilder<AppLang?>(
      valueListenable: Lang.notifier,
      builder: (context, chosen, child) {
        final current = chosen ?? AppLang.en;
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final l in AppLang.values)
                _segment(l, selected: l == current, onDark: onDark),
            ],
          ),
        );
      },
    );
  }

  Widget _segment(AppLang l, {required bool selected, required bool onDark}) {
    final fill = selected ? (onDark ? _accent : AppColors.blue) : null;
    final ink = selected
        ? (onDark ? AppColors.navy : Colors.white)
        : (onDark ? Colors.white70 : Colors.black87);
    return InkWell(
      key: ValueKey('toggle-${l.code}'),
      borderRadius: BorderRadius.circular(20),
      onTap: () => Lang.set(l),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          l == AppLang.en ? 'EN' : 'हिं',
          style: TextStyle(
            color: ink,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// The "Language" card in Settings.
class LanguageCard extends StatelessWidget {
  const LanguageCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.translate, size: 20),
                SizedBox(width: 8),
                TrText(
                  'Language',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const TrText(
              'Choose the language of the whole app.',
              style: TextStyle(color: Colors.black54, fontSize: 13),
            ),
            const SizedBox(height: 12),
            ValueListenableBuilder<AppLang?>(
              valueListenable: Lang.notifier,
              builder: (context, chosen, child) => SizedBox(
                width: double.infinity,
                child: SegmentedButton<AppLang>(
                  showSelectedIcon: false,
                  segments: [
                    for (final l in AppLang.values)
                      ButtonSegment<AppLang>(
                        value: l,
                        label: Text(l.nativeName),
                      ),
                  ],
                  selected: {chosen ?? AppLang.en},
                  onSelectionChanged: (s) => Lang.set(s.first),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A bottom sheet to switch language from anywhere inside the app.
Future<void> showLanguageSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: ValueListenableBuilder<AppLang?>(
        valueListenable: Lang.notifier,
        builder: (context, chosen, child) {
          final current = chosen ?? AppLang.en;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Language / भाषा',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              for (final l in AppLang.values)
                ListTile(
                  key: ValueKey('sheet-${l.code}'),
                  leading: Icon(
                    l == current
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: l == current ? AppColors.blue : null,
                  ),
                  title: Text(l.nativeName),
                  onTap: () {
                    Lang.set(l);
                    Navigator.of(sheetContext).pop();
                  },
                ),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    ),
  );
}