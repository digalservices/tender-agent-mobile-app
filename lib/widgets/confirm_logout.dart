import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// Asks "Log out?" and only calls [onConfirm] when the user says yes.
/// [afterOtp]: a mobile-OTP account signs in again with a new OTP.
/// [checkRunning]: a bid check is running; it carries on at the server.
/// [account]: the number or email being signed out; it is shown above the question.
Future<void> confirmLogout(
  BuildContext context,
  VoidCallback onConfirm, {
  bool afterOtp = false,
  bool checkRunning = false,
  String? account,
}) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const ValueKey('logout-dialog'),
      title: const TrText('Log out?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (account != null && account.trim().isNotEmpty) ...[
            Text(
              account,
              key: const ValueKey('logout-account'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 8),
          ],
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
