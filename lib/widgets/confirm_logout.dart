import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// Asks "Log out?" and only calls [onConfirm] when the user says yes.
/// [afterOtp]: a mobile-OTP account signs in again with a new OTP.
/// [checkRunning]: a bid check is running; it carries on at the server.
/// [account]: the number or email being signed out; it is shown above the question.
/// [phone]: the company's mobile number, shown under an email account (left out when it is the account itself).
Future<void> confirmLogout(
  BuildContext context,
  VoidCallback onConfirm, {
  bool afterOtp = false,
  bool checkRunning = false,
  String? account,
  String? phone,
}) async {
  final who = (account ?? '').trim();
  final number = (phone ?? '').trim();
  final sure = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const ValueKey('logout-dialog'),
      title: const TrText('Log out?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (who.isNotEmpty)
            Text(
              who,
              key: const ValueKey('logout-account'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          if (number.isNotEmpty && number != who)
            Padding(
              padding: EdgeInsets.only(top: who.isEmpty ? 0 : 2),
              child: TrText(
                'Mobile: {n}',
                args: {'n': number},
                key: const ValueKey('logout-phone'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          if (who.isNotEmpty || number.isNotEmpty) const SizedBox(height: 8),
          TrText(
            checkRunning
                ? 'Your check keeps running. The result will be here when you sign in again.'
                : afterOtp
                    ? 'You will need to sign in again with a new OTP.'
                    : 'You will need to sign in again.',
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const ValueKey('logout-cancel'),
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const TrText('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('logout-confirm'),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const TrText('Log out'),
        ),
      ],
    ),
  );
  if (sure == true) onConfirm();
}
