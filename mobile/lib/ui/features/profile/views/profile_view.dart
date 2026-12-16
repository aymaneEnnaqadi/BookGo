import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/user.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/load_error.dart';
import '../view_models/profile_view_model.dart';
import 'profile_skeleton.dart';

/// S03 - Profil. The tab bar comes with M01 and "Devenir livreur" with M09.
class ProfileView extends ConsumerWidget {
  const ProfileView({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final viewModel = ref.read(profileViewModelProvider.notifier);
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const _LogoutDialog(),
    );
    if (isConfirmed ?? false) await viewModel.logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileViewModelProvider);
    final logout = _ActionRow(
      icon: Icons.logout_rounded,
      label: 'Se déconnecter',
      isDestructive: true,
      onTap: () => _logout(context, ref),
    );
    return Scaffold(
      body: SafeArea(
        child: switch (profile) {
          AsyncValue(isLoading: true) => const ProfileSkeleton(),
          AsyncValue(:final value?) => _Profile(user: value, logout: logout),
          AsyncValue(:final error) => CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.inset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Profil', style: AppTextStyles.headline),
                      Expanded(
                        child: LoadError(
                          error: error!,
                          onRetry: ref
                              .read(profileViewModelProvider.notifier)
                              .reload,
                        ),
                      ),
                      logout,
                    ],
                  ),
                ),
              ),
            ],
          ),
        },
      ),
    );
  }
}

class _Profile extends StatelessWidget {
  const _Profile({required this.user, required this.logout});

  final User user;
  final Widget logout;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.inset),
      children: [
        Text(user.fullName, style: AppTextStyles.headline),
        const SizedBox(height: AppSpacing.section),
        _Info(label: 'Adresse email', value: user.email),
        const SizedBox(height: AppSpacing.list),
        _Info(label: 'Téléphone', value: user.phone),
        const SizedBox(height: AppSpacing.section),
        _ActionRow(
          icon: Icons.edit_outlined,
          label: 'Modifier le profil',
          onTap: () => context.go(AppRoutes.editProfile),
        ),
        logout,
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.supporting.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Text(value, style: AppTextStyles.body),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? AppColors.statusError : AppColors.textPrimary;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.icon),
            child: Row(
              spacing: AppSpacing.inset,
              children: [
                Icon(icon, color: color),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.body.copyWith(color: color),
                  ),
                ),
                if (!isDestructive)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoutDialog extends StatelessWidget {
  const _LogoutDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.section),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.section),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Se déconnecter ?', style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.inset),
            const Text(
              'Vous devrez saisir votre email et votre mot de passe pour '
              'revenir.',
              style: AppTextStyles.body,
            ),
            const SizedBox(height: AppSpacing.inset),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.statusError,
              ),
              child: const Text('Se déconnecter'),
            ),
            const SizedBox(height: AppSpacing.list),
            OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
          ],
        ),
      ),
    );
  }
}
