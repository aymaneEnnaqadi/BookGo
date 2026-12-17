import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_tokens.dart';
import 'field_frame.dart';

/// Text field with its label above, and its help or its error under it.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.help,
    this.error,
    this.errorAction,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.isPassword = false,
    this.readOnly = false,
    this.lines = 1,
    this.style = AppTextStyles.body,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? help;
  final String? error;
  final Widget? errorAction;
  final ValueChanged<String>? onChanged;

  /// Set on the last field only: the keyboard then sends the form.
  final VoidCallback? onSubmitted;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final bool isPassword;
  final bool readOnly;

  /// Lines shown. With more than one, the text can have paragraphs.
  final int lines;

  /// Of the text typed by the user.
  final TextStyle style;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _isHidden = true;

  @override
  Widget build(BuildContext context) {
    final error = widget.error;
    final isMultiline = widget.lines > 1;
    return FieldFrame(
      label: widget.label,
      help: widget.help,
      error: error,
      errorAction: widget.errorAction,
      child: Semantics(
        label: widget.label,
        child: TextField(
          controller: widget.controller,
          onChanged: widget.onChanged,
          onSubmitted: (_) => widget.onSubmitted?.call(),
          textInputAction: isMultiline
              ? TextInputAction.newline
              : widget.onSubmitted == null
              ? TextInputAction.next
              : TextInputAction.done,
          keyboardType: isMultiline
              ? TextInputType.multiline
              : widget.keyboardType,
          minLines: widget.lines,
          maxLines: isMultiline ? widget.lines * 2 : 1,
          textCapitalization: widget.textCapitalization,
          autofillHints: widget.autofillHints,
          autocorrect: false,
          obscureText: widget.isPassword && _isHidden,
          readOnly: widget.readOnly,
          style: widget.style,
          inputFormatters: widget.inputFormatters,
          decoration: InputDecoration(
            hintText: widget.hint,
            hintMaxLines: isMultiline ? widget.lines : 1,
            enabledBorder: error == null ? null : _errorBorder(1),
            focusedBorder: error == null ? null : _errorBorder(2),
            suffixIcon: widget.isPassword ? _visibilityButton() : null,
          ),
        ),
      ),
    );
  }

  Widget _visibilityButton() => IconButton(
    onPressed: () => setState(() => _isHidden = !_isHidden),
    tooltip: _isHidden ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
    color: AppColors.textPrimary,
    icon: Icon(
      _isHidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
    ),
  );

  static OutlineInputBorder _errorBorder(double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.field),
    borderSide: BorderSide(color: AppColors.statusError, width: width),
  );
}
