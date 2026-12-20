import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tender_agent_mobile/models/bid_check.dart';
import 'package:tender_agent_mobile/services/api_client.dart';
import 'package:tender_agent_mobile/widgets/bid_report_view.dart';
import 'package:tender_agent_mobile/widgets/fix_issues_sheet.dart';

class PayApi extends ApiClient {
  PayApi({this.paid = false, this.configured = true, this.testMode = false, this.hasReport = true});
  bool paid, configured, testMode, hasReport;
  bool paidAfterConfirm = false; // the next confirm finds the payment
  Object? statusError;
  final calls = <String>[];

  FixStatus get _s => FixStatus(
    hasReport: hasReport,
    paid: paid,
    priceText: '₹1,000',
    configured: configured,
    testMode: testMode,
  );

  @override
  Future<FixStatus> fixStatus() async {
    calls.add('status');
    if (statusError != null) throw statusError!;
    return _s;
  }

  @override
  Future<FixLink> fixPay() async {
    calls.add('pay');
    if (paid) return FixLink(paid: true, id: '', url: '');
    return FixLink(paid: false, id: 'plink_1', url: 'https://rzp.io/i/x');
  }

  @override
  Future<FixStatus> fixConfirm([String? id]) async {
    calls.add('confirm:$id');
    if (paidAfterConfirm) paid = true;
    return _s;
  }
}

Widget _sheet(PayApi api, UrlLauncher launch) =>
    MaterialApp(home: Scaffold(body: FixIssuesSheet(api: api, launch: launch)));

Map<String, dynamic> _report({int wrong = 1}) => {
  'tender': {'title': 'Water supply O&M', 'authority': 'RWSS', 'closing_date': '12 Dec'},
  'summary': {
    'score': 47, 'total': 4, 'done': 4 - wrong, 'wrong': wrong, 'missing': 0, 'unclear': 0,
    'risk_count': 0, 'groups': <String, dynamic>{},
  },
  'steps': <dynamic>[],
};

void main() {
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
  }

  group('Fix issues sheet', () {
    testWidgets('shows the price (GST included) and a Pay button', (tester) async {
      phone(tester);
      await tester.pumpWidget(_sheet(PayApi(), (_) async => true));
      await tester.pumpAndSettle();
      expect(find.textContaining('₹1,000 for this bid check (GST included)'), findsOneWidget);
      expect(find.text('Pay ₹1,000'), findsOneWidget);
      expect(find.byKey(const ValueKey('fix-test')), findsNothing);
    });

    testWidgets('Pay opens the payment page, and the check button finds the payment', (tester) async {
      phone(tester);
      final api = PayApi();
      final opened = <Uri>[];
      await tester.pumpWidget(_sheet(api, (u) async { opened.add(u); return true; }));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('fix-pay')));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse('https://rzp.io/i/x')]);
      expect(find.byKey(const ValueKey('fix-check')), findsOneWidget);
      // not paid yet
      await tester.tap(find.byKey(const ValueKey('fix-check')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fix-not-yet')), findsOneWidget);
      expect(find.byKey(const ValueKey('fix-paid')), findsNothing);
      // now paid
      api.paidAfterConfirm = true;
      await tester.tap(find.byKey(const ValueKey('fix-check')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fix-paid')), findsOneWidget);
      expect(find.byKey(const ValueKey('fix-pay')), findsNothing);
      expect(api.calls, containsAllInOrder(['status', 'pay', 'confirm:plink_1', 'confirm:plink_1']));
    });

    testWidgets('after Pay the sheet looks for the payment by itself, and stops once it is paid', (tester) async {
      phone(tester);
      final api = PayApi();
      await tester.pumpWidget(_sheet(api, (_) async => true));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('fix-pay')));
      await tester.pumpAndSettle();
      expect(find.textContaining('the app comes back by itself'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(seconds: 4));
      expect(api.calls.where((c) => c == 'confirm:plink_1').length, 2);
      expect(find.byKey(const ValueKey('fix-paid')), findsNothing);
      expect(find.byKey(const ValueKey('fix-not-yet')), findsNothing); // quiet: no message while waiting
      api.paidAfterConfirm = true;
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fix-paid')), findsOneWidget);
      final seen = api.calls.length;
      await tester.pump(const Duration(seconds: 12));
      expect(api.calls.length, seen); // no more looking once paid
    });

    testWidgets('a check that is already paid says so and offers no payment', (tester) async {
      phone(tester);
      await tester.pumpWidget(_sheet(PayApi(paid: true), (_) async => true));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fix-paid')), findsOneWidget);
      expect(find.byKey(const ValueKey('fix-continue')), findsOneWidget);
      expect(find.byKey(const ValueKey('fix-pay')), findsNothing);
    });

    testWidgets('the server finding it paid when Pay is pressed shows Payment received', (tester) async {
      phone(tester);
      final api = PayApi();
      var opened = false;
      await tester.pumpWidget(_sheet(api, (_) async { opened = true; return true; }));
      await tester.pumpAndSettle();
      api.paid = true; // paid elsewhere (for example on the website) after the sheet opened
      await tester.tap(find.byKey(const ValueKey('fix-pay')));
      await tester.pumpAndSettle();
      expect(opened, isFalse);
      expect(find.byKey(const ValueKey('fix-paid')), findsOneWidget);
    });

    testWidgets('test mode shows the test card note', (tester) async {
      phone(tester);
      await tester.pumpWidget(_sheet(PayApi(testMode: true), (_) async => true));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fix-test')), findsOneWidget);
      expect(find.textContaining('5267 3181 8797 5449'), findsOneWidget);
    });

    testWidgets('payment not set up on the server is never free: no Pay button', (tester) async {
      phone(tester);
      await tester.pumpWidget(_sheet(PayApi(configured: false), (_) async => true));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fix-not-set-up')), findsOneWidget);
      expect(find.byKey(const ValueKey('fix-pay')), findsNothing);
    });

    testWidgets('a phone that cannot open the browser says so', (tester) async {
      phone(tester);
      await tester.pumpWidget(_sheet(PayApi(), (_) async => false));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('fix-pay')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fix-error')), findsOneWidget);
    });

    testWidgets('a server error is shown and can be retried', (tester) async {
      phone(tester);
      final api = PayApi()..statusError = ApiException('Could not check your payment. Please try again.');
      await tester.pumpWidget(_sheet(api, (_) async => true));
      await tester.pumpAndSettle();
      expect(find.text('Could not check your payment. Please try again.'), findsOneWidget);
      api.statusError = null;
      await tester.tap(find.byKey(const ValueKey('fix-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fix-pay')), findsOneWidget);
    });

    testWidgets('no result yet: nothing to pay for', (tester) async {
      phone(tester);
      await tester.pumpWidget(_sheet(PayApi(hasReport: false), (_) async => true));
      await tester.pumpAndSettle();
      expect(find.text('There is no bid check to fix yet.'), findsOneWidget);
      expect(find.byKey(const ValueKey('fix-pay')), findsNothing);
    });
  });

  group('Fix issues button on the report', () {
    testWidgets('is at the bottom when something needs fixing, and Check another bid stays at the top only', (tester) async {
      phone(tester);
      var fix = 0, again = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BidReportView(report: BidReport.fromJson(_report()), onAgain: () => again++, onFix: () => fix++),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('check-another-top')), findsOneWidget);
      expect(find.byKey(const ValueKey('check-another')), findsNothing);
      await tester.scrollUntilVisible(find.byKey(const ValueKey('fix-issues')), 400,
          scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)));
      await tester.tap(find.byKey(const ValueKey('fix-issues')));
      expect(fix, 1);
      await tester.tap(find.byKey(const ValueKey('check-another-top')));
      expect(again, 1);
    });

    testWidgets('is not offered when nothing needs fixing', (tester) async {
      phone(tester);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: BidReportView(report: BidReport.fromJson(_report(wrong: 0)), onAgain: () {}, onFix: () {}),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fix-issues')), findsNothing);
    });
  });
}
