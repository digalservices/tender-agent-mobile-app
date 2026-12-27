import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/tender.dart';
import 'tender_card.dart';

/// The bell counts the tenders that close within this many days ...
const bellDays = 3;

/// ... and match the company at least this well (percent) ...
const bellMinMatch = 60;

/// ... and lists this many of them, the best match first. (The same three numbers as the website's bell.)
const bellShow = 10;

/// What the bell counts and lists: the tenders still open that close within [bellDays] days and match the company
/// [bellMinMatch] percent or more - best match first, the earlier deadline first among equals.
List<Tender> bellTenders(Iterable<Tender> rows) {
  final keep = [
    for (final t in rows)
      if (t.deadline != null &&
          t.daysLeft != null &&
          t.daysLeft! >= 0 &&
          t.daysLeft! <= bellDays &&
          t.match >= bellMinMatch)
        t,
  ];
  keep.sort((a, b) {
    final byMatch = b.match.compareTo(a.match);
    if (byMatch != 0) return byMatch;
    return a.deadline!.compareTo(b.deadline!);
  });
  return keep;
}

/// The number on the bell: 99+ when there are more than 99.
String bellBadge(int n) => n <= 99 ? '$n' : '99+';

/// The bell in the top bar: a red number for the tenders closing soon that suit the company, and - when tapped - the
/// list of them. [tenders] gives the loaded feed (null while it is not there yet); [listenable] tells the bell when it changes.
class ClosingBell extends StatelessWidget {
  const ClosingBell({
    super.key,
    required this.listenable,
    required this.tenders,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onOpen,
    required this.onSeeAll,
    this.enabled = true,
  });
  final Listenable listenable;
  final List<Tender>? Function() tenders;
  final bool Function() loading;
  final String? Function() error;
  final VoidCallback onRetry;

  /// A tender picked in the list (the list is already closed).
  final void Function(Tender t) onOpen;

  /// "See all closing soon" (the list is already closed).
  final VoidCallback onSeeAll;
  final bool enabled;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: listenable,
    builder: (context, _) {
      final n = bellTenders(tenders() ?? const []).length;
      return IconButton(
        key: const Key('bell'),
        tooltip: tr('Closing soon'),
        onPressed: enabled ? () => _openList(context) : null,
        icon: Badge(
          key: const Key('bell-badge'),
          isLabelVisible: n > 0,
          label: Text(bellBadge(n)),
          child: const Icon(Icons.notifications_outlined),
        ),
      );
    },
  );

  void _openList(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheet).size.height * 0.8,
        ),
        child: ListenableBuilder(
          listenable: listenable,
          builder: (_, __) => _BellList(
            tenders: tenders(),
            loading: loading(),
            error: error(),
            onRetry: onRetry,
            onOpen: (t) {
              Navigator.of(sheet).pop();
              onOpen(t);
            },
            onSeeAll: () {
              Navigator.of(sheet).pop();
              onSeeAll();
            },
          ),
        ),
      ),
    );
  }
}

class _BellList extends StatelessWidget {
  const _BellList({
    required this.tenders,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onOpen,
    required this.onSeeAll,
  });
  final List<Tender>? tenders;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final void Function(Tender t) onOpen;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final closing = bellTenders(tenders ?? const []);
    final Widget note;
    if (closing.isNotEmpty) {
      note = const SizedBox.shrink();
    } else if (tenders == null && loading) {
      note = const TrText('Loading tenders…');
    } else if (tenders == null) {
      note = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TrText(
            'The tenders could not be loaded just now. Please try again in a minute.',
          ),
          TextButton(onPressed: onRetry, child: const TrText('Try again')),
        ],
      );
    } else {
      note = TrText(
        'Nothing closing in the next {days} days that matches your company well.',
        args: {'days': bellDays},
      );
    }
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          TrText(
            'Closing within {days} days',
            args: {'days': bellDays},
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          TrText(
            'Tenders that match your company {percent}% or more, best match first.',
            args: {'percent': bellMinMatch},
            style: text.bodySmall,
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < closing.length && i < bellShow; i++)
            ListTile(
              key: Key('bell-row-$i'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                closing[i].title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${dueText(closing[i])} · '
                '${tr('{match}% match', {'match': closing[i].match})}',
              ),
              onTap: () => onOpen(closing[i]),
            ),
          if (closing.isNotEmpty)
            TrText(
              'Showing {shown} of {total}',
              args: {
                'shown': closing.length < bellShow ? closing.length : bellShow,
                'total': closing.length,
              },
              style: text.bodySmall,
            ),
          note,
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('bell-all'),
            onPressed: onSeeAll,
            icon: const Icon(Icons.arrow_forward),
            label: const TrText('See all closing soon'),
          ),
        ],
      ),
    );
  }
}
