import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// What each count card of the Dashboard means (30 Dec). A phone has no mouse to hover with, so a card carries a small
/// "i": tapping it - or holding the card - opens these words. Keyed by the card's label.
const statInfo = <String, String>{
  'Total': "Open tenders that fit your company's work.",
  'New': 'Tenders published on the newest day in the list.',
  'Closing soon': 'Tenders whose last date is within the next few days.',
  'High value': 'Tenders with a large estimated value.',
  'High risk': "Tenders where your turnover is too low for the tender's value.",
};

const statInfoTap = 'Tap the card to see these tenders.';

/// Opens the explanation of the card named [label]. Nothing happens for a card with no explanation.
Future<void> showStatInfo(BuildContext context, String label) async {
  final info = statInfo[label];
  if (info == null) return;
  await showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      key: const ValueKey('stat-info-dialog'),
      title: TrText(label),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrText(info),
          const SizedBox(height: 8),
          TrText(statInfoTap, style: Theme.of(dialog).textTheme.bodySmall),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(),
          child: const TrText('OK'),
        ),
      ],
    ),
  );
}

/// The small "i" in a card's corner.
class StatInfoButton extends StatelessWidget {
  const StatInfoButton(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    if (!statInfo.containsKey(label)) return const SizedBox.shrink();
    return InkResponse(
      key: ValueKey('stat-info-$label'),
      radius: 16,
      onTap: () => showStatInfo(context, label),
      child: const Padding(
        padding: EdgeInsets.only(left: 4),
        child: Icon(Icons.info_outline, size: 16, color: Colors.black45),
      ),
    );
  }
}
