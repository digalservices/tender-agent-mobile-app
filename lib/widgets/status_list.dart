import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../l10n/l10n.dart';
import '../models/md_table.dart';

bool _blank(String v) {
  final t = v.replaceAll('*', '').trim();
  return t.isEmpty || t == '-' || t == '—' || t == '–';
}

const _green = Color(0xFF15803D);
const _red = Color(0xFFB91C1C);
const _amber = Color(0xFFB45309);

Color _colour(RowStatus s) => switch (s) {
  RowStatus.ok => _green,
  RowStatus.missing => _red,
  RowStatus.check => _amber,
};

IconData _icon(RowStatus s) => switch (s) {
  RowStatus.ok => Icons.check_circle,
  RowStatus.missing => Icons.cancel,
  RowStatus.check => Icons.error,
};

String _word(RowStatus s) => switch (s) {
  RowStatus.ok => 'OK',
  RowStatus.missing => 'Missing',
  RowStatus.check => 'To check',
};

/// The eligibility table (one row per requirement, with a Status of OK / Missing / Check) on a phone (30 Dec). It was
/// one tall card per row - 23 rows were five screens to slide through before "Flags before bidding". Now:
/// a count line on top ("23 requirements: 18 OK, 3 Missing, 2 To check") whose three parts are buttons, only the rows
/// with a problem under it, and "See all" for the rest. A row is one line; tapping it opens its other columns.
class StatusList extends StatefulWidget {
  const StatusList({
    super.key,
    required this.table,
    required this.style,
    required this.onTapLink,
  });
  final MdTable table;
  final MarkdownStyleSheet style;
  final MarkdownTapLinkCallback onTapLink;

  @override
  State<StatusList> createState() => _StatusListState();
}

class _StatusListState extends State<StatusList> {
  /// One of the three count buttons is pressed: only those rows show.
  RowStatus? _only;

  /// "See all" was pressed: every row, in the tender's own order.
  bool _all = false;

  /// The rows whose details are open.
  final _open = <int>{};

  List<int> _rows(RowStatus s) => [
    for (var r = 0; r < widget.table.rows.length; r++)
      if (widget.table.statusOfRow(r) == s) r,
  ];

  void _press(RowStatus s) => setState(() {
    _only = _only == s ? null : s;
    _all = false;
  });

  Widget _count(RowStatus s, int n) {
    final on = _only == s;
    final c = _colour(s);
    return InkWell(
      key: ValueKey('status-count-${s.name}'),
      borderRadius: BorderRadius.circular(16),
      onTap: () => _press(s),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: on ? c : c.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.withValues(alpha: 0.55)),
        ),
        child: Text(
          '$n ${tr(_word(s))}',
          style: TextStyle(
            color: on ? Colors.white : c,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _heading(RowStatus s) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 2),
    child: TrText(
      _word(s),
      key: ValueKey('status-group-${s.name}'),
      style: TextStyle(color: _colour(s), fontWeight: FontWeight.w700, fontSize: 13),
    ),
  );

  Widget _row(int r, TextStyle base) {
    final table = widget.table;
    final row = table.rows[r];
    final number = table.statusNumberIndex;
    final name = table.statusNameIndex;
    final status = table.statusOfRow(r)!;
    final open = _open.contains(r);
    final small = base.copyWith(fontSize: (base.fontSize ?? 14) * 0.9, color: Colors.black87);
    final details = <Widget>[
      for (var c = 0; c < table.header.length; c++)
        if (c != number && c != name && !_blank(row[c]))
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: MarkdownBody(
              data: '**${table.header[c].replaceAll('*', '').trim()}:** ${row[c]}',
              styleSheet: widget.style.copyWith(p: small),
              onTapLink: widget.onTapLink,
              shrinkWrap: true,
            ),
          ),
    ];
    return InkWell(
      key: ValueKey('status-row-$r'),
      onTap: () => setState(() => open ? _open.remove(r) : _open.add(r)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (number >= 0 && !_blank(row[number]))
                  SizedBox(
                    width: 28,
                    child: Text(
                      row[number].replaceAll('*', '').trim(),
                      style: base.copyWith(color: Colors.black54, fontWeight: FontWeight.w600),
                    ),
                  ),
                Expanded(
                  child: Text(
                    name >= 0 ? row[name].replaceAll('**', '').trim() : '',
                    style: base.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(_icon(status), color: _colour(status), size: 20),
                Icon(
                  open ? Icons.expand_less : Icons.expand_more,
                  color: Colors.black38,
                  size: 20,
                ),
              ],
            ),
            if (open)
              Padding(
                key: ValueKey('status-details-$r'),
                padding: EdgeInsets.only(left: number >= 0 ? 28 : 0, top: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: details,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _link(String key, String text, VoidCallback onTap) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(
      key: ValueKey(key),
      onPressed: onTap,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 6),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final table = widget.table;
    final base = widget.style.p ?? DefaultTextStyle.of(context).style;
    final total = table.rows.length;
    final ok = _rows(RowStatus.ok);
    final missing = _rows(RowStatus.missing);
    final check = _rows(RowStatus.check);
    final allOk = missing.isEmpty && check.isEmpty;

    final body = <Widget>[];
    void list(List<int> rows) {
      for (var i = 0; i < rows.length; i++) {
        if (i > 0) body.add(const Divider(height: 1));
        body.add(_row(rows[i], base));
      }
    }

    if (_only != null) {
      list(_rows(_only!));
    } else if (_all) {
      list([for (var r = 0; r < total; r++) r]);
    } else {
      if (missing.isNotEmpty) {
        body.add(_heading(RowStatus.missing));
        list(missing);
      }
      if (check.isNotEmpty) {
        body.add(_heading(RowStatus.check));
        list(check);
      }
    }

    return Column(
      key: const ValueKey('status-list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                allOk
                    ? tr('{n} requirements: all OK', {'n': total})
                    : tr('{n} requirements:', {'n': total}),
                key: const ValueKey('status-total'),
                style: base.copyWith(fontWeight: FontWeight.w700),
              ),
              if (!allOk) ...[
                if (ok.isNotEmpty) _count(RowStatus.ok, ok.length),
                if (missing.isNotEmpty) _count(RowStatus.missing, missing.length),
                if (check.isNotEmpty) _count(RowStatus.check, check.length),
              ],
            ],
          ),
        ),
        ...body,
        if (_all)
          _link('status-less', tr('Show less'), () => setState(() => _all = false))
        else if (_only != null)
          _link(
            'status-all',
            tr('See all {n}', {'n': total}),
            () => setState(() {
              _only = null;
              _all = true;
            }),
          )
        else if (ok.isNotEmpty)
          _link(
            'status-all',
            allOk ? tr('See all {n}', {'n': total}) : tr('{n} are OK - See all', {'n': ok.length}),
            () => setState(() => _all = true),
          ),
      ],
    );
  }
}
