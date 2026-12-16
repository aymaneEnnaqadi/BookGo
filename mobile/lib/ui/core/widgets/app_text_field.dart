import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'error_line.dart';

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

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _isHidden = true;

  @override
  Widget build(BuildContext context) {
    final error = widget.error;
    final help = widget.help;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The field itself carries the label for screen readers.
        ExcludeSemantics(child: Text(widget.label, style: AppTextStyles.label)),
        const SizedBox(height: AppSpacing.tight),
        Semantics(
          label: widget.label,
          child: TextField(
            controller: widget.controller,
            onChanged: widget.onChanged,
            onSubmitted: (_) => widget.onSubmitted?.call(),
            textInputAction: widget.onSubmitted == null
                ? TextInputAction.next
                : TextInputAction.done,
            keyboardType: widget.keyboardType,
            textCapitalization: widget.textCapitalization,
            autofillHints: widget.autofillHints,
            autocorrect: false,
            obscureText: widget.isPassword && _isHidden,
            readOnly: widget.readOnly,
            style: AppTextStyles.body,
            decoration: InputDecoration(
              hintText: widget.hint,
              enabledBorder: error == null ? null : _errorBorder(1),
              focusedBorder: error == null ? null : _errorBorder(2),
              suffixIcon: widget.isPassword ? _visibilityButton() : null,
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: AppSpacing.tight),
          ErrorLine(error, action: widget.errorAction),
        ] else if (help != null) ...[
          const SizedBox(height: AppSpacing.tight),
          Text(
            help,
            style: AppTextStyles.supporting.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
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
