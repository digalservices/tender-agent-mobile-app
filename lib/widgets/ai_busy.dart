import 'package:flutter/material.dart';

import '../l10n/l10n.dart';

/// The AI works on the server, so the app stays open to the user while it does (30 Dec): the tabs, the bell and the
/// menus are no longer switched off. What this file holds: the small mark on the "AI Analysis" tab that says so on
/// every page, and the line shown when the user starts a second AI job before the first has finished.

/// What the "AI Analysis" tab shows on its icon.
enum AiMark { none, working, ready }

/// The line shown, on the page the user is on, when an AI job is asked for while one is running.
const aiBusyLine =
    'The AI is still working on your last request. Please wait until it finishes.';

/// `running`: the AI is working now. `unread`: it finished while the user was on another page, and the answer has not
/// been looked at. On the AI Analysis page itself only "working" is marked: the answer is in front of the user.
AiMark aiMark({
  required bool running,
  required bool unread,
  required bool onAiTab,
}) {
  if (running) return AiMark.working;
  if (unread && !onAiTab) return AiMark.ready;
  return AiMark.none;
}

/// Whether an answer is now waiting to be read: the AI was working, has stopped, and the user is on another page.
/// An answer already waiting stays so until the AI Analysis page is opened.
bool answerWaits({
  required bool wasRunning,
  required bool running,
  required bool onAiTab,
  required bool unread,
}) {
  if (onAiTab) return false;
  if (wasRunning && !running) return true;
  return unread;
}

/// The tab's icon with its mark: a small turning ring while the AI works, a green dot when the answer is ready.
class AiTabIcon extends StatelessWidget {
  const AiTabIcon({super.key, required this.icon, required this.mark});
  final IconData icon;
  final AiMark mark;

  @override
  Widget build(BuildContext context) {
    final plain = Icon(icon);
    return switch (mark) {
      AiMark.none => plain,
      AiMark.working => Badge(
        key: const Key('ai-working'),
        backgroundColor: const Color(0xFF2563EB),
        padding: const EdgeInsets.all(2),
        label: const SizedBox(
          width: 9,
          height: 9,
          child: CircularProgressIndicator(strokeWidth: 1.6, color: Colors.white),
        ),
        child: plain,
      ),
      AiMark.ready => Badge(
        key: const Key('ai-ready'),
        backgroundColor: const Color(0xFF16A34A),
        smallSize: 9,
        child: plain,
      ),
    };
  }
}

/// Says, on the page the user is on, that the AI is still working. "View" opens the AI Analysis page.
void showAiBusy(BuildContext context, VoidCallback onView) {
  final bar = ScaffoldMessenger.of(context);
  bar.hideCurrentSnackBar();
  bar.showSnackBar(
    SnackBar(
      key: const Key('ai-busy'),
      content: const TrText(aiBusyLine),
      duration: const Duration(seconds: 5),
      action: SnackBarAction(label: tr('View'), onPressed: onView),
    ),
  );
}
