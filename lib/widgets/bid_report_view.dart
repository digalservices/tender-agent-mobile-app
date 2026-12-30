import 'package:flutter/material.dart';

import '../models/bid_check.dart';
import '../l10n/l10n.dart';
import '../theme.dart';

const _line = Color(0xFFC9DDF3);

/// The Bid Check report on a phone: the numbers, the groups, and each step with what is wrong and how to fix it
/// (the same content as the website's Analyze Tender report). [onAgain] starts a new check.
class BidReportView extends StatefulWidget {
  const BidReportView({super.key, required this.report, required this.onAgain, this.onBack, this.onFix});
  final BidReport report;
  final VoidCallback onAgain;

  /// Opens Fix issues (pay, then fix). Not shown when null or when nothing needs fixing.
  final VoidCallback? onFix;

  /// Goes back to step one without clearing this result. Not shown when null.
  final VoidCallback? onBack;

  @override
  State<BidReportView> createState() => _BidReportViewState();
}

class _BidReportViewState extends State<BidReportView> {
  bool _all = false;

  static const _status = {
    'done': ('Done', Color(0xFFE8F8EE), Color(0xFF15803D)),
    'wrong': ('Wrong', Color(0xFFFFF1DB), Color(0xFFC2410C)),
    'missing': ('Missing', Color(0xFFFDE8E8), Color(0xFFDC2626)),
    'unclear': ('Not sure', Color(0xFFF1F4F9), Color(0xFF475569)),
  };

  Color _levelColor(String level) => switch (level) {
    'red' => const Color(0xFFDC2626),
    'amber' => const Color(0xFFC2410C),
    _ => const Color(0xFF15803D),
  };

  Widget _tile(String label, String value, Color color) => Expanded(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          TrText(
            value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          TrText(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    ),
  );

  Widget _row(String label, String text) => text.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 92,
                child: TrText(
                  label,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ),
              Expanded(child: TrText(text, style: const TextStyle(fontSize: 13.5))),
            ],
          ),
        );

  Widget _stepCard(BidStep s) {
    final (label, bg, fg) = _status[s.status] ?? _status['unclear']!;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: _line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: TrText(
                    label,
                    style: TextStyle(
                      color: fg,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (s.risky)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDE8E8),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const TrText(
                      'Can get the bid rejected',
                      style: TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TrText(
              s.title,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            _row('The tender asks', s.ref.isEmpty ? s.detail : '${s.detail} (${s.ref})'),
            _row('Found in your bid', s.foundIn.isEmpty && s.status != 'done' ? '-' : s.foundIn),
            if (s.status != 'done') _row('What is wrong', s.cause),
            if (s.status != 'done') _row('How to fix it', s.fix),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final shown = [
      for (final s in r.steps)
        if (_all || s.status != 'done') s,
    ]..sort((a, b) {
        const order = {'missing': 0, 'wrong': 1, 'unclear': 2, 'done': 3};
        if (a.risky != b.risky) return a.risky ? -1 : 1;
        return (order[a.status] ?? 2).compareTo(order[b.status] ?? 2);
      });
    final doneCount = r.steps.where((s) => s.status == 'done').length;
    final problemCount = r.steps.length - doneCount;
    final color = _levelColor(r.level);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            if (widget.onBack != null)
              TextButton.icon(
                key: const ValueKey('report-back'),
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const TrText('Back'),
              ),
            // (28 Dec: the button takes the room that is left and is made smaller when that is not
            // enough - beside "Back" the row overflowed by 80 px in the tests; unchanged where it fits)
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: FilledButton.tonalIcon(
                    key: const ValueKey('check-another-top'),
                    onPressed: widget.onAgain,
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const TrText('Check another bid'),
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (r.title.isNotEmpty)
          TrText(
            [r.title, if (r.authority.isNotEmpty) r.authority, if (r.closing.isNotEmpty) tr('closes {closing}', {'closing': r.closing})].join(' · '),
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            _tile('Readiness', r.score == null ? '-' : '${r.score}%', color),
            _tile('Steps done', '${r.done} of ${r.total}', const Color(0xFF15803D)),
            _tile('Need fixing', '${r.problems}', const Color(0xFFC2410C)),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            _tile('Rejection risks', '${r.riskCount}', const Color(0xFFDC2626)),
            _tile('Not sure', '${r.unclear}', const Color(0xFF7C3AED)),
          ],
        ),
        const SizedBox(height: 14),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '${tr(r.levelWord)}. ',
                style: TextStyle(color: color, fontWeight: FontWeight.w800),
              ),
              TextSpan(text: r.message),
            ],
          ),
          style: const TextStyle(fontSize: 15, height: 1.4),
        ),
        const SizedBox(height: 4),
        const TrText(
          '"Rejection risks" are problems with a mandatory requirement - a bid with one of them can be rejected.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        for (final w in r.warnings)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TrText('⚠ ${tr(w)}', style: const TextStyle(color: Color(0xFFC2410C), fontSize: 13)),
          ),
        const SizedBox(height: 14),
        for (final g in r.groups)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TrText(
                  '{name} · {score}% ({done} of {total} done)',
                  args: {
                    'name': tr(g.name),
                    'score': g.score ?? '-',
                    'done': g.done,
                    'total': g.total,
                  },
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (g.score ?? 0) / 100,
                    minHeight: 7,
                    backgroundColor: const Color(0xFFE3E8F2),
                    color: (g.score ?? 0) < 60
                        ? const Color(0xFFDC2626)
                        : (g.score ?? 0) < 85
                        ? const Color(0xFFF59E0B)
                        : const Color(0xFF16A34A),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(
              value: false,
              label: TrText('Problems ({n})', args: {'n': problemCount}),
            ),
            ButtonSegment(
              value: true,
              label: TrText('All steps ({n})', args: {'n': r.steps.length}),
            ),
          ],
          selected: {_all},
          onSelectionChanged: (v) => setState(() => _all = v.first),
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          const Padding(
            padding: EdgeInsets.all(12),
            child: TrText('Every step is done. Nothing to fix.'),
          ),
        for (final (i, s) in shown.indexed) ...[
          // In "All steps" the done steps follow the problems, under their own heading.
          if (_all && s.status == 'done' && (i == 0 || shown[i - 1].status != 'done'))
            Padding(
              key: const ValueKey('done-heading'),
              padding: const EdgeInsets.only(top: 6, bottom: 8),
              child: TrText(
                'Done ({n})',
                args: {'n': doneCount},
                style: const TextStyle(
                  color: Color(0xFF15803D),
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          _stepCard(s),
        ],
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 6),
          child: TrText(
            'Checked from the text of your files, so it cannot tell whether a signature or stamp is genuine. It is a guide, not a guarantee.',
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ),
        const SizedBox(height: 6),
        if (widget.onFix != null && r.problems > 0)
          FilledButton.icon(
            key: const ValueKey('fix-issues'),
            onPressed: widget.onFix,
            icon: const Icon(Icons.build_circle_outlined),
            label: const TrText('Fix issues'),
          ),
      ],
    );
  }
}
