import 'package:flutter/material.dart';

import '../models/tender.dart';
import '../theme.dart';
import '../l10n/l10n.dart';

Color riskColor(String risk) => switch (risk) {
  'Low' => Colors.green.shade700,
  'High' => Colors.red.shade700,
  _ => Colors.orange.shade800,
};

Color matchColor(int m) => m >= 80
    ? Colors.green.shade700
    : (m >= 60 ? Colors.orange.shade800 : Colors.red.shade700);

class Pill extends StatelessWidget {
  const Pill(this.text, this.color, {super.key});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withAlpha(30),
      borderRadius: BorderRadius.circular(20),
    ),
    child: TrText(
      text,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

/// The risk label of a card: "High risk: turnover too low for this value". The server's risk is about money only
/// (30 Dec) - the days left are said by [dueText]. "Low" needs no reason.
String riskText(Tender t) {
  final level = tr('{risk} risk', {'risk': tr(t.risk)});
  if (t.risk == 'Low' || t.riskReason.trim().isEmpty) return level;
  return '$level: ${tr(t.riskReason)}';
}

String dueText(Tender t) {
  final left = t.daysLeft;
  if (t.deadline == null) return tr('Due date not stated');
  if (left == null) return tr('Due {date}', {'date': t.deadline});
  if (left == 0) return tr('Due today');
  if (left == 1) return tr('Due tomorrow');
  return tr('Due {date} · {n} days left', {'date': t.deadline, 'n': left});
}

/// One row of the tenders list: BID NO first, then title, authority, location, value, due date.
class TenderCard extends StatelessWidget {
  const TenderCard({
    super.key,
    required this.tender,
    required this.saved,
    required this.onTap,
    required this.onSave,
    this.selected = false,
    this.compared = false,
    this.onCompare,
  });
  final Tender tender;
  final bool saved;
  final VoidCallback onTap;
  final VoidCallback onSave;

  /// Whether it is in the comparison, and the button that adds / removes it (hidden when null).
  final bool compared;
  final VoidCallback? onCompare;

  /// Highlights the tender currently shown in the Tender Agent panel.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = tender;
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: selected
            ? const BorderSide(color: AppColors.blue, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: TrText(
                      'BID NO {id}',
              args: {'id': t.id},
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (t.isNew) const Pill('New', Colors.blue),
                  const Spacer(),
                  if (onCompare != null)
                    IconButton(
                      tooltip: compared
                          ? tr('Remove from comparison')
                          : tr('Add to comparison'),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.compare_arrows,
                        color: compared ? AppColors.blue : null,
                      ),
                      onPressed: onCompare,
                    ),
                  IconButton(
                    tooltip: saved ? tr('Remove from saved') : tr('Save'),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      saved ? Icons.bookmark : Icons.bookmark_border,
                      color: saved ? AppColors.blue : null,
                    ),
                    onPressed: onSave,
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TrText(
                  t.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 4),
              TrText(
                t.department,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall,
              ),
              TrText(
                t.subDepartment.isEmpty ? t.location : t.subDepartment,
                style: text.bodySmall,
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TrText(
                      formatValueCr(t.valueCr),
                      style: text.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TrText(
                      dueText(t),
                      style: text.bodySmall?.copyWith(
                        color: t.closingSoon ? Colors.red.shade700 : null,
                      ),
                    ),
                    Pill(tr('{match}% match', {'match': t.match}), matchColor(t.match)),
                    Pill(riskText(t), riskColor(t.risk), key: const ValueKey('risk-pill')),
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
