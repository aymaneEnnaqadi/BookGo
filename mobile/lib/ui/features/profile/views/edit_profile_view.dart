import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/user.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/primary_button.dart';
import '../view_models/edit_profile_view_model.dart';
import '../view_models/profile_view_model.dart';
import 'profile_skeleton.dart';

/// S03 - Modifier le profil.
class EditProfileView extends ConsumerWidget {
  const EditProfileView({super.key, required this.profileRoute});

  /// The profile of the space it was opened from.
  final String profileRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The profile is usually loaded already. It is not when this page is
    // reloaded in a browser.
    return switch (ref.watch(profileViewModelProvider)) {
      AsyncValue(:final value?) => _EditForm(
        user: value,
        profileRoute: profileRoute,
      ),
      AsyncValue(isLoading: true) => Scaffold(
        appBar: AppBar(),
        body: const ProfileSkeleton(),
      ),
      AsyncValue(:final error) => Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child: LoadError(
            error: error!,
            onRetry: ref.read(profileViewModelProvider.notifier).reload,
          ),
        ),
      ),
    };
  }
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({required this.user, required this.profileRoute});

  final User user;
  final String profileRoute;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  late final _fullName = TextEditingController(text: widget.user.fullName);
  late final _email = TextEditingController(text: widget.user.email);
  late final _phone = TextEditingController(text: widget.user.phone);

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final isSaved = await ref
        .read(editProfileViewModelProvider.notifier)
        .save(fullName: _fullName.text, email: _email.text, phone: _phone.text);
    if (isSaved && mounted) context.go(widget.profileRoute);
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(editProfileViewModelProvider);
    final viewModel = ref.read(editProfileViewModelProvider.notifier);
    return FormPage(
      message: form.message,
      actions: [
        PrimaryButton(
          label: 'Enregistrer',
          sendingLabel: 'Enregistrement',
          isSending: form.isSending,
          onPressed: _submit,
        ),
      ],
      children: [
        const Text('Modifier le profil', style: AppTextStyles.headline),
        const SizedBox(height: AppSpacing.section),
        AppTextField(
          label: 'Nom complet',
          controller: _fullName,
          error: form.fieldErrors['fullName'],
          onChanged: (_) => viewModel.clearError('fullName'),
          keyboardType: TextInputType.name,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          readOnly: form.isSending,
        ),
        const SizedBox(height: AppSpacing.inset),
        AppTextField(
          label: 'Adresse email',
          controller: _email,
          error: form.fieldErrors['email'],
          onChanged: (_) => viewModel.clearError('email'),
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          readOnly: form.isSending,
        ),
        const SizedBox(height: AppSpacing.inset),
        AppTextField(
          label: 'Téléphone',
          controller: _phone,
          error: form.fieldErrors['phone'],
          onChanged: (_) => viewModel.clearError('phone'),
          onSubmitted: _submit,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          readOnly: form.isSending,
        ),
      ],
    );
  }
}
