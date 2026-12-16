import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'bottom_actions.dart';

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
      bottomNavigationBar: BottomActions(error: message, children: actions),
    );
  }
}
