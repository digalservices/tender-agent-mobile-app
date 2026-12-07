import 'package:flutter/material.dart';

import 'lang.dart';

/// A drop-in replacement for [Text] that shows [data] in the chosen language.
///
/// [data] is the English text. Use `{name}` placeholders with [args] for values:
/// `TrText('Step {n} of 2', args: {'n': step})`.
/// Text that has no translation (for example a tender title from the server) is shown as it is.
class TrText extends StatelessWidget {
  const TrText(
    this.data, {
    super.key,
    this.args,
    this.style,
    this.textAlign,
    this.overflow,
    this.maxLines,
    this.softWrap,
  });

  final String data;
  final Map<String, Object?>? args;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final int? maxLines;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AppLang?>(
    valueListenable: Lang.notifier,
    builder: (context, lang, child) => Text(
      tr(data, args),
      style: style,
      textAlign: textAlign,
      overflow: overflow,
      maxLines: maxLines,
      softWrap: softWrap,
    ),
  );
}
