import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/primary_button.dart';
import '../view_models/login_view_model.dart';

/// S01 - Connexion.
class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key});

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  late final _email = TextEditingController(
    text: ref.read(loginViewModelProvider.notifier).lastEmail,
  );
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    ref
        .read(loginViewModelProvider.notifier)
        .login(email: _email.text, password: _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(loginViewModelProvider);
    final viewModel = ref.read(loginViewModelProvider.notifier);
    return FormPage(
      hasBackButton: false,
      message: form.message,
      actions: [
        PrimaryButton(
          label: 'Se connecter',
          sendingLabel: 'Connexion en cours',
          isSending: form.isSending,
          onPressed: _submit,
        ),
        TextButton(
          onPressed: form.isSending
              ? null
              : () => context.go(AppRoutes.register),
          child: const Text('Créer un compte'),
        ),
      ],
      children: [
        const AppLogo(),
        const SizedBox(height: AppSpacing.list),
        const Text(
          'Prêtez vos livres, empruntez ceux des autres membres.',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: AppSpacing.group),
        if (viewModel.isSessionExpired) ...[
          const _SessionExpired(),
          const SizedBox(height: AppSpacing.group),
        ],
        AppTextField(
          label: 'Adresse email',
          controller: _email,
          error: form.fieldErrors['email'],
          onChanged: (_) => viewModel.clearError('email'),
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          readOnly: form.isSending,
        ),
        const SizedBox(height: AppSpacing.inset),
        AppTextField(
          label: 'Mot de passe',
          controller: _password,
          error: form.fieldErrors['password'],
          onChanged: (_) => viewModel.clearError('password'),
          onSubmitted: _submit,
          autofillHints: const [AutofillHints.password],
          isPassword: true,
          readOnly: form.isSending,
        ),
      ],
    );
  }
}

class _SessionExpired extends StatelessWidget {
  const _SessionExpired();

  @override
  Widget build(BuildContext context) {
    return const Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.inset),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.list,
          children: [
            Icon(Icons.info_outline_rounded),
            Expanded(
              child: Text(
                'Votre session a expiré.\nReconnectez-vous.',
                style: AppTextStyles.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
