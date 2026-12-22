import 'l10n/lang.dart' as l10n;

/// Text of the first (sign-in) page in the chosen language. `{name}` in a string is replaced from [args].
/// The language is the app's one language ([l10n.Lang], the one the language picker sets and saves): 'en' or 'hi'.
String t(String key, [Map<String, String> args = const {}]) {
  final lang = l10n.Lang.current.code;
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
    'en':
        'Upload the tender and your bid. Get a score out of 10 and see what could get you rejected, in 5 minutes.',
    'hi':
        'टेंडर और अपनी बिड अपलोड करें। 10 में से स्कोर पाएँ और देखें कि किस वजह से बिड रद्द हो सकती है, सिर्फ़ 5 मिनट में।',
  },
  'step1': {'en': 'Upload the tender paper', 'hi': 'टेंडर पेपर अपलोड करें'},
  'step2': {'en': 'Upload your technical bid', 'hi': 'अपनी टेक्निकल बिड अपलोड करें'},
  'step3': {'en': 'Get your score and fixes', 'hi': 'अपना स्कोर और सुधार पाएँ'},
  'tabEmail': {'en': 'Email', 'hi': 'ईमेल'},
  'tabMobile': {'en': 'Mobile OTP', 'hi': 'मोबाइल OTP'},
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
  'companyField': {
    'en': 'Company name (as on your GST certificate)',
    'hi': 'कंपनी का नाम (GST प्रमाणपत्र के अनुसार)',
  },
  'newUser': {'en': 'New user?', 'hi': 'नए उपयोगकर्ता?'},
  'registerCompany': {
    'en': 'Register with company details',
    'hi': 'कंपनी विवरण के साथ रजिस्टर करें',
  },
  'continue': {'en': 'Continue', 'hi': 'जारी रखें'},
  'otpSentTo': {'en': 'OTP sent to {p}', 'hi': 'OTP भेजा गया: {p}'},
  'resendIn': {'en': 'Resend in {s}', 'hi': 'दोबारा {s} में'},
  'otpNoCode': {
    'en': 'No code? Check the Spam or Blocked folder in your messages.',
    'hi': 'कोड नहीं आया? अपने मैसेज के Spam या Blocked फ़ोल्डर में देखें।',
  },
  'errOtpLimit': {
    'en': 'Too many tries. Please wait a little, or log in with email.',
    'hi': 'बहुत ज़्यादा कोशिशें हो गईं। कुछ देर रुकें, या ईमेल से लॉग इन करें।',
  },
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
  'errPhoneBad': {
    'en': 'This mobile number does not look right. Please check it.',
    'hi': 'यह मोबाइल नंबर सही नहीं लग रहा। कृपया जाँचें।',
  },
  'errOtpTooMany': {
    'en': 'Too many OTP requests. Please wait a little while and try again.',
    'hi': 'OTP के बहुत अनुरोध हो गए। कुछ देर रुककर फिर कोशिश करें।',
  },
  'errOtpWrong': {
    'en': 'Wrong OTP. Please check the code and try again.',
    'hi': 'गलत OTP। कोड जाँचकर फिर कोशिश करें।',
  },
  'errOtpExpired': {
    'en': 'This OTP has expired. Tap Resend OTP to get a new one.',
    'hi': 'यह OTP समाप्त हो गया। नया पाने के लिए "दोबारा भेजें" दबाएँ।',
  },
  'errOtpNetwork': {
    'en': 'Could not reach the OTP service. Please check your internet and try again.',
    'hi': 'OTP सेवा तक नहीं पहुँच सके। इंटरनेट जाँचकर फिर कोशिश करें।',
  },
  'errOtpDisabled': {
    'en': 'This number cannot sign in. Please contact your admin.',
    'hi': 'यह नंबर साइन इन नहीं कर सकता। कृपया एडमिन से संपर्क करें।',
  },
  'errOtpCaptcha': {
    'en': 'We could not confirm you are not a robot. Please try again.',
    'hi': 'हम पुष्टि नहीं कर सके कि आप रोबोट नहीं हैं। फिर कोशिश करें।',
  },
  'errOtpTimeout': {
    'en': 'The OTP service did not answer in time. Please try again.',
    'hi': 'OTP सेवा ने समय पर जवाब नहीं दिया। फिर कोशिश करें।',
  },
  'errOtpService': {
    'en': 'The OTP service is not working right now. Please try again in a few minutes, or contact your admin.',
    'hi': 'OTP सेवा अभी काम नहीं कर रही। कुछ मिनट बाद फिर कोशिश करें, या एडमिन से संपर्क करें।',
  },
  'sending': {'en': 'Sending OTP...', 'hi': 'OTP भेजा जा रहा है...'},
  'checking': {'en': 'Checking OTP...', 'hi': 'OTP जाँचा जा रहा है...'},
};