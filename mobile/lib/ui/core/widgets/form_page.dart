import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'error_line.dart';

/// Layout of a form: its content scrolls, its button stays at the bottom.
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    this.hasBackButton = true,
    required this.children,
    this.message,
    required this.actions,
  });

  final bool hasBackButton;
  final List<Widget> children;

  /// Error of the whole form, above [actions].
  final String? message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    return Scaffold(
      appBar: hasBackButton ? AppBar() : null,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.inset,
            hasBackButton ? AppSpacing.icon : 56,
            AppSpacing.inset,
            AppSpacing.inset,
          ),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.only(bottom: AppSpacing.section),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.inset,
            AppSpacing.list,
            AppSpacing.inset,
            0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.icon,
            children: [if (message != null) ErrorLine(message), ...actions],
          ),
        ),
      ),
    );
  }
}
