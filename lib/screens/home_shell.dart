// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';

// import '../services/auth_service.dart';
// import '../services/chat_controller.dart';
// import '../services/tenders_controller.dart';
// import 'ai_analysis_screen.dart';
// import 'activity_screen.dart';
// import 'comparisons_screen.dart';
// import 'dashboard_screen.dart';
// import 'reports_screen.dart';
// import 'saved_screen.dart';
// import 'settings_screen.dart';
// import 'tenders_screen.dart';
// import '../l10n/l10n.dart';
// import '../widgets/language_picker.dart';

// /// The signed-in app: bottom navigation mirroring the web app's sidebar.
// /// Each tab is a placeholder until its screen is built.
// class HomeShell extends StatefulWidget {
//   const HomeShell({super.key, required this.user, required this.auth});
//   final User user;
//   final AuthService auth;

//   @override
//   State<HomeShell> createState() => _HomeShellState();
// }

// class _HomeShellState extends State<HomeShell> {
//   int _index = 0;
//   late final TendersController _tenders = TendersController(widget.user.uid);

//   final _chat = ChatController();

//   @override
//   void dispose() {
//     _chat.dispose();
//     _tenders.dispose();
//     super.dispose();
//   }

//   static const _tabs = [
//     (Icons.home_outlined, Icons.home, 'Dashboard'),
//     (Icons.list_alt_outlined, Icons.list_alt, 'Tenders'),
//     (Icons.psychology_outlined, Icons.psychology, 'AI Analysis'),
//     (Icons.bookmark_border, Icons.bookmark, 'Saved'),
//     (Icons.settings_outlined, Icons.settings, 'Settings'),
//   ];

//   /// A Tender Agent quick action / question: queued for the AI Analysis chat, which opens.
//   void _ask(String question) => setState(() {
//     _tenders.pendingQuestion = question;
//     _index = 2;
//   });

//   void _openTenders(TenderFilter filter) => setState(() {
//     _tenders.requestedFilter = filter;
//     _index = 1;
//   });

//   /// Leaves a pushed screen (Comparisons, Agent Activity, Reports) and runs `then` on the tab bar.
//   void _backToTabs(BuildContext context, VoidCallback then) {
//     Navigator.of(context).popUntil((r) => r.isFirst);
//     then();
//   }

//   void _open(BuildContext context, String screen) {
//     final page = switch (screen) {
//       'comparisons' => ComparisonsScreen(
//         controller: _tenders,
//         onAsk: (q) => _backToTabs(context, () => _ask(q)),
//         onBrowse: () =>
//             _backToTabs(context, () => _openTenders(TenderFilter.all)),
//       ),
//       'activity' => ActivityScreen(
//         onAsk: (q) => _backToTabs(context, () => _ask(q)),
//       ),
//       _ => ReportsScreen(controller: _tenders),
//     };
//     Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
//   }

//   Widget _body(String title) => switch (_index) {
//     0 => DashboardScreen(
//       user: widget.user,
//       controller: _tenders,
//       onOpenTenders: _openTenders,
//       onOpenSaved: () => setState(() => _index = 3),
//       onAsk: _ask,
//     ),
//     1 => TendersScreen(controller: _tenders),
//     2 => AiAnalysisScreen(
//       key: const ValueKey('ai'),
//       user: widget.user,
//       auth: widget.auth,
//       chat: _chat,
//       tenders: _tenders,
//     ),
//     3 => SavedScreen(
//       controller: _tenders,
//       onBrowse: () => _openTenders(TenderFilter.all),
//       onAsk: _ask,
//     ),
//     4 => SettingsScreen(user: widget.user, auth: widget.auth),
//     _ => Center(child: TrText('$title screen - coming next.')),
//   };

//   @override
//   Widget build(BuildContext context) => ListenableBuilder(
//     listenable: _chat,
//     builder: (context, _) => _scaffold(context),
//   );

//   Widget _scaffold(BuildContext context) {
//     final title = _tabs[_index].$3;
//     // While the AI answers on the AI Analysis tab, the other tabs and menus are switched off, as on the website.
//     final locked = _index == 2 && _chat.running;
//     return Scaffold(
//       appBar: AppBar(
//         title: TrText(title),
//         actions: [
//           PopupMenuButton<String>(
//             tooltip: tr('More'),
//             enabled: !locked,
//             icon: const Icon(Icons.more_vert),
//             onSelected: (v) => _open(context, v),
//             itemBuilder: (_) => const [
//               PopupMenuItem(
//                 value: 'comparisons',
//                 child: ListTile(
//                   leading: Icon(Icons.compare_arrows),
//                   title: TrText('Comparisons'),
//                 ),
//               ),
//               PopupMenuItem(
//                 value: 'activity',
//                 child: ListTile(
//                   leading: Icon(Icons.monitor_heart_outlined),
//                   title: TrText('Agent & Tender Activity'),
//                 ),
//               ),
//               PopupMenuItem(
//                 value: 'reports',
//                 child: ListTile(
//                   leading: Icon(Icons.bar_chart),
//                   title: TrText('Reports'),
//                 ),
//               ),
//             ],
//           ),
//           IconButton(
//             key: const ValueKey('language-button'),
//             tooltip: tr('Language'),
//             icon: const Icon(Icons.translate),
//             onPressed: () => showLanguageSheet(context),
//           ),
//           IconButton(
//             tooltip: tr('Log out'),
//             icon: const Icon(Icons.logout),
//             onPressed: locked ? null : widget.auth.signOut,
//           ),
//         ],
//       ),
//       body: _body(title),
//       bottomNavigationBar: NavigationBar(
//         selectedIndex: _index,
//         onDestinationSelected: (i) => setState(() => _index = i),
//         destinations: [
//           for (final t in _tabs)
//             NavigationDestination(
//               enabled: !locked,
//               icon: Icon(t.$1),
//               selectedIcon: Icon(t.$2),
//               label: tr(t.$3),
//             ),
//         ],
//       ),
//     );
//   }
// }

// import 'dart:math' as math;

// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';

// import '../services/auth_service.dart';
// import '../services/chat_controller.dart';
// import '../services/tenders_controller.dart';
// import 'ai_analysis_screen.dart';
// import 'activity_screen.dart';
// import 'comparisons_screen.dart';
// import 'dashboard_screen.dart';
// import 'reports_screen.dart';
// import 'saved_screen.dart';
// import 'settings_screen.dart';
// import 'tenders_screen.dart';
// import '../l10n/l10n.dart';
// import '../widgets/language_picker.dart';

// /// The signed-in app: bottom navigation mirroring the web app's sidebar.
// /// Each tab is a placeholder until its screen is built.
// class HomeShell extends StatefulWidget {
//   const HomeShell({super.key, required this.user, required this.auth});
//   final User user;
//   final AuthService auth;

//   @override
//   State<HomeShell> createState() => _HomeShellState();
// }

// class _HomeShellState extends State<HomeShell> {
//   int _index = 0;
//   late final TendersController _tenders = TendersController(widget.user.uid);

//   final _chat = ChatController();

//   @override
//   void dispose() {
//     _chat.dispose();
//     _tenders.dispose();
//     super.dispose();
//   }

//   static const _tabs = [
//     (Icons.home_outlined, Icons.home, 'Dashboard'),
//     (Icons.list_alt_outlined, Icons.list_alt, 'Tenders'),
//     (Icons.psychology_outlined, Icons.psychology, 'AI Analysis'),
//     (Icons.bookmark_border, Icons.bookmark, 'Saved'),
//     (Icons.settings_outlined, Icons.settings, 'Settings'),
//   ];

//   /// A Tender Agent quick action / question: queued for the AI Analysis chat, which opens.
//   void _ask(String question) => setState(() {
//     _tenders.pendingQuestion = question;
//     _index = 2;
//   });

//   void _openTenders(TenderFilter filter) => setState(() {
//     _tenders.requestedFilter = filter;
//     _index = 1;
//   });

//   /// Leaves a pushed screen (Comparisons, Agent Activity, Reports) and runs `then` on the tab bar.
//   void _backToTabs(BuildContext context, VoidCallback then) {
//     Navigator.of(context).popUntil((r) => r.isFirst);
//     then();
//   }

//   void _open(BuildContext context, String screen) {
//     final page = switch (screen) {
//       'comparisons' => ComparisonsScreen(
//         controller: _tenders,
//         onAsk: (q) => _backToTabs(context, () => _ask(q)),
//         onBrowse: () =>
//             _backToTabs(context, () => _openTenders(TenderFilter.all)),
//       ),
//       'activity' => ActivityScreen(
//         onAsk: (q) => _backToTabs(context, () => _ask(q)),
//       ),
//       _ => ReportsScreen(controller: _tenders),
//     };
//     Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
//   }

//   Widget _body(String title) => switch (_index) {
//     0 => DashboardScreen(
//       user: widget.user,
//       controller: _tenders,
//       onOpenTenders: _openTenders,
//       onOpenSaved: () => setState(() => _index = 3),
//       onAsk: _ask,
//     ),
//     1 => TendersScreen(controller: _tenders),
//     2 => AiAnalysisScreen(
//       key: const ValueKey('ai'),
//       user: widget.user,
//       auth: widget.auth,
//       chat: _chat,
//       tenders: _tenders,
//     ),
//     3 => SavedScreen(
//       controller: _tenders,
//       onBrowse: () => _openTenders(TenderFilter.all),
//       onAsk: _ask,
//     ),
//     4 => SettingsScreen(user: widget.user, auth: widget.auth),
//     _ => Center(child: TrText('$title screen - coming next.')),
//   };

//   @override
//   Widget build(BuildContext context) => ListenableBuilder(
//     listenable: _chat,
//     builder: (context, _) => _scaffold(context),
//   );

//   Widget _scaffold(BuildContext context) {
//     final title = _tabs[_index].$3;
//     // While the AI answers on the AI Analysis tab, the other tabs and menus are switched off, as on the website.
//     final locked = _index == 2 && _chat.running;
//     return Scaffold(
//       appBar: _SkyAppBar(
//         title: TrText(title),
//         actions: [
//           PopupMenuButton<String>(
//             tooltip: tr('More'),
//             enabled: !locked,
//             icon: const Icon(Icons.more_vert),
//             onSelected: (v) => _open(context, v),
//             itemBuilder: (_) => const [
//               PopupMenuItem(
//                 value: 'comparisons',
//                 child: ListTile(
//                   leading: Icon(Icons.compare_arrows),
//                   title: TrText('Comparisons'),
//                 ),
//               ),
//               PopupMenuItem(
//                 value: 'activity',
//                 child: ListTile(
//                   leading: Icon(Icons.monitor_heart_outlined),
//                   title: TrText('Agent & Tender Activity'),
//                 ),
//               ),
//               PopupMenuItem(
//                 value: 'reports',
//                 child: ListTile(
//                   leading: Icon(Icons.bar_chart),
//                   title: TrText('Reports'),
//                 ),
//               ),
//             ],
//           ),
//           IconButton(
//             key: const ValueKey('language-button'),
//             tooltip: tr('Language'),
//             icon: const Icon(Icons.translate),
//             onPressed: () => showLanguageSheet(context),
//           ),
//           IconButton(
//             tooltip: tr('Log out'),
//             icon: const Icon(Icons.logout),
//             onPressed: locked ? null : widget.auth.signOut,
//           ),
//         ],
//       ),
//       body: _body(title),
//       bottomNavigationBar: NavigationBar(
//         selectedIndex: _index,
//         onDestinationSelected: (i) => setState(() => _index = i),
//         destinations: [
//           for (final t in _tabs)
//             NavigationDestination(
//               enabled: !locked,
//               icon: Icon(t.$1),
//               selectedIcon: Icon(t.$2),
//               label: tr(t.$3),
//             ),
//         ],
//       ),
//     );
//   }
// }

// // ---------------------------------------------------------------------------
// // The app bar: light-blue gradient with slow moving bubbles.
// // ---------------------------------------------------------------------------

// class _SkyAppBar extends StatelessWidget implements PreferredSizeWidget {
//   const _SkyAppBar({this.title, this.actions});

//   final Widget? title;
//   final List<Widget>? actions;

//   static const _ink = Color(0xFF0F1B3D);
//   static const _top = Color(0xFFF2F8FF);
//   static const _bottom = Color(0xFFB9D6F4);

//   @override
//   Size get preferredSize => const Size.fromHeight(kToolbarHeight);

//   @override
//   Widget build(BuildContext context) {
//     return AppBar(
//       title: title,
//       actions: actions,
//       backgroundColor: Colors.transparent,
//       foregroundColor: _ink,
//       elevation: 0,
//       scrolledUnderElevation: 0,
//       surfaceTintColor: Colors.transparent,
//       iconTheme: const IconThemeData(color: _ink),
//       actionsIconTheme: const IconThemeData(color: _ink),
//       titleTextStyle: const TextStyle(
//         color: _ink,
//         fontSize: 22,
//         fontWeight: FontWeight.w800,
//       ),
//       systemOverlayStyle: SystemUiOverlayStyle.dark, // dark status bar icons on the light bar
//       flexibleSpace: const Stack(
//         fit: StackFit.expand,
//         children: [
//           DecoratedBox(
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topCenter,
//                 end: Alignment.bottomCenter,
//                 colors: [_top, _bottom],
//               ),
//             ),
//           ),
//           _AppBarBubbles(),
//         ],
//       ),
//     );
//   }
// }

// class _AppBarBubbles extends StatefulWidget {
//   const _AppBarBubbles();

//   @override
//   State<_AppBarBubbles> createState() => _AppBarBubblesState();
// }

// class _Bub {
//   const _Bub(this.x, this.radius, this.speed, this.phase, this.sway);
//   final double x, radius, phase, sway;
//   final int speed;
// }

// class _AppBarBubblesState extends State<_AppBarBubbles>
//     with SingleTickerProviderStateMixin {
//   late final AnimationController _c = AnimationController(
//     vsync: this,
//     duration: const Duration(seconds: 14),
//   );
//   late final List<_Bub> _bubbles = () {
//     final r = math.Random(21);
//     return [
//       for (var i = 0; i < 10; i++)
//         _Bub(
//           r.nextDouble(),
//           6 + r.nextDouble() * 16,
//           1 + r.nextInt(2),
//           r.nextDouble(),
//           2 + r.nextDouble() * 5,
//         ),
//     ];
//   }();

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     // Still bubbles when animations are switched off in the phone settings.
//     if (MediaQuery.disableAnimationsOf(context)) {
//       _c.stop();
//     } else if (!_c.isAnimating) {
//       _c.repeat();
//     }
//   }

//   @override
//   void dispose() {
//     _c.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) => RepaintBoundary(
//     child: IgnorePointer(
//       child: CustomPaint(
//         painter: _BubblePainter(_c, _bubbles),
//         size: Size.infinite,
//       ),
//     ),
//   );
// }

// class _BubblePainter extends CustomPainter {
//   _BubblePainter(this.anim, this.bubbles) : super(repaint: anim);
//   final Animation<double> anim;
//   final List<_Bub> bubbles;

//   @override
//   void paint(Canvas canvas, Size size) {
//     final t = anim.value;
//     final fill = Paint()..color = Colors.white.withValues(alpha: 0.32);
//     final edge = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeWidth = 1.2
//       ..color = Colors.white.withValues(alpha: 0.75);
//     final dot = Paint()..color = Colors.white.withValues(alpha: 0.9);
//     for (final b in bubbles) {
//       final p = (t * b.speed + b.phase) % 1.0;
//       final cy = size.height + b.radius - p * (size.height + 2 * b.radius);
//       final cx = size.width * b.x +
//           math.sin((t * b.speed + b.phase) * 2 * math.pi) * b.sway;
//       final c = Offset(cx, cy);
//       canvas.drawCircle(c, b.radius, fill);
//       canvas.drawCircle(c, b.radius, edge);
//       canvas.drawCircle(
//         c.translate(-b.radius * 0.3, -b.radius * 0.35),
//         b.radius * 0.12,
//         dot,
//       );
//     }
//   }

//   @override
//   bool shouldRepaint(covariant _BubblePainter old) => false;
// }
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/tender.dart';
import '../services/auth_service.dart';
import '../services/chat_controller.dart';
import '../services/company_service.dart';
import '../services/tenders_controller.dart';
import 'ai_analysis_screen.dart';
import 'activity_screen.dart';
import 'bid_check_screen.dart';
import 'comparisons_screen.dart';
import 'dashboard_screen.dart';
import 'reports_screen.dart';
import 'saved_screen.dart';
import 'settings_screen.dart';
import 'tenders_screen.dart';
import '../l10n/l10n.dart';
import '../widgets/ai_busy.dart';
import '../widgets/closing_bell.dart';
import '../widgets/confirm_logout.dart';
import '../widgets/sky_app_bar.dart';
import '../widgets/tender_agent_panel.dart';

/// The signed-in app: bottom navigation mirroring the web app's sidebar.
/// Each tab is a placeholder until its screen is built.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.user, required this.auth});
  final User user;
  final AuthService auth;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  late final TendersController _tenders = TendersController(widget.user.uid);

  final _chat = ChatController();

  /// The company's mobile number, for the "Log out?" question (it names the account: email and number). Read once;
  /// '' until it has come, or when it cannot be read - the question then shows the email alone.
  String _phone = '';

  Future<void> _loadPhone() async {
    try {
      final company = await CompanyService().load(widget.user.uid);
      if (mounted) setState(() => _phone = '${company['phone'] ?? ''}'.trim());
    } catch (_) {
      // (not known: nothing is shown for it)
    }
  }

  @override
  void initState() {
    super.initState();
    // The bell needs the tender feed, whichever tab is open first (the tabs share this one load).
    if (_tenders.feed == null) _tenders.load();
    _loadPhone();
    _chat.addListener(_watchAi);
  }

  // The AI works on the server, so the app is not switched off while it does (30 Dec): the user can open any page.
  // What is kept here is only what the "AI Analysis" tab shows on its icon (widgets/ai_busy.dart).
  bool _aiWasRunning = false;

  /// The AI finished while the user was on another page: its answer has not been looked at yet.
  bool _aiUnread = false;

  void _watchAi() {
    _aiUnread = answerWaits(
      wasRunning: _aiWasRunning,
      running: _chat.running,
      onAiTab: _index == _aiTab,
      unread: _aiUnread,
    );
    _aiWasRunning = _chat.running;
  }

  void _goTo(int i) => setState(() {
    _index = i;
    if (i == _aiTab) _aiUnread = false;
  });

  /// The AI is busy: said on the page the user is on. "View" opens the AI Analysis page.
  void _sayBusy() => showAiBusy(context, () {
    Navigator.of(context).popUntil((r) => r.isFirst);
    _goTo(_aiTab);
  });

  @override
  void dispose() {
    _chat.removeListener(_watchAi);
    _chat.dispose();
    _tenders.dispose();
    super.dispose();
  }

  static const _tabs = [
    (Icons.home_outlined, Icons.home, 'Dashboard'),
    (Icons.list_alt_outlined, Icons.list_alt, 'Tenders'),
    (Icons.fact_check_outlined, Icons.fact_check, 'Bid Check'),
    (Icons.psychology_outlined, Icons.psychology, 'AI Analysis'),
    (Icons.bookmark_border, Icons.bookmark, 'Saved'),
  ];

  // Tab positions (Settings is no longer a tab: it is in the ⋮ menu).
  static const _tendersTab = 1;
  static const _aiTab = 3;
  static const _savedTab = 4;

  /// A Tender Agent quick action / question: queued for the AI Analysis chat, which opens.
  /// One AI job at a time: while the AI works, a new question is not sent - the user is told so, where they are.
  void _ask(String question) {
    if (_chat.running) return _sayBusy();
    setState(() {
      _tenders.pendingQuestion = question;
      _index = _aiTab;
      _aiUnread = false;
    });
  }

  /// "Want to bid on this tender?" on the Dashboard: the tender is put into the AI Analysis chat (no AI is used),
  /// ticked, and that page opens - what is needed, and the bid buttons.
  Future<void> _bidOn(Tender t) async {
    if (_chat.running) {
      _sayBusy();
      return;
    }
    final err = await _chat.pick(t.id);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: TrText(err), backgroundColor: Colors.red.shade700),
      );
      return;
    }
    _goTo(_aiTab);
  }

  /// From a pushed screen (Comparisons, Agent Activity): the screen stays open when the AI is busy.
  void _askFrom(BuildContext context, String question) {
    if (_chat.running) return _sayBusy();
    _backToTabs(context, () => _ask(question));
  }

  void _openTenders(TenderFilter filter) => setState(() {
    _tenders.requestedFilter = filter;
    _index = _tendersTab;
  });

  /// Leaves a pushed screen (Comparisons, Agent Activity, Reports) and runs `then` on the tab bar.
  void _backToTabs(BuildContext context, VoidCallback then) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    then();
  }

  void _open(BuildContext context, String screen) {
    final page = switch (screen) {
      'settings' => _SettingsPage(user: widget.user, auth: widget.auth),
      'comparisons' => ComparisonsScreen(
        controller: _tenders,
        onAsk: (q) => _askFrom(context, q),
        onBrowse: () =>
            _backToTabs(context, () => _openTenders(TenderFilter.all)),
      ),
      'activity' => ActivityScreen(
        onAsk: (q) => _askFrom(context, q),
      ),
      _ => ReportsScreen(controller: _tenders),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Widget _body(String title) => switch (_index) {
    0 => DashboardScreen(
      user: widget.user,
      controller: _tenders,
      onOpenTenders: _openTenders,
      onOpenSaved: () => _goTo(_savedTab),
      onAsk: _ask,
      onBid: _bidOn,
    ),
    1 => TendersScreen(controller: _tenders),
    2 => BidCheckScreen(
      key: const ValueKey('bid-check'),
      embedded: true,
      onSignOut: widget.auth.signOut,
    ),
    3 => AiAnalysisScreen(
      key: const ValueKey('ai'),
      user: widget.user,
      auth: widget.auth,
      chat: _chat,
      tenders: _tenders,
    ),
    4 => SavedScreen(
      controller: _tenders,
      onBrowse: () => _openTenders(TenderFilter.all),
      onAsk: _ask,
    ),
    _ => Center(child: TrText('$title screen - coming next.')),
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _chat,
    builder: (context, _) => _scaffold(context),
  );

  Widget _scaffold(BuildContext context) {
    final title = _tabs[_index].$3;
    // (the tabs, the bell and the menus stay open while the AI works: it works on the server. 30 Dec)
    final mark = aiMark(
      running: _chat.running,
      unread: _aiUnread,
      onAiTab: _index == _aiTab,
    );
    return Scaffold(
      appBar: SkyAppBar(
        title: TrText(title),
        actions: [
          ClosingBell(
            listenable: _tenders,
            tenders: () => _tenders.feed?.tenders,
            loading: () => _tenders.loading,
            error: () => _tenders.error,
            onRetry: _tenders.load,
            // A tender picked in the bell: analysed in the AI Analysis chat, like its "Analyze" button.
            // (while the AI works it is not sent: the user is told so on the page they are on)
            onOpen: (t) =>
                _ask(quickQuestion(quickActions['Analyze Eligibility']!, t)),
            onSeeAll: () => _openTenders(TenderFilter.closing),
          ),
          PopupMenuButton<String>(
            tooltip: tr('More'),
            icon: const Icon(Icons.more_vert),
            onSelected: (v) => _open(context, v),
            color: const Color(0xFFE3EFFC), // light blue menu
            surfaceTintColor: Colors.transparent,
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFBCD6F3)),
            ),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  iconColor: Color(0xFF2563EB),
                  textColor: Color(0xFF0F1B3D),
                  leading: Icon(Icons.settings_outlined),
                  title: TrText('Settings'),
                ),
              ),
              PopupMenuItem(
                value: 'comparisons',
                child: ListTile(
                  iconColor: Color(0xFF2563EB),
                  textColor: Color(0xFF0F1B3D),
                  leading: Icon(Icons.compare_arrows),
                  title: TrText('Comparisons'),
                ),
              ),
              PopupMenuItem(
                value: 'activity',
                child: ListTile(
                  iconColor: Color(0xFF2563EB),
                  textColor: Color(0xFF0F1B3D),
                  leading: Icon(Icons.monitor_heart_outlined),
                  title: TrText('Agent & Tender Activity'),
                ),
              ),
              PopupMenuItem(
                value: 'reports',
                child: ListTile(
                  iconColor: Color(0xFF2563EB),
                  textColor: Color(0xFF0F1B3D),
                  leading: Icon(Icons.bar_chart),
                  title: TrText('Reports'),
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: tr('Log out'),
            icon: const Icon(Icons.logout),
            onPressed: () => confirmLogout(
              context,
              widget.auth.signOut,
              account: widget.user.email ?? widget.user.phoneNumber,
              phone: _phone,
            ),
          ),
        ],
      ),
      body: _body(title),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: [
          for (final (i, t) in _tabs.indexed)
            NavigationDestination(
              icon: AiTabIcon(icon: t.$1, mark: i == _aiTab ? mark : AiMark.none),
              selectedIcon: AiTabIcon(icon: t.$2, mark: i == _aiTab ? mark : AiMark.none),
              label: tr(t.$3),
            ),
        ],
      ),
    );
  }
}

/// Settings, opened from the ⋮ menu. If the user logs out from it, it closes so the sign-in page shows.
class _SettingsPage extends StatefulWidget {
  const _SettingsPage({required this.user, required this.auth});
  final User user;
  final AuthService auth;

  @override
  State<_SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<_SettingsPage> {
  StreamSubscription<User?>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.auth.userChanges.listen((u) {
      if (u == null && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const SkyAppBar(title: TrText('Settings')),
    body: SettingsScreen(user: widget.user, auth: widget.auth),
  );
}
