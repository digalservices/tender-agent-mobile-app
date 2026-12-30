import 'package:flutter/material.dart';

/// A list that stays short on the screen (29 Dec): with [boxedFrom] rows or more, the rows sit in a bordered box of
/// [maxHeight] that scrolls by itself, with its scroll bar always shown - about three rows and a part of the next,
/// so it is plain that the list goes on. With fewer rows there is no box: the rows are simply one under the other.
///
/// Made for the tenders of "Find best tenders for me": twelve tick rows pushed the bid buttons far off the screen.
class ScrollBox extends StatefulWidget {
  const ScrollBox({
    super.key,
    required this.children,
    this.boxedFrom = 4,
    this.maxHeight = 340,
  });

  final List<Widget> children;
  final int boxedFrom;
  final double maxHeight;

  @override
  State<ScrollBox> createState() => _ScrollBoxState();
}

class _ScrollBoxState extends State<ScrollBox> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.children.length < widget.boxedFrom) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: widget.children,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: _box(),
    );
  }

  Widget _box() {
    return Container(
      key: const ValueKey('scroll-box'),
      constraints: BoxConstraints(maxHeight: widget.maxHeight),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black26),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Scrollbar(
        controller: _scroll,
        thumbVisibility: true,
        child: ListView(
          controller: _scroll,
          primary: false,
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(6, 0, 12, 6),
          children: widget.children,
        ),
      ),
    );
  }
}
