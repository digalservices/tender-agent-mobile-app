import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The signed-in app's top bar: light-blue gradient with slow moving bubbles. Used by the tabs and by the pages opened from the menu.
// ---------------------------------------------------------------------------
// The app bar: light-blue gradient with slow moving bubbles.
// ---------------------------------------------------------------------------

class SkyAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SkyAppBar({super.key, this.title, this.actions});

  final Widget? title;
  final List<Widget>? actions;

  static const _ink = Color(0xFF0F1B3D);
  static const _top = Color(0xFFF2F8FF);
  static const _bottom = Color(0xFFB9D6F4);

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: title,
      actions: actions,
      backgroundColor: Colors.transparent,
      foregroundColor: _ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      iconTheme: const IconThemeData(color: _ink),
      actionsIconTheme: const IconThemeData(color: _ink),
      titleTextStyle: const TextStyle(
        color: _ink,
        fontSize: 22,
        fontWeight: FontWeight.w800,
      ),
      systemOverlayStyle: SystemUiOverlayStyle.dark, // dark status bar icons on the light bar
      flexibleSpace: const Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_top, _bottom],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
