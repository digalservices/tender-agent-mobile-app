import 'package:flutter/foundation.dart';

/// The app language: 'en' or 'hi'. Change it with `AppLang.code.value = 'hi'`.
class AppLang {
  static final code = ValueNotifier<String>('en');
}

/// Text in the chosen language. `{name}` in a string is replaced from [args].
String t(String key, [Map<String, String> args = const {}]) {
  final lang = AppLang.code.value;
  var s = _strings[key]?[lang] ?? _strings[key]?['en'] ?? key;
  args.forEach((k, v) => s = s.replaceAll('{$k}', v));
  return s;
}

const _strings = <String, Map<String, String>>{
  'badge': {'en': 'Free bid check', 'hi': 'मुफ़्त बिड जाँच'},
  'headline': {
    'en': 'Check your bid before you submit',
    'hi': 'जमा करने से पहले अपनी बिड जाँचें',
  },
  'sub': {
    'en': 'Get a score out of 10 in 5 minutes.',
    'hi': '5 मिनट में 10 में से स्कोर पाएँ।',
  },
  'step1': {'en': 'Upload tender', 'hi': 'टेंडर अपलोड करें'},
  'step2': {'en': 'Upload your bid', 'hi': 'अपनी बिड अपलोड करें'},
  'step3': {'en': 'Get score and fixes', 'hi': 'स्कोर और सुधार पाएँ'},
  'tabEmail': {'en': 'Email', 'hi': 'ईमेल'},
  'tabMobile': {'en': 'Mobile', 'hi': 'मोबाइल'},
  'email': {'en': 'Email', 'hi': 'ईमेल'},
  'password': {'en': 'Password', 'hi': 'पासवर्ड'},
  'login': {'en': 'Log in', 'hi': 'लॉग इन'},
  'forgot': {'en': 'Forgot password?', 'hi': 'पासवर्ड भूल गए?'},
  'mobileNumber': {'en': 'Mobile number', 'hi': 'मोबाइल नंबर'},
  'sendOtp': {'en': 'Send OTP', 'hi': 'OTP भेजें'},
  'resendOtp': {'en': 'Resend OTP', 'hi': 'दोबारा भेजें'},
  'otp': {'en': 'OTP', 'hi': 'OTP'},
  'otpHint': {'en': '6-digit code', 'hi': '6 अंकों का कोड'},
  'company': {'en': 'Company name', 'hi': 'कंपनी का नाम'},
  'companyHint': {
    'en': 'As on your GST certificate',
    'hi': 'GST प्रमाणपत्र के अनुसार',
  },
  'continue': {'en': 'Continue', 'hi': 'जारी रखें'},
  'otpSentTo': {'en': 'OTP sent to {p}', 'hi': 'OTP भेजा गया: {p}'},
  'welcomeBack': {
    'en': 'Welcome back. Just enter the OTP.',
    'hi': 'वापसी पर स्वागत है। बस OTP डालें।',
  },
  'freePlan': {
    'en': '3 free checks every month.',
    'hi': 'हर महीने 3 मुफ़्त जाँच।',
  },
  'newHere': {'en': 'New to Tender Agent?', 'hi': 'Tender Agent पर नए हैं?'},
  'create': {'en': 'Create a company account', 'hi': 'कंपनी खाता बनाएँ'},
  'privacy': {
    'en': 'Private. Files are deleted after the check.',
    'hi': 'निजी। जाँच के बाद फ़ाइलें हटा दी जाती हैं।',
  },
  'errEmail': {'en': 'Enter a valid email.', 'hi': 'सही ईमेल डालें।'},
  'errPassword': {'en': 'Enter your password.', 'hi': 'पासवर्ड डालें।'},
  'errEmailFirst': {
    'en': 'Enter your email first.',
    'hi': 'पहले अपना ईमेल डालें।',
  },
  'resetSent': {
    'en': 'Reset link sent to {e}.',
    'hi': '{e} पर रीसेट लिंक भेजा गया।',
  },
  'errSendOtp': {'en': 'Tap Send OTP first.', 'hi': 'पहले OTP भेजें दबाएँ।'},
  'errCompany': {'en': 'Enter your company name.', 'hi': 'कंपनी का नाम डालें।'},
  'errOtp': {'en': 'Enter the 6-digit OTP.', 'hi': '6 अंकों का OTP डालें।'},
  'sending': {'en': 'Sending OTP...', 'hi': 'OTP भेजा जा रहा है...'},
  'checking': {'en': 'Checking OTP...', 'hi': 'OTP जाँचा जा रहा है...'},
};