import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/models/md_table.dart';
import 'package:tender_agent_mobile/widgets/status_list.dart';

const _mixed = '''
| # | Requirement | Clause | Status | Proof |
|---|---|---|---|---|
| 1 | Valid private security agency licence | NIT 4.1, p.3 | OK | PSARA licence.pdf |
| 2 | GST registration | NIT 4.2 | **OK** - valid | GST.pdf |
| 3 | Gun licence for gunmen | COC 16/41 | Missing - not in our documents | — |
| 4 | Address proof within Odisha | NIT 4.6 | Check - the name differs | Trade licence.pdf |
| 5 | Solvency certificate | NIT 4.9 | ❌ Missing | — |
| 6 | EPF registration | NIT 4.3 | ✅ OK | EPF.pdf |
''';

const _allOk = '''
| # | Requirement | Status |
|---|---|---|
| 1 | GST registration | OK |
| 2 | PAN | OK |
''';

void main() {
  group('reading the Status cell', () {
    test('the three words, with a note, bold or a mark in front', () {
      expect(readStatus('OK'), RowStatus.ok);
      expect(readStatus('**OK** - valid to 2027'), RowStatus.ok);
      expect(readStatus('✅ OK'), RowStatus.ok);
      expect(readStatus('Missing - not in our documents'), RowStatus.missing);
      expect(readStatus('Check: name differs'), RowStatus.check);
    });

    test('near words are read too', () {
      expect(readStatus('Met'), RowStatus.ok);
      expect(readStatus('Not met'), RowStatus.missing);
      expect(readStatus('Not available'), RowStatus.missing);
      expect(readStatus('Unclear'), RowStatus.check);
      expect(readStatus('Partly met'), RowStatus.check);
      expect(readStatus('Not applicable'), RowStatus.ok);
      expect(readStatus('N/A'), RowStatus.ok);
    });

    test('anything else is not a status', () {
      expect(readStatus('Rs 38,600'), isNull);
      expect(readStatus(''), isNull);
      expect(readStatus('Okra'), isNull);
    });
  });

  group('which table is an eligibility table', () {
    test('a Status column that every row fills', () {
      final t = parseMdTable(_mixed)!;
      expect(t.isStatusTable, isTrue);
      expect((t.statusNumberIndex, t.statusNameIndex, t.statusIndex), (0, 1, 3));
      expect(t.statusOfRow(2), RowStatus.missing);
    });

    test('one row with an unknown status: the table is drawn as before', () {
      final t = parseMdTable(_mixed.replaceFirst('| OK | PSARA', '| Under renewal | PSARA'))!;
      expect(t.isStatusTable, isFalse);
    });

    test('no Status column, or a table of tenders: not one', () {
      expect(parseMdTable('| Item | Qty |\n|---|---|\n| Cement | 10 |\n')!.isStatusTable, isFalse);
      const tenders =
          '| Rank | Bid No | Tender | Status |\n|---|---|---|---|\n| 1 | 909378 | Drain at Puri | OK |\n';
      expect(parseMdTable(tenders)!.isStatusTable, isFalse);
    });

    test('with no heading it knows, the name is the first other column', () {
      final t = parseMdTable('| Sl. | What the tender asks | Status |\n|---|---|---|\n| 1 | PAN | OK |\n')!;
      expect((t.statusNumberIndex, t.statusNameIndex), (0, 1));
    });
  });

  group('on a phone', () {
    Future<void> show(WidgetTester tester, String md) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatusList(
                table: parseMdTable(md)!,
                style: MarkdownStyleSheet(),
                onTapLink: (_, _, _) {},
              ),
            ),
          ),
        ),
      );
    }

    Finder row(int r) => find.byKey(ValueKey('status-row-$r'));

    testWidgets('the count is on top, and only the rows with a problem show', (tester) async {
      await show(tester, _mixed);
      expect(find.text('6 requirements:'), findsOneWidget);
      expect(find.text('3 OK'), findsOneWidget);
      expect(find.text('2 Missing'), findsOneWidget);
      expect(find.text('1 To check'), findsOneWidget);
      // missing first, then to check; the OK rows are not drawn
      expect(row(2), findsOneWidget);
      expect(row(4), findsOneWidget);
      expect(row(3), findsOneWidget);
      expect(row(0), findsNothing);
      expect(row(1), findsNothing);
      expect(row(5), findsNothing);
      expect(
        tester.getTopLeft(row(4)).dy < tester.getTopLeft(row(3)).dy,
        isTrue,
      );
      expect(find.text('3 are OK - See all'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('"See all" shows every row in the tender\'s order, "Show less" goes back', (tester) async {
      await show(tester, _mixed);
      await tester.tap(find.byKey(const ValueKey('status-all')));
      await tester.pump();
      for (var r = 0; r < 6; r++) {
        expect(row(r), findsOneWidget);
      }
      expect(
        tester.getTopLeft(row(0)).dy < tester.getTopLeft(row(2)).dy,
        isTrue,
      );
      await tester.tap(find.byKey(const ValueKey('status-less')));
      await tester.pump();
      expect(row(0), findsNothing);
      expect(row(2), findsOneWidget);
    });

    testWidgets('a count button shows only its rows; pressed again it goes back', (tester) async {
      await show(tester, _mixed);
      await tester.tap(find.byKey(const ValueKey('status-count-ok')));
      await tester.pump();
      expect(row(0), findsOneWidget);
      expect(row(1), findsOneWidget);
      expect(row(5), findsOneWidget);
      expect(row(2), findsNothing);
      expect(row(3), findsNothing);

      await tester.tap(find.byKey(const ValueKey('status-count-check')));
      await tester.pump();
      expect(row(3), findsOneWidget);
      expect(row(0), findsNothing);

      await tester.tap(find.byKey(const ValueKey('status-count-check')));
      await tester.pump();
      expect(row(2), findsOneWidget);
      expect(row(3), findsOneWidget);
      expect(row(0), findsNothing);
    });

    testWidgets('a row is one line; tapping it opens its other columns', (tester) async {
      await show(tester, _mixed);
      expect(find.text('Gun licence for gunmen'), findsOneWidget);
      expect(find.byKey(const ValueKey('status-details-2')), findsNothing);
      await tester.tap(row(2));
      await tester.pump();
      expect(find.byKey(const ValueKey('status-details-2')), findsOneWidget);
      expect(find.textContaining('COC 16/41', findRichText: true), findsWidgets);
      expect(find.textContaining('not in our documents', findRichText: true), findsWidgets);
      await tester.tap(row(2));
      await tester.pump();
      expect(find.byKey(const ValueKey('status-details-2')), findsNothing);
    });

    testWidgets('nothing wrong: it says so, and the list opens on "See all"', (tester) async {
      await show(tester, _allOk);
      expect(find.text('2 requirements: all OK'), findsOneWidget);
      expect(find.byKey(const ValueKey('status-count-ok')), findsNothing);
      expect(row(0), findsNothing);
      await tester.tap(find.byKey(const ValueKey('status-all')));
      await tester.pump();
      expect(row(0), findsOneWidget);
      expect(row(1), findsOneWidget);
    });
  });
}
