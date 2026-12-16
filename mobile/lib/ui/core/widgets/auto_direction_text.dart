import 'package:flutter/material.dart';

final _firstLetter = RegExp(r'\p{L}', unicode: true);
final _arabicOrHebrew = RegExp('[֐-ࣿיִ-﷿ﹰ-﻿]', unicode: true);

/// Direction of a text typed by a member, given by its first letter.
TextDirection directionOf(String text) {
  final letter = _firstLetter.firstMatch(text)?.group(0);
  return letter != null && _arabicOrHebrew.hasMatch(letter)
      ? TextDirection.rtl
      : TextDirection.ltr;
}

/// Text typed by a member: a title, an author or a description can be in
/// Arabic.
class AutoDirectionText extends StatelessWidget {
  const AutoDirectionText(
    this.text, {
    super.key,
    required this.style,
    this.maxLines,
  });

  final String text;
  final TextStyle style;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: style,
      textDirection: directionOf(text),
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}
