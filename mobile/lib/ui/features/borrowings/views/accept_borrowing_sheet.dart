import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/models/borrowing.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/error_line.dart';
import '../../../core/widgets/primary_button.dart';
import '../view_models/borrowing_action_view_models.dart';

/// M06, the owner accepts and says where the driver takes the book.
Future<void> showAcceptBorrowingSheet(
  BuildContext context,
  Borrowing borrowing,
) => showAppSheet<void>(
  context,
  title: 'Où prendre le livre ?',
  subtitle:
      'Seuls le livreur et ${borrowing.borrowerName} verront cette adresse, '
      'pour la livraison.',
  children: (_) => [_AcceptForm(id: borrowing.id)],
);

class _AcceptForm extends ConsumerStatefulWidget {
  const _AcceptForm({required this.id});

  final String id;

  @override
  ConsumerState<_AcceptForm> createState() => _AcceptFormState();
}

class _AcceptFormState extends ConsumerState<_AcceptForm> {
  final _address = TextEditingController();

  late final _provider = acceptBorrowingViewModelProvider(widget.id);

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    FocusScope.of(context).unfocus();
    final isAccepted = await ref.read(_provider.notifier).accept(_address.text);
    if (isAccepted && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(_provider);
    final message = status.message;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: 'Adresse de collecte',
          controller: _address,
          hint: 'Rue, numéro, appartement, ville',
          error: status.fieldErrors[AcceptBorrowingViewModel.address],
          onChanged: (_) => ref
              .read(_provider.notifier)
              .clearError(AcceptBorrowingViewModel.address),
          textCapitalization: TextCapitalization.sentences,
          autofillHints: const [AutofillHints.fullStreetAddress],
          readOnly: status.isSending,
          lines: 3,
        ),
        const SizedBox(height: AppSpacing.inset),
        if (message != null) ...[
          ErrorLine(message),
          const SizedBox(height: AppSpacing.icon),
        ],
        PrimaryButton(
          label: 'Accepter la demande',
          sendingLabel: 'Envoi en cours',
          isSending: status.isSending,
          onPressed: _accept,
        ),
      ],
    );
  }
}
