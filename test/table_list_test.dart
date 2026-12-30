import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/models/md_table.dart';
import 'package:tender_agent_mobile/widgets/table_list.dart';

/// 29 Dec: the documents enclosed with a covering letter were a grid that had to be slid sideways on the phone
/// ("Undertaking regarding restriction on pro"). A narrow table is now a list that fits the screen.
const _long = 'Undertaking regarding restriction on procurement from a bidder of a country which shares a land border with India';

const _enclosed = '''
| Sl. |  |
|---|---|
| 1 | $_long |
| 2 | Integrity Pact (signed) |
| 3 | **Registration certificate** with the Competent Authority |
''';

const _withFiles = '''
| S. No. | Document | Our file | Page |
|---|---|---|---|
| 1 | PAN of firm | PAN card.pdf | 3 |
| 2 | GST registration | - | |
''';

const _prices = '''
| Item | Qty | Rate |
|---|---|---|
| Cement | 10 | 400 |
''';

const _wide = '''
| Sl | Post | Nos | Wage | EPF | ESI | Total |
|---|---|---|---|---|---|---|
| 1 | Guard | 4 | 500 | 65 | 16 | 581 |
''';

const _tenders = '''
| Rank | Bid No | Tender | Authority |
|---|---|---|---|
| 1 | 9093781539577726 | Storm water drain | PWD |
''';

Future<void> _show(WidgetTester t, String md) async {
  await t.binding.setSurfaceSize(const Size(360, 800));
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TableList(table: parseMdTable(md)!, style: MarkdownStyleSheet(), onTapLink: (_, _, _) {}),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  group('which tables become a list', () {
    test('up to four columns: a list', () {
      expect(parseMdTable(_enclosed)!.isListTable, isTrue);
      expect(parseMdTable(_withFiles)!.isListTable, isTrue);
      expect(parseMdTable(_prices)!.isListTable, isTrue);
    });

    test('five columns or more keep their grid; a table of tenders stays cards', () {
      expect(parseMdTable(_wide)!.isListTable, isFalse);
      expect(parseMdTable(_tenders)!.isTenderTable, isTrue);
      expect(parseMdTable(_tenders)!.isListTable, isFalse);
    });

    test('the serial column and the main column are found', () {
      final a = parseMdTable(_enclosed)!;
      expect((a.serialIndex, a.nameIndex), (0, 1));
      final b = parseMdTable(_withFiles)!;
      expect((b.serialIndex, b.nameIndex), (0, 1));
      final c = parseMdTable(_prices)!;
      expect((c.serialIndex, c.nameIndex), (-1, 0)); // no serial column: the item is the main text
    });

    test('a "No." column that holds words is not a serial number', () {
      final t = parseMdTable('| No. | Paper |\n|---|---|\n| GST-1 | GST certificate |\n')!;
      expect(t.serialIndex, -1);
    });
  });

  group('the list on a phone', () {
    testWidgets('a long name wraps inside the screen - nothing to slide sideways', (t) async {
      await _show(t, _enclosed);
      expect(t.takeException(), isNull); // (no "overflowed by" error)
      final list = find.byKey(const ValueKey('table-list'));
      expect(t.getSize(list).width, lessThanOrEqualTo(360 - 32));
      expect(
        find.byWidgetPredicate((w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal),
        findsNothing,
      );
      expect(find.textContaining('shares a land border with India', findRichText: true), findsOneWidget);
      // the long row takes more room than a one-line row
      final first = t.getSize(find.byKey(const ValueKey('table-list-row-0'))).height;
      final second = t.getSize(find.byKey(const ValueKey('table-list-row-1'))).height;
      expect(first, greaterThan(second * 1.5));
    });

    testWidgets('the serial number is in front of each row', (t) async {
      await _show(t, _enclosed);
      expect(find.text('1.'), findsOneWidget);
      expect(find.text('2.'), findsOneWidget);
      expect(find.text('3.'), findsOneWidget);
      expect(find.byKey(const ValueKey('table-list-title')), findsNothing); // (this table's heading is empty)
    });

    testWidgets('the other columns come under the name, with their heading; an empty cell says nothing', (t) async {
      await _show(t, _withFiles);
      expect(t.widget<Text>(find.byKey(const ValueKey('table-list-title'))).data, 'Document');
      expect(find.textContaining('Our file: PAN card.pdf', findRichText: true), findsOneWidget);
      expect(find.textContaining('Page: 3', findRichText: true), findsOneWidget);
      expect(find.textContaining('Our file: -', findRichText: true), findsNothing);
      expect(find.textContaining('Page:', findRichText: true), findsOneWidget); // only the first row has a page
    });

    testWidgets('a table with no serial column has no number in front', (t) async {
      await _show(t, _prices);
      expect(find.text('1.'), findsNothing);
      expect(find.textContaining('Cement', findRichText: true), findsOneWidget);
      expect(find.textContaining('Qty: 10', findRichText: true), findsOneWidget);
      expect(find.textContaining('Rate: 400', findRichText: true), findsOneWidget);
    });
  });
}
