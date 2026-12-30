import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../models/md_table.dart';

bool _blank(String v) {
  final t = v.replaceAll('*', '').trim();
  return t.isEmpty || t == '-' || t == '—' || t == '–';
}

/// "1." from a serial cell ("1", "1.", "**1**").
String _serial(String cell) {
  final t = cell.replaceAll('*', '').trim();
  return t.endsWith('.') ? t : '$t.';
}

/// A narrow table (up to four columns) as a list that fits the phone's width (29 Dec): the serial number in front,
/// the row's main text wrapping over as many lines as it needs, and every other column under it in small grey
/// letters ("Our file: GST.pdf"). It was a grid that had to be slid sideways - the list of enclosed documents in a
/// covering letter was cut at "Undertaking regarding restriction on pro".
class TableList extends StatelessWidget {
  const TableList({
    super.key,
    required this.table,
    required this.style,
    required this.onTapLink,
  });
  final MdTable table;
  final MarkdownStyleSheet style;
  final MarkdownTapLinkCallback onTapLink;

  @override
  Widget build(BuildContext context) {
    final serial = table.serialIndex;
    final name = table.nameIndex;
    final base = style.p ?? DefaultTextStyle.of(context).style;
    final small = style.copyWith(
      p: base.copyWith(fontSize: (base.fontSize ?? 14) * 0.86, color: Colors.black54),
    );
    final title = name >= 0 ? table.header[name].replaceAll('*', '').trim() : '';
    return Column(
      key: const ValueKey('table-list'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 2),
            child: Text(
              title,
              key: const ValueKey('table-list-title'),
              style: base.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        for (var r = 0; r < table.rows.length; r++) ...[
          if (r > 0) const Divider(height: 1),
          Padding(
            key: ValueKey('table-list-row-$r'),
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (serial >= 0)
                  SizedBox(
                    width: 34,
                    child: Text(
                      _serial(table.rows[r][serial]),
                      style: base.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (name >= 0)
                        MarkdownBody(
                          data: table.rows[r][name],
                          styleSheet: style,
                          onTapLink: onTapLink,
                        ),
                      // every other column that says something, under the main text
                      for (var c = 0; c < table.header.length; c++)
                        if (c != serial && c != name && !_blank(table.rows[r][c]))
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: MarkdownBody(
                              data: _blank(table.header[c])
                                  ? table.rows[r][c]
                                  : '${table.header[c].replaceAll('*', '').trim()}: ${table.rows[r][c]}',
                              styleSheet: small,
                              onTapLink: onTapLink,
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
