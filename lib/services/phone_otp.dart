import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../firebase_options.dart';

/// Something the visitor can fix or should know. [key] is a text key of strings.dart (shown in the chosen language).
class PhoneOtpException implements Exception {
  PhoneOtpException(this.key);
  final String key;
  @override
  String toString() => key;
}

/// The OTP, the same way as on the website: Firebase Phone Authentication makes, texts and checks the code. The app
/// only keeps the proof Firebase gives (an ID token) and hands it to the server, which signs the account in.
///
/// It runs on its own small Firebase app ("phone-otp") so that confirming the number does not sign the phone in
/// as a different user; the real sign-in (the account of the number) is done afterwards with the server's token.
class PhoneOtp {
  PhoneOtp({this._auth});

  FirebaseAuth? _auth;
  String? _verificationId;
  int? _resendToken;
  String? _tokenFor; // the number [_resendToken] was given for: Firebase's resend ticket is good for that number only

  Future<FirebaseAuth> _phoneAuth() async {
    final ready = _auth;
    if (ready != null) return ready;
    FirebaseApp app;
    try {
      app = Firebase.app('phone-otp');
    } catch (_) {
      app = await Firebase.initializeApp(
        name: 'phone-otp',
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    return _auth = FirebaseAuth.instanceFor(app: app);
  }

  /// Firebase texts a 6-digit code to [phone] (with the country code: "+919876543210"). Asking again uses
  /// Firebase's resend token, so "Resend OTP" sends a new code to the same number.
  ///
  /// When the phone reads the SMS by itself (Android does this for the app's own SMS), [onAutoCode] is given the
  /// 6 digits so the page can fill the code box. The code is still checked by Firebase only when the visitor
  /// taps Continue.
  Future<void> send(String phone, {void Function(String code)? onAutoCode}) async {
    if (kIsWeb) throw PhoneOtpException('errOtpService'); // the SMS check works in the phone app only
    final auth = await _phoneAuth();
    final done = Completer<void>();
    try {
      await auth.verifyPhoneNumber(
        phoneNumber: phone,
        timeout: const Duration(seconds: 60),
        forceResendingToken: _tokenFor == phone ? _resendToken : null,
        // Some phones read the SMS by themselves: the code is handed to the page, which fills the code box.
        verificationCompleted: (credential) {
          final code = credential.smsCode;
          if (code != null && code.length == 6) onAutoCode?.call(code);
        },
        verificationFailed: (e) {
          if (!done.isCompleted) done.completeError(PhoneOtpException(keyFor(e.code)));
        },
        codeSent: (id, token) {
          _verificationId = id;
          _resendToken = token;
          _tokenFor = phone;
          if (!done.isCompleted) done.complete();
        },
        codeAutoRetrievalTimeout: (id) => _verificationId ??= id,
      );
      await done.future.timeout(
        const Duration(seconds: 75),
        onTimeout: () => throw PhoneOtpException('errOtpTimeout'),
      );
    } on FirebaseAuthException catch (e) {
      throw PhoneOtpException(keyFor(e.code));
    }
  }

  /// Forgets the code that was sent (and its resend ticket): the visitor changed the number, so the next "Send OTP"
  /// starts again from nothing.
  void forget() {
    _verificationId = null;
    _resendToken = null;
    _tokenFor = null;
  }

  /// Checks the code the visitor typed. Returns Firebase's proof (an ID token) that this number was just confirmed.
  Future<String> verify(String code) async {
    final id = _verificationId;
    if (id == null) throw PhoneOtpException('errSendOtp');
    final auth = await _phoneAuth();
    try {
      final result = await auth.signInWithCredential(
        PhoneAuthProvider.credential(verificationId: id, smsCode: code.trim()),
      );
      final proof = await result.user?.getIdToken(true);
      await auth.signOut(); // this helper app is not the phone's sign-in
      if (proof == null) throw PhoneOtpException('errOtpService');
      return proof;
    } on FirebaseAuthException catch (e) {
      throw PhoneOtpException(keyFor(e.code));
    }
  }

  /// The text key for a Firebase error code (the same sentences as on the website). A code not listed here is a
  /// problem of the OTP service itself (switched off, domain or app not authorised, quota...), not the visitor's.
  static String keyFor(String code) {
    switch (code) {
      case 'invalid-phone-number':
      case 'missing-phone-number':
        return 'errPhoneBad';
      case 'too-many-requests':
        return 'errOtpTooMany';
      case 'invalid-verification-code':
      case 'missing-verification-code':
        return 'errOtpWrong';
      case 'code-expired':
      case 'session-expired':
        return 'errOtpExpired';
      case 'network-request-failed':
        return 'errOtpNetwork';
      case 'user-disabled':
        return 'errOtpDisabled';
      case 'captcha-check-failed':
        return 'errOtpCaptcha';
      default:
        return 'errOtpService';
    }
  }
}
