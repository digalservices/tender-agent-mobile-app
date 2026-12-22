import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tender_agent_mobile/l10n/l10n.dart';
import 'package:tender_agent_mobile/screens/auth_page.dart';
import 'package:tender_agent_mobile/services/api_client.dart';
import 'package:tender_agent_mobile/services/auth_service.dart';
import 'package:tender_agent_mobile/services/phone_otp.dart';
import 'package:tender_agent_mobile/strings.dart';

/// The mobile sign-in after "Send OTP":
///  - changing the number starts the page again (button "Send OTP", no "OTP sent to ..." line, no code box) and the
///    resend ticket of the old number is forgotten (it is good for that number only);
///  - the button is off for 30 seconds and counts down ("Resend in 28s");
///  - a number may be sent 4 OTPs (the first and 3 resends), then it waits 10 minutes;
///  - the code box says where to look when no code comes, and is filled when the phone reads the SMS by itself.
/// The page's clock is [clock], which the tests move forward together with the fake time of the test.
class _Auth implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Api extends ApiClient {
  @override
  Future<({String phone, bool returning})> checkPhone(String phone) async =>
      (phone: '+91 $phone', returning: false);
}

class _Otp extends PhoneOtp {
  _Otp() : super();
  final sent = <String>[];
  int forgotten = 0;

  /// When set, the "phone" reads the SMS by itself and gives this code to the page.
  String? autoCode;

  @override
  Future<void> send(String phone, {void Function(String code)? onAutoCode}) async {
    sent.add(phone);
    final code = autoCode;
    if (code != null) onAutoCode?.call(code);
  }

  @override
  void forget() => forgotten++;
}

DateTime clock = DateTime(2026, 12, 22, 12);

void main() {
  setUp(() {
    clock = DateTime(2026, 12, 22, 12);
    SharedPreferences.setMockInitialValues({});
  });

  Future<_Otp> open(WidgetTester tester) async {
    await Lang.set(AppLang.en);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 915);
    addTearDown(tester.view.reset);
    final otp = _Otp();
    await tester.pumpWidget(
      MaterialApp(
        home: AuthPage(
          auth: _Auth(),
          onSignUp: () {},
          api: _Api(),
          phoneOtp: otp,
          now: () => clock,
        ),
      ),
    );
    return otp;
  }

  // (pumpAndSettle would never finish while the once-a-second countdown is running, so a few short pumps are used.)
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  /// [seconds] go by, for the page's clock and for the test's timers.
  Future<void> wait(WidgetTester tester, int seconds) async {
    clock = clock.add(Duration(seconds: seconds));
    await tester.pump(Duration(seconds: seconds));
  }

  /// Takes the page down, so that no timer is left running at the end of the test.
  Future<void> close(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  Future<void> sendTo(WidgetTester tester, String number) async {
    await tester.enterText(find.byType(TextField).first, number);
    await tester.tap(find.text(t('sendOtp')));
    await settle(tester);
  }

  OutlinedButton buttonWith(WidgetTester tester, String label) =>
      tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, label));

  testWidgets('a new number after Send OTP starts again from Send OTP', (tester) async {
    final otp = await open(tester);
    final number = find.byType(TextField).first;

    await sendTo(tester, '9348027883');
    expect(otp.sent, ['+919348027883']);
    expect(find.text(t('resendIn', {'s': '30s'})), findsOneWidget);
    expect(find.textContaining('93480'), findsWidgets);

    await tester.enterText(number, '7008020968');
    await tester.pump();
    expect(find.text(t('sendOtp')), findsOneWidget); // (not "Resend OTP", and no wait: it is a new number)
    expect(find.text(t('resendOtp')), findsNothing);
    expect(find.textContaining('Resend in'), findsNothing);
    expect(find.textContaining('OTP sent'), findsNothing); // (the old number's line is gone)
    expect(find.text(t('otpNoCode')), findsNothing);
    expect(buttonWith(tester, t('sendOtp')).onPressed, isNotNull);
    expect(otp.forgotten, greaterThan(0));

    await tester.tap(find.text(t('sendOtp')));
    await settle(tester);
    expect(otp.sent, ['+919348027883', '+917008020968']);
    expect(find.text(t('resendIn', {'s': '30s'})), findsOneWidget);
    await close(tester);
  });

  testWidgets('Resend OTP for the same number, after the wait, keeps the page as it is', (tester) async {
    final otp = await open(tester);
    await sendTo(tester, '9348027883');
    final before = otp.forgotten;
    await wait(tester, 31);
    expect(find.text(t('resendOtp')), findsOneWidget);
    await tester.tap(find.text(t('resendOtp')));
    await settle(tester);
    expect(otp.sent, ['+919348027883', '+919348027883']);
    expect(otp.forgotten, before);
    await close(tester);
  });

  testWidgets('after the OTP is sent the button is off and counts down, then comes on', (tester) async {
    await open(tester);
    await sendTo(tester, '9348027883');
    expect(buttonWith(tester, 'Resend in 30s').onPressed, isNull);

    await wait(tester, 12);
    expect(find.text('Resend in 18s'), findsOneWidget);
    expect(buttonWith(tester, 'Resend in 18s').onPressed, isNull);

    await wait(tester, 19);
    expect(find.textContaining('Resend in'), findsNothing);
    expect(buttonWith(tester, t('resendOtp')).onPressed, isNotNull);
    await close(tester);
  });

  testWidgets('a number gets 4 OTPs, then waits 10 minutes; another number is not held back', (tester) async {
    final otp = await open(tester);
    await sendTo(tester, '9348027883'); // the first
    for (var i = 0; i < 3; i++) {
      // three resends
      await wait(tester, 31);
      await tester.tap(find.text(t('resendOtp')));
      await settle(tester);
    }
    expect(otp.sent.length, 4);
    expect(find.text(t('errOtpLimit')), findsOneWidget);
    expect(find.text('Resend in 10:00'), findsOneWidget);
    expect(buttonWith(tester, 'Resend in 10:00').onPressed, isNull);

    await wait(tester, 301); // (the 30 seconds are long over, but the 10 minutes are not)
    expect(find.text('Resend in 4:59'), findsOneWidget);
    expect(find.text(t('errOtpLimit')), findsOneWidget);

    // Another number starts fresh; coming back to the first one finds it still waiting.
    await tester.enterText(find.byType(TextField).first, '7008020968');
    await tester.pump();
    expect(find.text(t('errOtpLimit')), findsNothing);
    expect(buttonWith(tester, t('sendOtp')).onPressed, isNotNull);
    await tester.enterText(find.byType(TextField).first, '9348027883');
    await tester.pump();
    expect(find.text(t('errOtpLimit')), findsOneWidget);
    expect(buttonWith(tester, t('sendOtp')).onPressed, isNull);

    await wait(tester, 299); // the 10 minutes are over
    expect(find.text(t('errOtpLimit')), findsNothing);
    expect(buttonWith(tester, t('sendOtp')).onPressed, isNotNull);
    await tester.tap(find.text(t('sendOtp')));
    await settle(tester);
    expect(otp.sent.length, 5);
    expect(find.text(t('resendIn', {'s': '30s'})), findsOneWidget); // (counting from the start again)
    await close(tester);
  });

  testWidgets('the code box says where to look when no code comes', (tester) async {
    await open(tester);
    expect(find.text(t('otpNoCode')), findsNothing);
    await sendTo(tester, '9348027883');
    expect(find.text(t('otpNoCode')), findsOneWidget);
    await close(tester);
  });

  testWidgets('when the phone reads the SMS by itself the code box is filled', (tester) async {
    final otp = await open(tester);
    otp.autoCode = '482913';
    await sendTo(tester, '9348027883');
    final codeBox = tester.widget<TextField>(find.byType(TextField).at(1));
    expect(codeBox.controller!.text, '482913');
    await close(tester);
  });
}
