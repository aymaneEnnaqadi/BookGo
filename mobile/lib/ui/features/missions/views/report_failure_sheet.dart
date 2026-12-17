import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/primary_button.dart';
import '../view_models/mission_step_view_models.dart';

/// L03, the driver stops the mission and says why.
Future<void> showReportFailureSheet(BuildContext context, String id) =>
    showAppSheet<void>(
      context,
      title: 'Déclarer un échec ?',
      subtitle: "La mission s'arrête et ne pourra pas reprendre.",
      children: (_) => [_FailureForm(id: id)],
    );

class _FailureForm extends ConsumerStatefulWidget {
  const _FailureForm({required this.id});

  final String id;

  @override
  ConsumerState<_FailureForm> createState() => _FailureFormState();
}

class _FailureFormState extends ConsumerState<_FailureForm> {
  final _reason = TextEditingController();

  late final _provider = missionFailureViewModelProvider(widget.id);

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _fail() async {
    FocusScope.of(context).unfocus();
    final isStopped = await ref.read(_provider.notifier).fail(_reason.text);
    if (isStopped && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(_provider);
    final message = status.message;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Motif',
          controller: _reason,
          hint: "Exemple : personne à l'adresse",
          help: 'Les deux membres liront ce motif.',
          error: status.fieldErrors[MissionFailureViewModel.reason],
          onChanged: (_) => ref
              .read(_provider.notifier)
              .clearError(MissionFailureViewModel.reason),
          textCapitalization: TextCapitalization.sentences,
          readOnly: status.isSending,
          lines: 3,
        ),
        const SizedBox(height: AppSpacing.inset),
        if (message != null) ...[
          ErrorLine(message),
          const SizedBox(height: AppSpacing.icon),
        ],
        TextButton(
          onPressed: status.isSending ? null : _fail,
          style: TextButton.styleFrom(foregroundColor: AppColors.statusError),
          child: status.isSending
              ? const SendingLabel('Envoi en cours')
              : const Text("Déclarer l'échec"),
        ),
        const SizedBox(height: AppSpacing.list),
        OutlinedButton(
          onPressed: status.isSending ? null : () => Navigator.pop(context),
          child: const Text('Continuer la mission'),
        ),
      ],
    );
  }
}
