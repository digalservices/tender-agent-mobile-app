import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tender_agent_mobile/l10n/hi.dart';
import 'package:tender_agent_mobile/l10n/l10n.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Lang.load();
  });

  test('English passes through and fills placeholders', () async {
    await Lang.set(AppLang.en);
    expect(tr('Save changes'), 'Save changes');
    expect(tr('{n} steps', {'n': 3}), '3 steps');
  });

  test('Hindi lookup, placeholders and fallback', () async {
    await Lang.set(AppLang.hi);
    expect(tr('Save changes'), hiStrings['Save changes']);
    expect(tr('{n} steps', {'n': 3}), '3 चरण');
    expect(tr('A string with no translation'), 'A string with no translation');
  });

  test('every Hindi entry keeps the English placeholders', () {
    final ph = RegExp(r'\{(\w+)\}');
    hiStrings.forEach((en, hi) {
      final a = ph.allMatches(en).map((m) => m.group(1)).toSet();
      final b = ph.allMatches(hi).map((m) => m.group(1)).toSet();
      expect(b, a, reason: en);
    });
  });

  testWidgets('TrText rebuilds when the language changes', (t) async {
    await Lang.set(AppLang.en);
    await t.pumpWidget(const MaterialApp(home: TrText('Save changes')));
    expect(find.text('Save changes'), findsOneWidget);
    await Lang.set(AppLang.hi);
    await t.pump();
    expect(find.text(hiStrings['Save changes']!), findsOneWidget);
  });
}
