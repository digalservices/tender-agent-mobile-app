import 'package:flutter/material.dart';

/// The light-blue look of the Dashboard's heading block and count cards, for the pages opened from the menu.
class Sky {
  static const top = Color(0xFFF2F8FF);
  static const bottom = Color(0xFFB9D6F4);
  static const border = Color(0xFFBCD6F3);
  static const tileBottom = Color(0xFFDCEBFB);
}

/// A rounded block with the light-blue gradient (the Dashboard's "Good evening" block).
class SkyBlock extends StatelessWidget {
  const SkyBlock({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 14),
    this.seed = 3,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Not used now that the blocks have no bubbles; kept so the callers need no change.
  final int seed;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Sky.top, Sky.bottom],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Sky.border),
      ),
      child: Padding(padding: padding, child: child),
    ),
  );
}
