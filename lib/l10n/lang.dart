import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'hi.dart';

/// The two languages the app speaks.
enum AppLang {
  en('en', 'English'),
  hi('hi', 'हिन्दी');

  const AppLang(this.code, this.nativeName);

  /// Short code, also sent to the server as `Accept-Language`.
  final String code;

  /// The language's own name, shown on the language picker.
  final String nativeName;
}

/// Which language the person picked. `null` until they choose on first launch.
///
/// Every screen text goes through [tr] / `TrText`, which read [Lang.current], so changing
/// the language here re-draws the whole app at once.
class Lang {
  Lang._();

  static const _prefsKey = 'app_language';

  static final ValueNotifier<AppLang?> notifier = ValueNotifier<AppLang?>(null);

  /// The language in use (English until a choice is made).
  static AppLang get current => notifier.value ?? AppLang.en;

  static bool get isHindi => current == AppLang.hi;

  /// Whether the person has already picked a language.
  static bool get chosen => notifier.value != null;

  /// Reads the saved choice. Never throws: if storage fails, the picker simply shows again.
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      for (final l in AppLang.values) {
        if (l.code == saved) notifier.value = l;
      }
    } catch (_) {}
  }

  /// Switches the app to [lang] at once and remembers it for next time.
  static Future<void> set(AppLang lang) async {
    notifier.value = lang;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, lang.code);
    } catch (_) {}
  }
}

/// Translates [en] (the English text, which is also the lookup key) into the chosen language.
///
/// `{name}` placeholders are filled from [args]:
/// `tr('Step {n} of 2', {'n': 1})`. A text with no translation stays in English.
String tr(String en, [Map<String, Object?>? args]) {
  var text = Lang.isHindi ? (hiStrings[en] ?? en) : en;
  if (args != null) {
    args.forEach((key, value) => text = text.replaceAll('{$key}', '$value'));
  }
  return text;
}
