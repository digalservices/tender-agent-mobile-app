import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/l10n/l10n.dart';
import 'package:tender_agent_mobile/services/chat_controller.dart';
import 'package:tender_agent_mobile/widgets/confirm_logout.dart';
import 'package:tender_agent_mobile/widgets/scroll_box.dart';

/// 29 Dec: the tenders of "Find best tenders for me" sit in a short box that scrolls, ONE tender is chosen at a
/// time, and "Log out?" names the account (email and mobile number).
Widget _page(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

List<Widget> _rows(int n) => [
  for (var i = 1; i <= n; i++) SizedBox(height: 100, child: Text('row $i', key: ValueKey('row-$i'))),
];

void main() {
  group('the box of tenders', () {
    testWidgets('three rows or fewer: no box, every row is on the page', (t) async {
      await t.pumpWidget(_page(ScrollBox(children: _rows(3))));
      expect(find.byKey(const ValueKey('scroll-box')), findsNothing);
      expect(find.byType(Scrollbar), findsNothing);
      for (var i = 1; i <= 3; i++) {
        expect(find.byKey(ValueKey('row-$i')), findsOneWidget);
      }
    });

    testWidgets('four rows or more: a box of about three and a half rows, with its scroll bar', (t) async {
      await t.pumpWidget(_page(ScrollBox(children: _rows(12))));
      await t.pumpAndSettle();
      final box = find.byKey(const ValueKey('scroll-box'));
      expect(box, findsOneWidget);
      expect(t.getSize(box).height, 340); // not twelve rows tall
      expect(t.widget<Scrollbar>(find.byType(Scrollbar)).thumbVisibility, isTrue);
      // the fourth row is cut by the box's edge: it is plain that the list goes on
      final boxBottom = t.getBottomLeft(box).dy;
      expect(t.getTopLeft(find.byKey(const ValueKey('row-4'))).dy, lessThan(boxBottom));
      expect(t.getBottomLeft(find.byKey(const ValueKey('row-4'))).dy, greaterThan(boxBottom));
    });

    testWidgets('the last row is reached by scrolling inside the box', (t) async {
      await t.pumpWidget(_page(ScrollBox(children: _rows(12))));
      await t.pumpAndSettle();
      await t.drag(find.byKey(const ValueKey('row-2')), const Offset(0, -2000));
      await t.pumpAndSettle();
      final box = find.byKey(const ValueKey('scroll-box'));
      final last = find.byKey(const ValueKey('row-12'));
      expect(last, findsOneWidget);
      expect(t.getBottomLeft(last).dy, lessThanOrEqualTo(t.getBottomLeft(box).dy));
      expect(t.getSize(box).height, 340); // the box itself did not grow
    });
  });

  group('one tender at a time', () {
    test('a new tick takes the place of the one before it', () {
      final chat = ChatController();
      chat.toggle(2, 'A', true);
      chat.toggle(2, 'B', true);
      expect(chat.selected, {
        2: {'B'},
      });
    });

    test('a tick in another answer unticks the first answer', () {
      final chat = ChatController();
      chat.toggle(2, 'A', true);
      chat.toggle(5, 'C', true);
      expect(chat.selected, {
        5: {'C'},
      });
    });

    test('tapping the ticked tender unticks it', () {
      final chat = ChatController();
      var told = 0;
      chat.addListener(() => told++);
      chat.toggle(2, 'A', true);
      chat.toggle(2, 'A', false);
      expect(chat.selected, isEmpty);
      expect(told, 2);
    });
  });

  group('Log out? names the account', () {
    Future<void> open(WidgetTester t, {String? account, String? phone}) async {
      await t.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => confirmLogout(context, () {}, account: account, phone: phone),
            child: const Text('out'),
          ),
        ),
      ));
      await t.tap(find.text('out'));
      await t.pumpAndSettle();
    }

    testWidgets('the email and the mobile number are both shown', (t) async {
      await open(t, account: 'info@digalsolutions.com', phone: ' 8458066713 ');
      expect(t.widget<Text>(find.byKey(const ValueKey('logout-account'))).data, 'info@digalsolutions.com');
      final phone = t.widget<TrText>(find.byKey(const ValueKey('logout-phone')));
      expect(phone.data, 'Mobile: {n}');
      expect(phone.args, {'n': '8458066713'});
    });

    testWidgets('no number saved: the email alone', (t) async {
      await open(t, account: 'info@digalsolutions.com', phone: '');
      expect(find.byKey(const ValueKey('logout-account')), findsOneWidget);
      expect(find.byKey(const ValueKey('logout-phone')), findsNothing);
    });

    testWidgets('an account that IS the number does not say it twice', (t) async {
      await open(t, account: '+91 84580 66713', phone: '+91 84580 66713');
      expect(find.byKey(const ValueKey('logout-account')), findsOneWidget);
      expect(find.byKey(const ValueKey('logout-phone')), findsNothing);
    });

    testWidgets('nothing known: only the question', (t) async {
      await open(t);
      expect(find.byKey(const ValueKey('logout-dialog')), findsOneWidget);
      expect(find.byKey(const ValueKey('logout-account')), findsNothing);
      expect(find.byKey(const ValueKey('logout-phone')), findsNothing);
    });
  });
}
