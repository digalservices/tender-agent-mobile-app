import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme.dart';

/// The orange used for the chosen language, the same as on the sign-in page.
const _orange = Color(0xFFF4A259);

/// The top row of the signed-in Bid Check pages, with the same look as the sign-in page:
/// "Tender Mitra", the orange EN | हिं switch, and the round account button (the account's number and Sign out).
class MitraHeader extends StatelessWidget {
  const MitraHeader({super.key, required this.onSignOut, this.account});

  final VoidCallback onSignOut;

  /// The phone number (or email) of the account that is signed in; it is shown in the account button's menu.
  final String? account;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 14, 6),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Tender Mitra',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.navy,
                fontSize: 20.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const MitraLangSwitch(),
          const SizedBox(width: 10),
          MitraAccountButton(account: account, onSignOut: onSignOut),
        ],
      ),
    );
  }
}

/// "+918458066713" -> "+91 84580 66713". Anything else (another country, an email) is shown as it is.
String prettyPhone(String raw) {
  final t = raw.trim();
  final m = RegExp(r'^\+91\s?(\d{5})\s?(\d{5})$').firstMatch(t);
  return m == null ? t : '+91 ${m[1]} ${m[2]}';
}

/// The round account button: it opens a small box with "Signed in" and the account's number, and the Sign out button.
class MitraAccountButton extends StatelessWidget {
  const MitraAccountButton({super.key, required this.onSignOut, this.account});

  final VoidCallback onSignOut;
  final String? account;

  @override
  Widget build(BuildContext context) {
    final who = (account ?? '').trim().isEmpty ? null : prettyPhone(account!);
    return PopupMenuButton<String>(
      key: const ValueKey('account-button'),
      tooltip: tr('Account'),
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onSelected: (value) {
        if (value == 'sign-out') onSignOut();
      },
      itemBuilder: (context) => [
        if (who != null) ...[
          PopupMenuItem<String>(
            key: const ValueKey('account-info'),
            enabled: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const TrText(
                  'Signed in',
                  style: TextStyle(fontSize: 12, color: Color(0xFF3F5575)),
                ),
                const SizedBox(height: 2),
                Text(
                  who,
                  key: const ValueKey('account-number'),
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const PopupMenuDivider(),
        ],
        const PopupMenuItem<String>(
          key: ValueKey('sign-out'),
          value: 'sign-out',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.logout_rounded, size: 20, color: AppColors.blue),
              SizedBox(width: 10),
              TrText(
                'Sign out',
                style: TextStyle(
                  color: AppColors.blue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0x99FFFFFF),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xCCFFFFFF)),
        ),
        child: const Icon(Icons.person_rounded, size: 24, color: AppColors.navy),
      ),
    );
  }
}

/// The EN | हिं switch: the chosen language is orange, the other one stays visible.
class MitraLangSwitch extends StatelessWidget {
  const MitraLangSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLang?>(
      valueListenable: Lang.notifier,
      builder: (context, chosen, child) {
        final current = chosen ?? AppLang.en;
        return Container(
          decoration: BoxDecoration(
            color: const Color(0x99FFFFFF),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xCCFFFFFF)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final l in AppLang.values)
                InkWell(
                  key: ValueKey('toggle-${l.code}'),
                  borderRadius: BorderRadius.circular(24),
                  onTap: () => Lang.set(l),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: l == current ? _orange : null,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(
                      l == AppLang.en ? 'EN' : 'हिं',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: l == current
                            ? Colors.white
                            : const Color(0xFF3F5575),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// The soft light-blue page, the same as the sign-in page. It has no bubbles; [animated] is kept so the callers need no change.
class MitraBackground extends StatelessWidget {
  const MitraBackground({super.key, required this.child, this.animated = true});

  final Widget child;
  final bool animated;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF0F8FF), Color(0xFFD6EBFB), Color(0xFFBFDDF6)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
        ],
      ),
    );
  }
}
