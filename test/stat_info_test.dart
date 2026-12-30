import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/widgets/stat_info.dart';

void main() {
  test('every count card of the Dashboard has its words', () {
    expect(statInfo.keys, ['Total', 'New', 'Closing soon', 'High value', 'High risk']);
    // (risk is about money only: the days left are said by "Closing soon")
    expect(statInfo['High risk'], contains('turnover'));
    expect(statInfo['High risk']!.toLowerCase(), isNot(contains('clos')));
  });

  Future<void> show(WidgetTester tester, String label) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => InkWell(
            onLongPress: () => showStatInfo(context, label),
            child: Row(children: [Text(label), StatInfoButton(label)]),
          ),
        ),
      ),
    ),
  );

  testWidgets('tapping the "i" opens what the card means, and OK closes it', (tester) async {
    await show(tester, 'Closing soon');
    expect(find.byKey(const ValueKey('stat-info-dialog')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('stat-info-Closing soon')));
    await tester.pumpAndSettle();
    expect(find.text(statInfo['Closing soon']!), findsOneWidget);
    expect(find.text(statInfoTap), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('stat-info-dialog')), findsNothing);
  });

  testWidgets('holding the card opens the same words', (tester) async {
    await show(tester, 'High risk');
    await tester.longPress(find.text('High risk'));
    await tester.pumpAndSettle();
    expect(find.text(statInfo['High risk']!), findsOneWidget);
  });

  testWidgets('a card with no words has no "i"', (tester) async {
    await show(tester, 'Saved');
    expect(find.byIcon(Icons.info_outline), findsNothing);
    await tester.longPress(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('stat-info-dialog')), findsNothing);
  });
}
