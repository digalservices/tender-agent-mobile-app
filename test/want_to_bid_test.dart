import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/models/tender.dart';
import 'package:tender_agent_mobile/widgets/tender_agent_panel.dart';
import 'package:tender_agent_mobile/widgets/tender_card.dart';

Tender _tender({String risk = 'High', String why = 'turnover too low for this value'}) => Tender.fromJson({
  'id': '9724513374308797',
  'title': 'Deployment Of Security Personnel At Satiguda Dam',
  'department': 'Water Resources Department',
  'location': 'Odisha',
  'value_cr': 0.3854,
  'match': 100,
  'risk': risk,
  'risk_reason': why,
  'documents': [
    {'label': 'CA turnover certificate', 'have': true},
    {'label': 'Class 3 DSC', 'have': false},
  ],
});

void main() {
  group('the risk label of a card', () {
    test('it says why - the reason is about money, the days are said by the due text', () {
      expect(riskText(_tender()), 'High risk: turnover too low for this value');
      expect(riskText(_tender(risk: 'Medium', why: 'value not stated')), 'Medium risk: value not stated');
    });

    test('"Low" needs no reason, and a risk with none stays plain', () {
      expect(riskText(_tender(risk: 'Low', why: 'turnover fits and the value is stated')), 'Low risk');
      expect(riskText(_tender(risk: 'High', why: '')), 'High risk');
    });
  });

  group('the Dashboard panel', () {
    Future<void> show(
      WidgetTester tester, {
      bool best = true,
      void Function(Tender)? onBid,
      List<String>? asked,
    }) async {
      await tester.binding.setSurfaceSize(const Size(360, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TenderAgentPanel(
                  tender: _tender(),
                  saved: false,
                  onSave: () {},
                  onRefresh: () async {},
                  onAsk: (q) => asked?.add(q),
                  onBid: onBid,
                  best: best,
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('it says the app chose this tender, when no card was tapped', (tester) async {
      await show(tester, onBid: (_) {});
      expect(find.text('Best match for your company'), findsOneWidget);
      expect(find.textContaining('You did not pick this one'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tapped tender is called the one you chose', (tester) async {
      await show(tester, best: false, onBid: (_) {});
      expect(find.text('The tender you chose'), findsOneWidget);
      expect(find.text('Best match for your company'), findsNothing);
    });

    testWidgets('one way on: "Want to bid on this tender?" hands the tender on', (tester) async {
      final got = <String>[];
      await show(tester, onBid: (t) => got.add(t.id));
      await tester.tap(find.byKey(const ValueKey('want-to-bid')));
      await tester.pump();
      expect(got, ['9724513374308797']);
    });

    testWidgets('the six old buttons and the "Online" mark are gone', (tester) async {
      await show(tester, onBid: (_) {});
      for (final old in quickActions.keys) {
        expect(find.text(old), findsNothing);
      }
      expect(find.text('● Online'), findsNothing);
      expect(find.text('Tender Agent'), findsOneWidget);
    });

    testWidgets('the papers are marks, not tick boxes', (tester) async {
      await show(tester, onBid: (_) {});
      expect(find.byIcon(Icons.check_box), findsNothing);
      expect(find.byIcon(Icons.check_box_outline_blank), findsNothing);
      expect(find.byIcon(Icons.check_circle), findsWidgets);
      expect(find.byIcon(Icons.remove_circle_outline), findsOneWidget);
      expect(find.text('Class 3 DSC'), findsOneWidget);
    });

    testWidgets('the question box still asks about this tender', (tester) async {
      final asked = <String>[];
      await show(tester, onBid: (_) {}, asked: asked);
      await tester.enterText(find.byType(TextField), 'Is a site visit needed?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(asked.single, contains('Is a site visit needed?'));
      expect(asked.single, contains('9724513374308797'));
    });

    testWidgets('with no way to bid given, the button is not drawn', (tester) async {
      await show(tester);
      expect(find.byKey(const ValueKey('want-to-bid')), findsNothing);
    });
  });
}
