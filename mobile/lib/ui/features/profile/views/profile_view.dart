import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/user.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/action_row.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/info_line.dart';
import '../../../core/widgets/load_error.dart';
import '../view_models/profile_view_model.dart';
import 'profile_skeleton.dart';

/// S03 - Profil. "Devenir livreur" comes with M09.
class ProfileView extends ConsumerWidget {
  const ProfileView({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final viewModel = ref.read(profileViewModelProvider.notifier);
    final isConfirmed = await confirm(
      context,
      title: 'Se déconnecter ?',
      message:
          'Vous devrez saisir votre email et votre mot de passe pour revenir.',
      action: 'Se déconnecter',
    );
    if (isConfirmed) await viewModel.logout();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileViewModelProvider);
    final logout = ActionRow(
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
        InfoLine(label: 'Adresse email', value: user.email),
        const SizedBox(height: AppSpacing.list),
        InfoLine(label: 'Téléphone', value: user.phone),
        const SizedBox(height: AppSpacing.section),
        ActionRow(
          icon: Icons.edit_outlined,
          label: 'Modifier le profil',
          trailing: Icons.chevron_right_rounded,
          onTap: () => context.go(AppRoutes.editProfile),
        ),
        logout,
      ],
    );
  }
}
