// import 'package:firebase_auth/firebase_auth.dart';
// import 'dart:ui' show FontFeature;

// import 'package:flutter/material.dart';

// import '../l10n/l10n.dart';
// import '../models/tender.dart';
// import '../models/tender_filters.dart';
// import '../services/company_service.dart';
// import '../services/tenders_controller.dart';
// import '../theme.dart';
// import '../widgets/filter_card.dart';
// import '../widgets/tender_agent_panel.dart';
// import '../widgets/tender_card.dart';

// const _pageSize = 5; // same as the website

// /// Overview: greeting, the counts, search & filter, the tenders list with pages, and the Tender Agent panel.
// class DashboardScreen extends StatefulWidget {
//   const DashboardScreen({
//     super.key,
//     required this.user,
//     required this.controller,
//     required this.onOpenTenders,
//     required this.onOpenSaved,
//     required this.onAsk,
//   });
//   final User user;
//   final TendersController controller;

//   /// Open the Tenders tab, filtered.
//   final void Function(TenderFilter filter) onOpenTenders;

//   /// Open the Saved tab (the Saved tile).
//   final VoidCallback onOpenSaved;

//   /// Send a question to the AI Analysis chat.
//   final void Function(String question) onAsk;

//   @override
//   State<DashboardScreen> createState() => _DashboardScreenState();
// }

// class _DashboardScreenState extends State<DashboardScreen> {
//   late final Future<Map<String, dynamic>> _company = CompanyService()
//       .load(widget.user.uid)
//       .catchError((_) => <String, dynamic>{});
//   final _panelKey = GlobalKey();
//   final _tableKey = GlobalKey();

//   TenderFilters _filters = const TenderFilters();
//   TenderTab _tab = TenderTab.all;
//   TenderSort _sort = TenderSort.deadlineEarliest;
//   int _page = 1;
//   String? _selectedId;

//   @override
//   void initState() {
//     super.initState();
//     if (widget.controller.feed == null) widget.controller.load();
//   }

//   String _firstName(Map<String, dynamic> company) {
//     final person = '${company['contact_person'] ?? ''}'.trim();
//     final name = person.isNotEmpty
//         ? person
//         : (widget.user.email ?? '').split('@').first;
//     final first = name.split(RegExp(r'\s+')).first;
//     return first.isEmpty
//         ? ''
//         : first[0].toUpperCase() + first.substring(1).toLowerCase();
//   }

//   String _part() {
//     final h = DateTime.now().hour;
//     return h < 12
//         ? 'morning'
//         : h < 17
//         ? 'afternoon'
//         : 'evening';
//   }

//   void _scrollTo(GlobalKey key) {
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       final ctx = key.currentContext;
//       if (ctx != null) {
//         Scrollable.ensureVisible(
//           ctx,
//           duration: const Duration(milliseconds: 350),
//           curve: Curves.easeOut,
//         );
//       }
//     });
//   }

//   void _setTab(TenderTab tab) {
//     setState(() {
//       _tab = tab;
//       _page = 1;
//     });
//     _scrollTo(_tableKey);
//   }

//   Future<void> _toggleSaved(Tender t) async {
//     final error = await widget.controller.toggleSaved(t);
//     if (error != null && mounted) {
//       ScaffoldMessenger.of(context)
//           .showSnackBar(SnackBar(content: TrText(error)));
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final c = widget.controller;
//     return ListenableBuilder(
//       listenable: c,
//       builder: (context, _) {
//         final feed = c.feed;
//         if (feed == null) {
//           if (c.error != null) {
//             return Center(
//               child: Padding(
//                 padding: const EdgeInsets.all(24),
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     TrText(c.error!, textAlign: TextAlign.center),
//                     const SizedBox(height: 12),
//                     FilledButton(
//                       onPressed: c.load,
//                       child: const TrText('Try again'),
//                     ),
//                   ],
//                 ),
//               ),
//             );
//           }
//           return const Center(child: CircularProgressIndicator());
//         }

//         final all = feed.tenders;
//         final text = Theme.of(context).textTheme;
//         final scheme = Theme.of(context).colorScheme;
//         final rows = bestMatchesFirst(
//           sortTenders(_filters.apply(all).where((t) => inTab(t, _tab)), _sort),
//           _filters.query,
//         );
//         final pages = rows.isEmpty ? 1 : (rows.length / _pageSize).ceil();
//         final page = _page.clamp(1, pages);
//         final start = (page - 1) * _pageSize;
//         final pageRows = rows.skip(start).take(_pageSize).toList();

//         // Until a card is tapped, the panel shows the best match, like the website.
//         final selected =
//             (_selectedId == null ? null : c.live(_selectedId!)) ??
//             (all.isEmpty
//                 ? null
//                 : all.reduce((a, b) => b.match > a.match ? b : a));

//         return RefreshIndicator(
//           onRefresh: c.load,
//           child: SingleChildScrollView(
//             physics: const AlwaysScrollableScrollPhysics(),
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.stretch,
//               children: [
//                 FutureBuilder<Map<String, dynamic>>(
//                   future: _company,
//                   builder: (context, snap) {
//                     final name = snap.hasData ? _firstName(snap.data!) : '';
//                     return TrText(
//                       'Good ${_part()}{name}',
//                       args: {'name': name.isEmpty ? '' : ', $name'},
//                       style: text.titleLarge?.copyWith(
//                         fontWeight: FontWeight.w600,
//                         letterSpacing: -0.3,
//                       ),
//                     );
//                   },
//                 ),
//                 const SizedBox(height: 2),
//                 TrText(
//                   'Your tender overview',
//                   style: text.bodyMedium?.copyWith(
//                     color: scheme.onSurfaceVariant,
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 GridView(
//                   shrinkWrap: true,
//                   physics: const NeverScrollableScrollPhysics(),
//                   gridDelegate:
//                       const SliverGridDelegateWithFixedCrossAxisCount(
//                         crossAxisCount: 3,
//                         mainAxisSpacing: 8,
//                         crossAxisSpacing: 8,
//                         mainAxisExtent: 80,
//                       ),
//                   children: [
//                     _StatTile(
//                       label: 'Total',
//                       value: feed.kpis['total'],
//                       onTap: () => _setTab(TenderTab.all),
//                     ),
//                     _StatTile(
//                       label: 'New',
//                       value: feed.kpis['new'],
//                       onTap: () => _setTab(TenderTab.newOnes),
//                     ),
//                     _StatTile(
//                       label: 'Closing soon',
//                       value: feed.kpis['closing'],
//                       onTap: () => _setTab(TenderTab.closing),
//                     ),
//                     _StatTile(
//                       label: 'High value',
//                       value: feed.kpis['high_value'],
//                       onTap: () => _setTab(TenderTab.highValue),
//                     ),
//                     _StatTile(
//                       label: 'High risk',
//                       value: feed.kpis['high_risk'],
//                       alert: true,
//                       onTap: () => widget.onOpenTenders(TenderFilter.highRisk),
//                     ),
//                     _StatTile(
//                       label: 'Saved',
//                       value: c.savedLoaded ? c.saved.length : null,
//                       onTap: widget.onOpenSaved,
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 16),
//                 FilterCard(
//                   tenders: all,
//                   filters: _filters,
//                   onChanged: (f) => setState(() {
//                     _filters = f;
//                     _page = 1;
//                   }),
//                 ),
//                 const SizedBox(height: 16),
//                 Row(
//                   key: _tableKey,
//                   children: [
//                     Expanded(
//                       child: TrText(
//                         'Latest Tenders',
//                         style: text.titleMedium?.copyWith(
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                     ),
//                     TrText('Sort by ', style: text.bodySmall),
//                     DropdownButton<TenderSort>(
//                       value: _sort,
//                       underline: const SizedBox.shrink(),
//                       items: [
//                         for (final s in TenderSort.values)
//                           DropdownMenuItem(
//                             value: s,
//                             child: TrText(sortLabels[s]!),
//                           ),
//                       ],
//                       onChanged: (s) => setState(() {
//                         _sort = s ?? _sort;
//                         _page = 1;
//                       }),
//                     ),
//                   ],
//                 ),
//                 SizedBox(
//                   height: 44,
//                   child: ListView(
//                     scrollDirection: Axis.horizontal,
//                     children: [
//                       for (final tab in TenderTab.values)
//                         Padding(
//                           padding: const EdgeInsets.only(right: 8),
//                           child: ChoiceChip(
//                             label: TrText(
//                               '{label} ({n})',
//                               args: {
//                                 'label': tr(
//                                   tab == TenderTab.all
//                                       ? 'All'
//                                       : (tabLabels[tab] ?? ''),
//                                 ),
//                                 'n':
//                                     switch (tab) {
//                                       TenderTab.all => feed.kpis['total'],
//                                       TenderTab.newOnes => feed.kpis['new'],
//                                       TenderTab.closing => feed.kpis['closing'],
//                                       TenderTab.highValue =>
//                                         feed.kpis['high_value'],
//                                     } ??
//                                     0,
//                               },
//                             ),
//                             selected: _tab == tab,
//                             onSelected: (_) => setState(() {
//                               _tab = tab;
//                               _page = 1;
//                             }),
//                           ),
//                         ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 if (pageRows.isEmpty)
//                   const Padding(
//                     padding: EdgeInsets.all(24),
//                     child: Center(
//                       child: TrText('No tenders match these filters.'),
//                     ),
//                   ),
//                 for (final t in pageRows)
//                   Padding(
//                     padding: const EdgeInsets.only(bottom: 8),
//                     child: TenderCard(
//                       tender: t,
//                       selected: selected?.id == t.id,
//                       saved: c.savedIds.contains(t.id),
//                       onSave: () => _toggleSaved(t),
//                       onTap: () {
//                         setState(() => _selectedId = t.id);
//                         _scrollTo(
//                           _panelKey,
//                         ); // Analyze: show it in the Tender Agent panel below
//                       },
//                     ),
//                   ),
//                 TrText(
//                   rows.isEmpty
//                       ? 'Showing 0 of 0 tenders'
//                       : tr('Showing {from} to {to} of {total} tenders', {
//                           'from': start + 1,
//                           'to': start + pageRows.length,
//                           'total': rows.length,
//                         }),
//                   style: text.bodySmall,
//                 ),
//                 const SizedBox(height: 8),
//                 _Pager(
//                   page: page,
//                   pages: pages,
//                   onPage: (p) {
//                     setState(() => _page = p);
//                     _scrollTo(_tableKey);
//                   },
//                 ),
//                 const SizedBox(height: 16),
//                 if (selected != null)
//                   KeyedSubtree(
//                     key: _panelKey,
//                     child: TenderAgentPanel(
//                       tender: selected,
//                       saved: c.savedIds.contains(selected.id),
//                       onSave: () => _toggleSaved(selected),
//                       onRefresh: c.load,
//                       onAsk: widget.onAsk,
//                     ),
//                   ),
//                 const SizedBox(height: 12),
//                 TrText(
//                   'Live from {source}. Match and risk are quick screening figures from your profile.',
//                   args: {'source': feed.source},
//                   style: text.bodySmall,
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// /// One count on the dashboard: small grey label, big number. Plain white, thin border.
// class _StatTile extends StatelessWidget {
//   const _StatTile({
//     required this.label,
//     required this.value,
//     this.alert = false,
//     this.onTap,
//   });
//   final String label;
//   final int? value;

//   /// Only "High risk" uses this: a small red dot.
//   final bool alert;
//   final VoidCallback? onTap;

//   static String _format(int n) => n.toString().replaceAllMapped(
//     RegExp(r'\B(?=(\d{3})+(?!\d))'),
//     (_) => ',',
//   );

//   @override
//   Widget build(BuildContext context) {
//     final text = Theme.of(context).textTheme;
//     return Material(
//       color: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//         side: const BorderSide(color: AppColors.line),
//       ),
//       clipBehavior: Clip.antiAlias,
//       child: InkWell(
//         onTap: onTap,
//         child: Padding(
//           padding: const EdgeInsets.all(12),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Row(
//                 children: [
//                   Expanded(
//                     child: TrText(
//                       label,
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: text.labelMedium?.copyWith(color: AppColors.muted),
//                     ),
//                   ),
//                   if (alert)
//                     const Icon(Icons.circle, size: 8, color: Color(0xFFD32F2F)),
//                 ],
//               ),
//               Text(
//                 value == null ? '–' : _format(value!),
//                 style: text.headlineSmall?.copyWith(
//                   color: AppColors.ink,
//                   fontWeight: FontWeight.w600,
//                   letterSpacing: -0.5,
//                   fontFeatures: const [FontFeature.tabularFigures()],
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// /// Page buttons like  ‹ 1 2 3 4 5 … 100 ›.
// class _Pager extends StatelessWidget {
//   const _Pager({required this.page, required this.pages, required this.onPage});
//   final int page;
//   final int pages;
//   final ValueChanged<int> onPage;

//   @override
//   Widget build(BuildContext context) {
//     Widget button(Widget child, VoidCallback? onTap, {bool active = false}) =>
//         SizedBox(
//           width: 40,
//           height: 40,
//           child: active
//               ? FilledButton(
//                   style: FilledButton.styleFrom(
//                     minimumSize: const Size(40, 40),
//                     padding: EdgeInsets.zero,
//                   ),
//                   onPressed: onTap,
//                   child: child,
//                 )
//               : OutlinedButton(
//                   style: OutlinedButton.styleFrom(
//                     minimumSize: const Size(40, 40),
//                     padding: EdgeInsets.zero,
//                   ),
//                   onPressed: onTap,
//                   child: child,
//                 ),
//         );
//     return Wrap(
//       spacing: 6,
//       runSpacing: 6,
//       alignment: WrapAlignment.center,
//       children: [
//         button(
//           const Icon(Icons.chevron_left),
//           page > 1 ? () => onPage(page - 1) : null,
//         ),
//         for (final p in pageWindow(page, pages))
//           p == null
//               ? button(const Text('…'), null)
//               : button(Text('$p'), () => onPage(p), active: p == page),
//         button(
//           const Icon(Icons.chevron_right),
//           page < pages ? () => onPage(page + 1) : null,
//         ),
//       ],
//     );
//   }
// }
// import 'package:firebase_auth/firebase_auth.dart';
// import 'dart:math' as math;
// import 'dart:ui' show FontFeature;

// import 'package:flutter/material.dart';

// import '../l10n/l10n.dart';
// import '../models/tender.dart';
// import '../models/tender_filters.dart';
// import '../services/company_service.dart';
// import '../services/tenders_controller.dart';
// import '../theme.dart';
// import '../widgets/filter_card.dart';
// import '../widgets/tender_agent_panel.dart';
// import '../widgets/tender_card.dart';

// const _pageSize = 5; // same as the website

// /// The light-blue look of the greeting block and the count cards.
// class _Sky {
//   static const top = Color(0xFFF2F8FF);
//   static const bottom = Color(0xFFB9D6F4);
//   static const border = Color(0xFFBCD6F3);
// }

// /// Overview: greeting, the counts, search & filter, the tenders list with pages, and the Tender Agent panel.
// class DashboardScreen extends StatefulWidget {
//   const DashboardScreen({
//     super.key,
//     required this.user,
//     required this.controller,
//     required this.onOpenTenders,
//     required this.onOpenSaved,
//     required this.onAsk,
//   });
//   final User user;
//   final TendersController controller;

//   /// Open the Tenders tab, filtered.
//   final void Function(TenderFilter filter) onOpenTenders;

//   /// Open the Saved tab (the Saved tile).
//   final VoidCallback onOpenSaved;

//   /// Send a question to the AI Analysis chat.
//   final void Function(String question) onAsk;

//   @override
//   State<DashboardScreen> createState() => _DashboardScreenState();
// }

// class _DashboardScreenState extends State<DashboardScreen> {
//   late final Future<Map<String, dynamic>> _company = CompanyService()
//       .load(widget.user.uid)
//       .catchError((_) => <String, dynamic>{});
//   final _panelKey = GlobalKey();
//   final _tableKey = GlobalKey();

//   TenderFilters _filters = const TenderFilters();
//   TenderTab _tab = TenderTab.all;
//   TenderSort _sort = TenderSort.deadlineEarliest;
//   int _page = 1;
//   String? _selectedId;

//   @override
//   void initState() {
//     super.initState();
//     if (widget.controller.feed == null) widget.controller.load();
//   }

//   String _firstName(Map<String, dynamic> company) {
//     final person = '${company['contact_person'] ?? ''}'.trim();
//     final name = person.isNotEmpty
//         ? person
//         : (widget.user.email ?? '').split('@').first;
//     final first = name.split(RegExp(r'\s+')).first;
//     return first.isEmpty
//         ? ''
//         : first[0].toUpperCase() + first.substring(1).toLowerCase();
//   }

//   String _part() {
//     final h = DateTime.now().hour;
//     return h < 12
//         ? 'morning'
//         : h < 17
//         ? 'afternoon'
//         : 'evening';
//   }

//   void _scrollTo(GlobalKey key) {
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       final ctx = key.currentContext;
//       if (ctx != null) {
//         Scrollable.ensureVisible(
//           ctx,
//           duration: const Duration(milliseconds: 350),
//           curve: Curves.easeOut,
//         );
//       }
//     });
//   }

//   void _setTab(TenderTab tab) {
//     setState(() {
//       _tab = tab;
//       _page = 1;
//     });
//     _scrollTo(_tableKey);
//   }

//   Future<void> _toggleSaved(Tender t) async {
//     final error = await widget.controller.toggleSaved(t);
//     if (error != null && mounted) {
//       ScaffoldMessenger.of(context)
//           .showSnackBar(SnackBar(content: TrText(error)));
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final c = widget.controller;
//     return ListenableBuilder(
//       listenable: c,
//       builder: (context, _) {
//         final feed = c.feed;
//         if (feed == null) {
//           if (c.error != null) {
//             return Center(
//               child: Padding(
//                 padding: const EdgeInsets.all(24),
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     TrText(c.error!, textAlign: TextAlign.center),
//                     const SizedBox(height: 12),
//                     FilledButton(
//                       onPressed: c.load,
//                       child: const TrText('Try again'),
//                     ),
//                   ],
//                 ),
//               ),
//             );
//           }
//           return const Center(child: CircularProgressIndicator());
//         }

//         final all = feed.tenders;
//         final text = Theme.of(context).textTheme;
//         final scheme = Theme.of(context).colorScheme;
//         final rows = bestMatchesFirst(
//           sortTenders(_filters.apply(all).where((t) => inTab(t, _tab)), _sort),
//           _filters.query,
//         );
//         final pages = rows.isEmpty ? 1 : (rows.length / _pageSize).ceil();
//         final page = _page.clamp(1, pages);
//         final start = (page - 1) * _pageSize;
//         final pageRows = rows.skip(start).take(_pageSize).toList();

//         // Until a card is tapped, the panel shows the best match, like the website.
//         final selected =
//             (_selectedId == null ? null : c.live(_selectedId!)) ??
//             (all.isEmpty
//                 ? null
//                 : all.reduce((a, b) => b.match > a.match ? b : a));

//         return RefreshIndicator(
//           onRefresh: c.load,
//           child: SingleChildScrollView(
//             physics: const AlwaysScrollableScrollPhysics(),
//             padding: const EdgeInsets.all(16),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.stretch,
//               children: [
//                 // The heading: light blue with slow moving bubbles.
//                 ClipRRect(
//                   borderRadius: BorderRadius.circular(20),
//                   child: DecoratedBox(
//                     decoration: BoxDecoration(
//                       gradient: const LinearGradient(
//                         begin: Alignment.topCenter,
//                         end: Alignment.bottomCenter,
//                         colors: [_Sky.top, _Sky.bottom],
//                       ),
//                       borderRadius: BorderRadius.circular(20),
//                       border: Border.all(color: _Sky.border),
//                     ),
//                     child: Stack(
//                       children: [
//                         const Positioned.fill(
//                           child: _Bubbles(
//                             count: 9,
//                             minRadius: 10,
//                             maxRadius: 34,
//                             seed: 7,
//                             duration: Duration(seconds: 18),
//                           ),
//                         ),
//                         Padding(
//                           padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               FutureBuilder<Map<String, dynamic>>(
//                                 future: _company,
//                                 builder: (context, snap) {
//                                   final name =
//                                       snap.hasData ? _firstName(snap.data!) : '';
//                                   return TrText(
//                                     'Good ${_part()}{name}',
//                                     args: {
//                                       'name': name.isEmpty ? '' : ', $name',
//                                     },
//                                     style: text.titleLarge?.copyWith(
//                                       fontWeight: FontWeight.w600,
//                                       letterSpacing: -0.3,
//                                     ),
//                                   );
//                                 },
//                               ),
//                               const SizedBox(height: 2),
//                               TrText(
//                                 'Your tender overview',
//                                 style: text.bodyMedium?.copyWith(
//                                   color: scheme.onSurfaceVariant,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 GridView(
//                   shrinkWrap: true,
//                   physics: const NeverScrollableScrollPhysics(),
//                   gridDelegate:
//                       const SliverGridDelegateWithFixedCrossAxisCount(
//                         crossAxisCount: 3,
//                         mainAxisSpacing: 8,
//                         crossAxisSpacing: 8,
//                         mainAxisExtent: 80,
//                       ),
//                   children: [
//                     _StatTile(
//                       label: 'Total',
//                       value: feed.kpis['total'],
//                       seed: 1,
//                       onTap: () => _setTab(TenderTab.all),
//                     ),
//                     _StatTile(
//                       label: 'New',
//                       value: feed.kpis['new'],
//                       seed: 2,
//                       onTap: () => _setTab(TenderTab.newOnes),
//                     ),
//                     _StatTile(
//                       label: 'Closing soon',
//                       value: feed.kpis['closing'],
//                       seed: 3,
//                       onTap: () => _setTab(TenderTab.closing),
//                     ),
//                     _StatTile(
//                       label: 'High value',
//                       value: feed.kpis['high_value'],
//                       seed: 4,
//                       onTap: () => _setTab(TenderTab.highValue),
//                     ),
//                     _StatTile(
//                       label: 'High risk',
//                       value: feed.kpis['high_risk'],
//                       alert: true,
//                       seed: 5,
//                       onTap: () => widget.onOpenTenders(TenderFilter.highRisk),
//                     ),
//                     _StatTile(
//                       label: 'Saved',
//                       value: c.savedLoaded ? c.saved.length : null,
//                       seed: 6,
//                       onTap: widget.onOpenSaved,
//                     ),
//                   ],
//                 ),
//                 const SizedBox(height: 16),
//                 FilterCard(
//                   tenders: all,
//                   filters: _filters,
//                   onChanged: (f) => setState(() {
//                     _filters = f;
//                     _page = 1;
//                   }),
//                 ),
//                 const SizedBox(height: 16),
//                 Row(
//                   key: _tableKey,
//                   children: [
//                     Expanded(
//                       child: TrText(
//                         'Latest Tenders',
//                         style: text.titleMedium?.copyWith(
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                     ),
//                     TrText('Sort by ', style: text.bodySmall),
//                     DropdownButton<TenderSort>(
//                       value: _sort,
//                       underline: const SizedBox.shrink(),
//                       items: [
//                         for (final s in TenderSort.values)
//                           DropdownMenuItem(
//                             value: s,
//                             child: TrText(sortLabels[s]!),
//                           ),
//                       ],
//                       onChanged: (s) => setState(() {
//                         _sort = s ?? _sort;
//                         _page = 1;
//                       }),
//                     ),
//                   ],
//                 ),
//                 SizedBox(
//                   height: 44,
//                   child: ListView(
//                     scrollDirection: Axis.horizontal,
//                     children: [
//                       for (final tab in TenderTab.values)
//                         Padding(
//                           padding: const EdgeInsets.only(right: 8),
//                           child: ChoiceChip(
//                             label: TrText(
//                               '{label} ({n})',
//                               args: {
//                                 'label': tr(
//                                   tab == TenderTab.all
//                                       ? 'All'
//                                       : (tabLabels[tab] ?? ''),
//                                 ),
//                                 'n':
//                                     switch (tab) {
//                                       TenderTab.all => feed.kpis['total'],
//                                       TenderTab.newOnes => feed.kpis['new'],
//                                       TenderTab.closing => feed.kpis['closing'],
//                                       TenderTab.highValue =>
//                                         feed.kpis['high_value'],
//                                     } ??
//                                     0,
//                               },
//                             ),
//                             selected: _tab == tab,
//                             onSelected: (_) => setState(() {
//                               _tab = tab;
//                               _page = 1;
//                             }),
//                           ),
//                         ),
//                     ],
//                   ),
//                 ),
//                 const SizedBox(height: 4),
//                 if (pageRows.isEmpty)
//                   const Padding(
//                     padding: EdgeInsets.all(24),
//                     child: Center(
//                       child: TrText('No tenders match these filters.'),
//                     ),
//                   ),
//                 for (final t in pageRows)
//                   Padding(
//                     padding: const EdgeInsets.only(bottom: 8),
//                     child: TenderCard(
//                       tender: t,
//                       selected: selected?.id == t.id,
//                       saved: c.savedIds.contains(t.id),
//                       onSave: () => _toggleSaved(t),
//                       onTap: () {
//                         setState(() => _selectedId = t.id);
//                         _scrollTo(
//                           _panelKey,
//                         ); // Analyze: show it in the Tender Agent panel below
//                       },
//                     ),
//                   ),
//                 TrText(
//                   rows.isEmpty
//                       ? 'Showing 0 of 0 tenders'
//                       : tr('Showing {from} to {to} of {total} tenders', {
//                           'from': start + 1,
//                           'to': start + pageRows.length,
//                           'total': rows.length,
//                         }),
//                   style: text.bodySmall,
//                 ),
//                 const SizedBox(height: 8),
//                 _Pager(
//                   page: page,
//                   pages: pages,
//                   onPage: (p) {
//                     setState(() => _page = p);
//                     _scrollTo(_tableKey);
//                   },
//                 ),
//                 const SizedBox(height: 16),
//                 if (selected != null)
//                   KeyedSubtree(
//                     key: _panelKey,
//                     child: TenderAgentPanel(
//                       tender: selected,
//                       saved: c.savedIds.contains(selected.id),
//                       onSave: () => _toggleSaved(selected),
//                       onRefresh: c.load,
//                       onAsk: widget.onAsk,
//                     ),
//                   ),
//                 const SizedBox(height: 12),
//                 TrText(
//                   'Live from {source}. Match and risk are quick screening figures from your profile.',
//                   args: {'source': feed.source},
//                   style: text.bodySmall,
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// /// One count on the dashboard: small grey label, big number. Light blue with small moving bubbles.
// class _StatTile extends StatelessWidget {
//   const _StatTile({
//     required this.label,
//     required this.value,
//     this.alert = false,
//     this.seed = 1,
//     this.onTap,
//   });
//   final String label;
//   final int? value;

//   /// Only "High risk" uses this: a small red dot.
//   final bool alert;

//   /// Makes the bubbles of each card different from the others.
//   final int seed;
//   final VoidCallback? onTap;

//   static String _format(int n) => n.toString().replaceAllMapped(
//     RegExp(r'\B(?=(\d{3})+(?!\d))'),
//     (_) => ',',
//   );

//   @override
//   Widget build(BuildContext context) {
//     final text = Theme.of(context).textTheme;
//     return Material(
//       color: Colors.white,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//         side: const BorderSide(color: _Sky.border),
//       ),
//       clipBehavior: Clip.antiAlias,
//       child: Stack(
//         children: [
//           // light blue fading up from the bottom, with the bubbles on it
//           const Positioned.fill(
//             child: DecoratedBox(
//               decoration: BoxDecoration(
//                 gradient: LinearGradient(
//                   begin: Alignment.topCenter,
//                   end: Alignment.bottomCenter,
//                   colors: [Colors.white, Color(0xFFDCEBFB)],
//                 ),
//               ),
//             ),
//           ),
//           Positioned.fill(
//             child: _Bubbles(
//               count: 5,
//               minRadius: 4,
//               maxRadius: 11,
//               seed: seed * 11,
//               duration: Duration(seconds: 9 + seed),
//             ),
//           ),
//           InkWell(
//             onTap: onTap,
//             child: Padding(
//               padding: const EdgeInsets.all(12),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Row(
//                     children: [
//                       Expanded(
//                         child: TrText(
//                           label,
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                           style: text.labelMedium?.copyWith(
//                             color: AppColors.muted,
//                           ),
//                         ),
//                       ),
//                       if (alert)
//                         const Icon(
//                           Icons.circle,
//                           size: 8,
//                           color: Color(0xFFD32F2F),
//                         ),
//                     ],
//                   ),
//                   Text(
//                     value == null ? '–' : _format(value!),
//                     style: text.headlineSmall?.copyWith(
//                       color: AppColors.ink,
//                       fontWeight: FontWeight.w600,
//                       letterSpacing: -0.5,
//                       fontFeatures: const [FontFeature.tabularFigures()],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// /// Soft bubbles that float slowly upwards and sway a little. Drawn behind the content; never takes a tap.
// class _Bubbles extends StatefulWidget {
//   const _Bubbles({
//     required this.count,
//     required this.minRadius,
//     required this.maxRadius,
//     required this.seed,
//     required this.duration,
//   });
//   final int count;
//   final double minRadius, maxRadius;
//   final int seed;

//   /// Time for one full loop of the slowest bubble.
//   final Duration duration;

//   @override
//   State<_Bubbles> createState() => _BubblesState();
// }

// class _Bubble {
//   const _Bubble(this.x, this.radius, this.speed, this.phase, this.sway);
//   final double x; // share of the width
//   final double radius;
//   final int speed; // whole number, so the loop has no jump
//   final double phase;
//   final double sway;
// }

// class _BubblesState extends State<_Bubbles>
//     with SingleTickerProviderStateMixin {
//   late final AnimationController _controller = AnimationController(
//     vsync: this,
//     duration: widget.duration,
//   );
//   late final List<_Bubble> _bubbles;

//   @override
//   void initState() {
//     super.initState();
//     final rnd = math.Random(widget.seed);
//     _bubbles = [
//       for (var i = 0; i < widget.count; i++)
//         _Bubble(
//           rnd.nextDouble(),
//           widget.minRadius +
//               rnd.nextDouble() * (widget.maxRadius - widget.minRadius),
//           1 + rnd.nextInt(2),
//           rnd.nextDouble(),
//           2 + rnd.nextDouble() * 6,
//         ),
//     ];
//   }

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     // People who switch animations off in the phone settings get still bubbles.
//     if (MediaQuery.disableAnimationsOf(context)) {
//       _controller.stop();
//     } else if (!_controller.isAnimating) {
//       _controller.repeat();
//     }
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return RepaintBoundary(
//       child: IgnorePointer(
//         child: CustomPaint(
//           painter: _BubblesPainter(_controller, _bubbles),
//           size: Size.infinite,
//         ),
//       ),
//     );
//   }
// }

// class _BubblesPainter extends CustomPainter {
//   _BubblesPainter(this.animation, this.bubbles) : super(repaint: animation);
//   final Animation<double> animation;
//   final List<_Bubble> bubbles;

//   @override
//   void paint(Canvas canvas, Size size) {
//     final t = animation.value;
//     final fill = Paint()..color = Colors.white.withValues(alpha: 0.32);
//     final edge = Paint()
//       ..style = PaintingStyle.stroke
//       ..strokeWidth = 1.2
//       ..color = Colors.white.withValues(alpha: 0.75);
//     final dot = Paint()..color = Colors.white.withValues(alpha: 0.9);
//     for (final b in bubbles) {
//       final p = (t * b.speed + b.phase) % 1.0;
//       final cy = size.height + b.radius - p * (size.height + 2 * b.radius);
//       final cx =
//           size.width * b.x +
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
//   bool shouldRepaint(covariant _BubblesPainter old) => false;
// }

// /// Page buttons like  ‹ 1 2 3 4 5 … 100 ›.
// class _Pager extends StatelessWidget {
//   const _Pager({required this.page, required this.pages, required this.onPage});
//   final int page;
//   final int pages;
//   final ValueChanged<int> onPage;

//   @override
//   Widget build(BuildContext context) {
//     Widget button(Widget child, VoidCallback? onTap, {bool active = false}) =>
//         SizedBox(
//           width: 40,
//           height: 40,
//           child: active
//               ? FilledButton(
//                   style: FilledButton.styleFrom(
//                     minimumSize: const Size(40, 40),
//                     padding: EdgeInsets.zero,
//                   ),
//                   onPressed: onTap,
//                   child: child,
//                 )
//               : OutlinedButton(
//                   style: OutlinedButton.styleFrom(
//                     minimumSize: const Size(40, 40),
//                     padding: EdgeInsets.zero,
//                   ),
//                   onPressed: onTap,
//                   child: child,
//                 ),
//         );
//     return Wrap(
//       spacing: 6,
//       runSpacing: 6,
//       alignment: WrapAlignment.center,
//       children: [
//         button(
//           const Icon(Icons.chevron_left),
//           page > 1 ? () => onPage(page - 1) : null,
//         ),
//         for (final p in pageWindow(page, pages))
//           p == null
//               ? button(const Text('…'), null)
//               : button(Text('$p'), () => onPage(p), active: p == page),
//         button(
//           const Icon(Icons.chevron_right),
//           page < pages ? () => onPage(page + 1) : null,
//         ),
//       ],
//     );
//   }
// } 
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/tender.dart';
import '../models/tender_filters.dart';
import '../services/company_service.dart';
import '../services/tenders_controller.dart';
import '../theme.dart';
import '../widgets/filter_card.dart';
import '../widgets/tender_agent_panel.dart';
import '../widgets/tender_card.dart';

const _pageSize = 5; // same as the website

/// The light-blue look of the greeting block and the count cards.
class _Sky {
  static const top = Color(0xFFF2F8FF);
  static const bottom = Color(0xFFB9D6F4);
  static const border = Color(0xFFBCD6F3);
}

/// Overview: greeting, the counts, search & filter, the tenders list with pages, and the Tender Agent panel.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.user,
    required this.controller,
    required this.onOpenTenders,
    required this.onOpenSaved,
    required this.onAsk,
  });
  final User user;
  final TendersController controller;

  /// Open the Tenders tab, filtered.
  final void Function(TenderFilter filter) onOpenTenders;

  /// Open the Saved tab (the Saved tile).
  final VoidCallback onOpenSaved;

  /// Send a question to the AI Analysis chat.
  final void Function(String question) onAsk;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final Future<Map<String, dynamic>> _company = CompanyService()
      .load(widget.user.uid)
      .catchError((_) => <String, dynamic>{});
  final _panelKey = GlobalKey();
  final _tableKey = GlobalKey();

  TenderFilters _filters = const TenderFilters();
  TenderTab _tab = TenderTab.all;
  TenderSort _sort = TenderSort.deadlineEarliest;
  int _page = 1;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    if (widget.controller.feed == null) widget.controller.load();
  }

  String _firstName(Map<String, dynamic> company) {
    final person = '${company['contact_person'] ?? ''}'.trim();
    final name = person.isNotEmpty
        ? person
        : (widget.user.email ?? '').split('@').first;
    final first = name.split(RegExp(r'\s+')).first;
    return first.isEmpty
        ? ''
        : first[0].toUpperCase() + first.substring(1).toLowerCase();
  }

  String _part() {
    final h = DateTime.now().hour;
    return h < 12
        ? 'morning'
        : h < 17
        ? 'afternoon'
        : 'evening';
  }

  void _scrollTo(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = key.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _setTab(TenderTab tab) {
    setState(() {
      _tab = tab;
      _page = 1;
    });
    _scrollTo(_tableKey);
  }

  Future<void> _toggleSaved(Tender t) async {
    final error = await widget.controller.toggleSaved(t);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: TrText(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final feed = c.feed;
        if (feed == null) {
          if (c.error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TrText(c.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: c.load,
                      child: const TrText('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }
          return const Center(child: CircularProgressIndicator());
        }

        final all = feed.tenders;
        final text = Theme.of(context).textTheme;
        final scheme = Theme.of(context).colorScheme;
        final rows = bestMatchesFirst(
          sortTenders(_filters.apply(all).where((t) => inTab(t, _tab)), _sort),
          _filters.query,
        );
        final pages = rows.isEmpty ? 1 : (rows.length / _pageSize).ceil();
        final page = _page.clamp(1, pages);
        final start = (page - 1) * _pageSize;
        final pageRows = rows.skip(start).take(_pageSize).toList();

        // Until a card is tapped, the panel shows the best match, like the website.
        final selected =
            (_selectedId == null ? null : c.live(_selectedId!)) ??
            (all.isEmpty
                ? null
                : all.reduce((a, b) => b.match > a.match ? b : a));

        return RefreshIndicator(
          onRefresh: c.load,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The heading: light blue.
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [_Sky.top, _Sky.bottom],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _Sky.border),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FutureBuilder<Map<String, dynamic>>(
                            future: _company,
                            builder: (context, snap) {
                              final name =
                                  snap.hasData ? _firstName(snap.data!) : '';
                              return TrText(
                                'Good ${_part()}{name}',
                                args: {
                                  'name': name.isEmpty ? '' : ', $name',
                                },
                                style: text.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.3,
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 2),
                          TrText(
                            'Your tender overview',
                            style: text.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        mainAxisExtent: 80,
                      ),
                  children: [
                    _StatTile(
                      label: 'Total',
                      value: feed.kpis['total'],
                      seed: 1,
                      onTap: () => _setTab(TenderTab.all),
                    ),
                    _StatTile(
                      label: 'New',
                      value: feed.kpis['new'],
                      seed: 2,
                      onTap: () => _setTab(TenderTab.newOnes),
                    ),
                    _StatTile(
                      label: 'Closing soon',
                      value: feed.kpis['closing'],
                      seed: 3,
                      onTap: () => _setTab(TenderTab.closing),
                    ),
                    _StatTile(
                      label: 'High value',
                      value: feed.kpis['high_value'],
                      seed: 4,
                      onTap: () => _setTab(TenderTab.highValue),
                    ),
                    _StatTile(
                      label: 'High risk',
                      value: feed.kpis['high_risk'],
                      alert: true,
                      seed: 5,
                      onTap: () => widget.onOpenTenders(TenderFilter.highRisk),
                    ),
                    _StatTile(
                      label: 'Saved',
                      value: c.savedLoaded ? c.saved.length : null,
                      seed: 6,
                      onTap: widget.onOpenSaved,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilterCard(
                  tenders: all,
                  filters: _filters,
                  onChanged: (f) => setState(() {
                    _filters = f;
                    _page = 1;
                  }),
                ),
                const SizedBox(height: 16),
                Row(
                  key: _tableKey,
                  children: [
                    Expanded(
                      child: TrText(
                        'Latest Tenders',
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TrText('Sort by ', style: text.bodySmall),
                    DropdownButton<TenderSort>(
                      value: _sort,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final s in TenderSort.values)
                          DropdownMenuItem(
                            value: s,
                            child: TrText(sortLabels[s]!),
                          ),
                      ],
                      onChanged: (s) => setState(() {
                        _sort = s ?? _sort;
                        _page = 1;
                      }),
                    ),
                  ],
                ),
                SizedBox(
                  height: 44,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final tab in TenderTab.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: TrText(
                              '{label} ({n})',
                              args: {
                                'label': tr(
                                  tab == TenderTab.all
                                      ? 'All'
                                      : (tabLabels[tab] ?? ''),
                                ),
                                'n':
                                    switch (tab) {
                                      TenderTab.all => feed.kpis['total'],
                                      TenderTab.newOnes => feed.kpis['new'],
                                      TenderTab.closing => feed.kpis['closing'],
                                      TenderTab.highValue =>
                                        feed.kpis['high_value'],
                                    } ??
                                    0,
                              },
                            ),
                            selected: _tab == tab,
                            onSelected: (_) => setState(() {
                              _tab = tab;
                              _page = 1;
                            }),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                if (pageRows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: TrText('No tenders match these filters.'),
                    ),
                  ),
                for (final t in pageRows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TenderCard(
                      tender: t,
                      selected: selected?.id == t.id,
                      saved: c.savedIds.contains(t.id),
                      onSave: () => _toggleSaved(t),
                      onTap: () {
                        setState(() => _selectedId = t.id);
                        _scrollTo(
                          _panelKey,
                        ); // Analyze: show it in the Tender Agent panel below
                      },
                    ),
                  ),
                TrText(
                  rows.isEmpty
                      ? 'Showing 0 of 0 tenders'
                      : tr('Showing {from} to {to} of {total} tenders', {
                          'from': start + 1,
                          'to': start + pageRows.length,
                          'total': rows.length,
                        }),
                  style: text.bodySmall,
                ),
                const SizedBox(height: 8),
                _Pager(
                  page: page,
                  pages: pages,
                  onPage: (p) {
                    setState(() => _page = p);
                    _scrollTo(_tableKey);
                  },
                ),
                const SizedBox(height: 16),
                if (selected != null)
                  KeyedSubtree(
                    key: _panelKey,
                    child: TenderAgentPanel(
                      tender: selected,
                      saved: c.savedIds.contains(selected.id),
                      onSave: () => _toggleSaved(selected),
                      onRefresh: c.load,
                      onAsk: widget.onAsk,
                    ),
                  ),
                const SizedBox(height: 12),
                TrText(
                  'Live from {source}. Match and risk are quick screening figures from your profile.',
                  args: {'source': feed.source},
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One count on the dashboard: small grey label, big number. Light blue with small moving bubbles.
class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    this.alert = false,
    this.seed = 1,
    this.onTap,
  });
  final String label;
  final int? value;

  /// Only "High risk" uses this: a small red dot.
  final bool alert;

  /// Makes the bubbles of each card different from the others.
  final int seed;
  final VoidCallback? onTap;

  static String _format(int n) => n.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: _Sky.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // light blue fading up from the bottom, with the bubbles on it
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Color(0xFFDCEBFB)],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: _Bubbles(
              count: 5,
              minRadius: 4,
              maxRadius: 11,
              seed: seed * 11,
              duration: Duration(seconds: 9 + seed),
            ),
          ),
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TrText(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelMedium?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      if (alert)
                        const Icon(
                          Icons.circle,
                          size: 8,
                          color: Color(0xFFD32F2F),
                        ),
                    ],
                  ),
                  Text(
                    value == null ? '–' : _format(value!),
                    style: text.headlineSmall?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft bubbles that float slowly upwards and sway a little. Drawn behind the content; never takes a tap.
class _Bubbles extends StatefulWidget {
  const _Bubbles({
    required this.count,
    required this.minRadius,
    required this.maxRadius,
    required this.seed,
    required this.duration,
  });
  final int count;
  final double minRadius, maxRadius;
  final int seed;

  /// Time for one full loop of the slowest bubble.
  final Duration duration;

  @override
  State<_Bubbles> createState() => _BubblesState();
}

class _Bubble {
  const _Bubble(this.x, this.radius, this.speed, this.phase, this.sway);
  final double x; // share of the width
  final double radius;
  final int speed; // whole number, so the loop has no jump
  final double phase;
  final double sway;
}

class _BubblesState extends State<_Bubbles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final List<_Bubble> _bubbles;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(widget.seed);
    _bubbles = [
      for (var i = 0; i < widget.count; i++)
        _Bubble(
          rnd.nextDouble(),
          widget.minRadius +
              rnd.nextDouble() * (widget.maxRadius - widget.minRadius),
          1 + rnd.nextInt(2),
          rnd.nextDouble(),
          2 + rnd.nextDouble() * 6,
        ),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // People who switch animations off in the phone settings get still bubbles.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _BubblesPainter(_controller, _bubbles),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _BubblesPainter extends CustomPainter {
  _BubblesPainter(this.animation, this.bubbles) : super(repaint: animation);
  final Animation<double> animation;
  final List<_Bubble> bubbles;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final fill = Paint()..color = Colors.white.withValues(alpha: 0.32);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.75);
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.9);
    for (final b in bubbles) {
      final p = (t * b.speed + b.phase) % 1.0;
      final cy = size.height + b.radius - p * (size.height + 2 * b.radius);
      final cx =
          size.width * b.x +
          math.sin((t * b.speed + b.phase) * 2 * math.pi) * b.sway;
      final c = Offset(cx, cy);
      canvas.drawCircle(c, b.radius, fill);
      canvas.drawCircle(c, b.radius, edge);
      canvas.drawCircle(
        c.translate(-b.radius * 0.3, -b.radius * 0.35),
        b.radius * 0.12,
        dot,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BubblesPainter old) => false;
}

/// Page buttons like  ‹ 1 2 3 4 5 … 100 ›.
class _Pager extends StatelessWidget {
  const _Pager({required this.page, required this.pages, required this.onPage});
  final int page;
  final int pages;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    Widget button(Widget child, VoidCallback? onTap, {bool active = false}) =>
        SizedBox(
          width: 40,
          height: 40,
          child: active
              ? FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(40, 40),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: onTap,
                  child: child,
                )
              : OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(40, 40),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: onTap,
                  child: child,
                ),
        );
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        button(
          const Icon(Icons.chevron_left),
          page > 1 ? () => onPage(page - 1) : null,
        ),
        for (final p in pageWindow(page, pages))
          p == null
              ? button(const Text('…'), null)
              : button(Text('$p'), () => onPage(p), active: p == page),
        button(
          const Icon(Icons.chevron_right),
          page < pages ? () => onPage(page + 1) : null,
        ),
      ],
    );
  }
}