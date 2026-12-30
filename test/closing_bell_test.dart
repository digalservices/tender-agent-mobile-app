import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/models/tender.dart';
import 'package:tender_agent_mobile/widgets/closing_bell.dart';

Tender t(String id, {int? days, int match = 80, String? deadline, String? title}) =>
    Tender.fromJson({
      'id': id,
      'title': title ?? 'Tender $id',
      'match': match,
      'days_left': days,
      'deadline': deadline ?? (days == null ? null : '2026-12-${20 + days}'),
    });

void main() {
  group('what the bell counts', () {
    test('only tenders closing within 3 days that match 60% or more', () {
      final rows = [
        t('a', days: 0, match: 70),
        t('b', days: 3, match: 60),
        t('c', days: 4, match: 90), // too late
        t('d', days: 2, match: 59), // too weak
        t('e', days: -1, match: 90), // already closed
        t('f', match: 90), // no deadline
      ];
      expect(bellTenders(rows).map((x) => x.id), ['a', 'b']);
    });

    test('best match first, the earlier deadline first among equals', () {
      final rows = [
        t('low', days: 1, match: 65),
        t('late', days: 3, match: 90),
        t('early', days: 1, match: 90),
      ];
      expect(bellTenders(rows).map((x) => x.id), ['early', 'late', 'low']);
    });

    test('the number on the bell stops at 99+', () {
      expect(bellBadge(0), '0');
      expect(bellBadge(7), '7');
      expect(bellBadge(99), '99');
      expect(bellBadge(100), '99+');
    });
  });

  group('the bell in the top bar', () {
    Future<void> show(
      WidgetTester tester, {
      required ValueNotifier<int> changes,
      required List<Tender>? Function() tenders,
      bool loading = false,
      String? error,
      bool enabled = true,
      List<String>? log,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              actions: [
                ClosingBell(
                  listenable: changes,
                  tenders: tenders,
                  loading: () => loading,
                  error: () => error,
                  onRetry: () => log?.add('retry'),
                  onOpen: (x) => log?.add('open:${x.id}'),
                  onSeeAll: () => log?.add('all'),
                  enabled: enabled,
                ),
              ],
            ),
            body: const SizedBox(),
          ),
        ),
      );
    }

    testWidgets('shows the count, and lists the tenders when tapped', (tester) async {
      final rows = [t('a', days: 1, match: 80, title: 'Manpower for plant'), t('x', days: 9)];
      await show(tester, changes: ValueNotifier(0), tenders: () => rows);
      expect(find.text('1'), findsOneWidget);
      await tester.tap(find.byKey(const Key('bell')));
      await tester.pumpAndSettle();
      expect(find.text('Closing within 3 days'), findsOneWidget);
      expect(find.text('Manpower for plant'), findsOneWidget);
      expect(find.textContaining('80% match'), findsOneWidget);
      expect(find.text('Showing 1 of 1'), findsOneWidget);
      expect(find.byKey(const Key('bell-row-1')), findsNothing);
    });

    testWidgets('a picked tender closes the list and is handed on', (tester) async {
      final log = <String>[];
      await show(tester, changes: ValueNotifier(0), tenders: () => [t('a', days: 1)], log: log);
      await tester.tap(find.byKey(const Key('bell')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bell-row-0')));
      await tester.pumpAndSettle();
      expect(log, ['open:a']);
      expect(find.text('Closing within 3 days'), findsNothing);
    });

    testWidgets('"See all closing soon" closes the list and goes on', (tester) async {
      final log = <String>[];
      await show(tester, changes: ValueNotifier(0), tenders: () => [t('a', days: 1)], log: log);
      await tester.tap(find.byKey(const Key('bell')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bell-all')));
      await tester.pumpAndSettle();
      expect(log, ['all']);
      expect(find.text('Closing within 3 days'), findsNothing);
    });

    testWidgets('lists at most 10, and says how many there are', (tester) async {
      final rows = [for (var i = 0; i < 12; i++) t('t$i', days: 1, match: 90 - i)];
      await show(tester, changes: ValueNotifier(0), tenders: () => rows);
      expect(find.text('12'), findsOneWidget);
      await tester.tap(find.byKey(const Key('bell')));
      await tester.pumpAndSettle();
      // (the line is under ten rows: the list builds it only once it is scrolled to)
      await tester.scrollUntilVisible(
        find.text('Showing 10 of 12'),
        200,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).last,
      );
      expect(find.text('Showing 10 of 12'), findsOneWidget);
    });

    testWidgets('nothing closing: no number, and a plain line', (tester) async {
      await show(tester, changes: ValueNotifier(0), tenders: () => [t('x', days: 9)]);
      expect(find.byKey(const Key('bell-badge')), findsOneWidget);
      expect(find.text('0'), findsNothing);
      await tester.tap(find.byKey(const Key('bell')));
      await tester.pumpAndSettle();
      expect(
        find.text('Nothing closing in the next 3 days that matches your company well.'),
        findsOneWidget,
      );
    });

    testWidgets('while the feed loads it says so', (tester) async {
      await show(tester, changes: ValueNotifier(0), tenders: () => null, loading: true);
      await tester.tap(find.byKey(const Key('bell')));
      await tester.pumpAndSettle();
      expect(find.text('Loading tenders…'), findsOneWidget);
    });

    testWidgets('when the feed failed it says so and can try again', (tester) async {
      final log = <String>[];
      await show(tester, changes: ValueNotifier(0), tenders: () => null, error: 'boom', log: log);
      await tester.tap(find.byKey(const Key('bell')));
      await tester.pumpAndSettle();
      expect(
        find.text('The tenders could not be loaded just now. Please try again in a minute.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      expect(log, ['retry']);
    });

    testWidgets('the number follows the feed when it changes', (tester) async {
      var rows = <Tender>[];
      final changes = ValueNotifier(0);
      await show(tester, changes: changes, tenders: () => rows);
      expect(find.text('2'), findsNothing);
      rows = [t('a', days: 1), t('b', days: 2)];
      changes.value++;
      await tester.pump();
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('it is switched off when the app says so', (tester) async {
      await show(tester, changes: ValueNotifier(0), tenders: () => [t('a', days: 1)], enabled: false);
      final button = tester.widget<IconButton>(find.byKey(const Key('bell')));
      expect(button.onPressed, isNull);
    });
  });
}
