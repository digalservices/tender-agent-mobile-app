import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tender_agent_mobile/l10n/l10n.dart';
import 'package:tender_agent_mobile/strings.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the sign-in page follows the one app language', () async {
    await Lang.set(AppLang.en);
    expect(t('login'), 'Log in');
    await Lang.set(AppLang.hi);
    expect(t('login'), 'लॉग इन');
    await Lang.set(AppLang.en);
  });

  test('the language picked is remembered for the next start', () async {
    await Lang.set(AppLang.hi);
    Lang.notifier.value = null; // (as if the app had been closed)
    await Lang.load();
    expect(Lang.current, AppLang.hi);
    expect(Lang.chosen, isTrue);
    await Lang.set(AppLang.en);
  });
}
