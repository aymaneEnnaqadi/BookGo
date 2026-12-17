import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/driver_profile.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/bottom_actions.dart';
import '../../../core/widgets/info_line.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/driver_application_view_model.dart';
import 'driver_application_skeleton.dart';
import 'driver_form_view.dart';

/// M09 - Candidature livreur: the form, then the answer.
class DriverApplicationView extends ConsumerWidget {
  const DriverApplicationView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.read(driverApplicationViewModelProvider.notifier);
    return AsyncContent(
      value: ref.watch(driverApplicationViewModelProvider),
      loading: const DriverApplicationSkeleton(),
      error: (error) => Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child: LoadError(error: error, onRetry: viewModel.refresh),
        ),
      ),
      data: (profile) => profile == null
          ? const DriverFormView()
          : _Answer(profile: profile, viewModel: viewModel),
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer({required this.profile, required this.viewModel});

  final DriverProfile profile;
  final DriverApplicationViewModel viewModel;

  (String title, String message) get _nextStep => switch (profile.status) {
    ApplicationStatus.pending => (
      'Un administrateur va répondre',
      "Sa réponse s'affichera ici.",
    ),
    ApplicationStatus.approved => (
      'Reconnectez-vous',
      "L'espace livreur s'ouvrira depuis votre profil après la prochaine "
          'connexion.',
    ),
    ApplicationStatus.rejected => switch (profile.rejectionReason) {
      final reason? => ('Motif du refus', reason),
      null => (
        'Aucun motif indiqué',
        'Vérifiez vos informations, puis refaites votre candidature si vous '
            'le souhaitez.',
      ),
    },
  };

  @override
  Widget build(BuildContext context) {
    final (title, message) = _nextStep;
    final button = switch (profile.status) {
      ApplicationStatus.pending => null,
      ApplicationStatus.approved => FilledButton(
        onPressed: viewModel.reconnect,
        child: const Text('Se reconnecter'),
      ),
      ApplicationStatus.rejected => FilledButton(
        onPressed: () => context.go(AppRoutes.applyAgain),
        child: const Text(
          'Refaire ma candidature',
          textAlign: TextAlign.center,
        ),
      ),
    };
    return Scaffold(
      appBar: AppBar(),
      body: RefreshIndicator(
        onRefresh: viewModel.refresh,
        color: AppColors.textPrimary,
        backgroundColor: AppColors.bgApp,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.inset,
            AppSpacing.icon,
            AppSpacing.inset,
            AppSpacing.inset,
          ),
          children: [
            Semantics(
              header: true,
              child: const Text(
                'Ma candidature livreur',
                style: AppTextStyles.headline,
              ),
            ),
            const SizedBox(height: AppSpacing.list),
            StatusBadge.application(profile.status),
            Card(
              margin: const EdgeInsets.symmetric(vertical: AppSpacing.section),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.inset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.tight,
                  children: [
                    Text(title, style: AppTextStyles.title),
                    Text(message, style: AppTextStyles.body),
                  ],
                ),
              ),
            ),
            InfoLine(
              label: 'Moyen de transport',
              value: profile.vehicleType.label,
            ),
          ],
        ),
      ),
      bottomNavigationBar: button == null
          ? null
          : BottomActions(children: [button]),
    );
  }
}
