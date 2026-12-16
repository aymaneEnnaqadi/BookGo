import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/forms/form_view_model.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/primary_button.dart';
import '../view_models/register_view_model.dart';

/// S02 - Inscription.
class RegisterView extends ConsumerStatefulWidget {
  const RegisterView({super.key});

  @override
  ConsumerState<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends ConsumerState<RegisterView> {
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final isRegistered = await ref
        .read(registerViewModelProvider.notifier)
        .register(
          fullName: _fullName.text,
          email: _email.text,
          phone: _phone.text,
          password: _password.text,
        );
    // When the login also succeeded, the router opens the home screen instead.
    if (isRegistered && mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(registerViewModelProvider);
    final viewModel = ref.read(registerViewModelProvider.notifier);
    return FormPage(
      message: form.message,
      actions: [
        PrimaryButton(
          label: 'Créer mon compte',
          sendingLabel: 'Création du compte',
          isSending: form.isSending,
          onPressed: _submit,
        ),
      ],
      children: [
        const Text('Créer un compte', style: AppTextStyles.headline),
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
          errorAction: form.errorCode == FormStatus.emailAlreadyExists
              ? _LoginLink(onTap: () => context.go(AppRoutes.login))
              : null,
          onChanged: (_) => viewModel.clearError('email'),
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          readOnly: form.isSending,
        ),
        const SizedBox(height: AppSpacing.inset),
        AppTextField(
          label: 'Téléphone',
          controller: _phone,
          hint: '06 12 34 56 78',
          error: form.fieldErrors['phone'],
          onChanged: (_) => viewModel.clearError('phone'),
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          readOnly: form.isSending,
        ),
        const SizedBox(height: AppSpacing.inset),
        AppTextField(
          label: 'Mot de passe',
          controller: _password,
          help: '8 caractères minimum',
          error: form.fieldErrors['password'],
          onChanged: (_) => viewModel.clearError('password'),
          onSubmitted: _submit,
          autofillHints: const [AutofillHints.newPassword],
          isPassword: true,
          readOnly: form.isSending,
        ),
      ],
    );
  }
}

class _LoginLink extends StatelessWidget {
  const _LoginLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
        textStyle: AppTextStyles.label.copyWith(
          decoration: TextDecoration.underline,
        ),
      ),
      child: const Text('Se connecter'),
    );
  }
}
