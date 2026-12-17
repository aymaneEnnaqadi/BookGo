import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/driver_profile.dart';
import '../../../../domain/models/user.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_option.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/field_frame.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/info_line.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/primary_button.dart';
import '../../profile/view_models/profile_view_model.dart';
import '../view_models/driver_application_view_model.dart';
import '../view_models/driver_form_view_model.dart';
import 'driver_application_skeleton.dart';

/// M09, form. Also opened above the answer, to apply again after a refusal.
class DriverFormView extends ConsumerWidget {
  const DriverFormView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kept while the form is sent: it receives the new application.
    ref.listen(driverApplicationViewModelProvider, (_, _) {});
    return AsyncContent(
      value: ref.watch(profileViewModelProvider),
      loading: const DriverApplicationSkeleton(),
      error: (error) => Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child: LoadError(
            error: error,
            onRetry: ref.read(profileViewModelProvider.notifier).reload,
          ),
        ),
      ),
      data: (user) => _Form(user: user),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.user});

  final User user;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  final _vehicleField = GlobalKey();
  VehicleType? _vehicle;

  Future<void> _submit() async {
    final isSent = await ref
        .read(driverFormViewModelProvider.notifier)
        .apply(_vehicle);
    if (!mounted) return;
    if (isSent) return context.go(AppRoutes.driverApplication);
    if (ref.read(driverFormViewModelProvider).fieldErrors.isNotEmpty) {
      _showVehicleError();
    }
  }

  /// With a large text, the error can be out of sight.
  void _showVehicleError() {
    final field = _vehicleField.currentContext;
    if (field == null) return;
    Scrollable.ensureVisible(
      field,
      alignment: 0.1,
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(driverFormViewModelProvider);
    final user = widget.user;
    return FormPage(
      message: form.message,
      actions: [
        PrimaryButton(
          label: 'Envoyer ma candidature',
          sendingLabel: 'Envoi',
          isSending: form.isSending,
          onPressed: _submit,
        ),
      ],
      children: [
        Semantics(
          header: true,
          child: const Text('Devenir livreur', style: AppTextStyles.headline),
        ),
        const SizedBox(height: AppSpacing.tight),
        const Text(
          "Transportez des livres entre membres. L'emprunteur paie chaque "
          'trajet.',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: AppSpacing.section),
        _VehicleField(
          key: _vehicleField,
          value: _vehicle,
          error: form.fieldErrors[DriverFormViewModel.vehicle],
          onChanged: form.isSending
              ? null
              : (vehicle) {
                  setState(() => _vehicle = vehicle);
                  ref
                      .read(driverFormViewModelProvider.notifier)
                      .clearError(DriverFormViewModel.vehicle);
                },
        ),
        const SizedBox(height: AppSpacing.section),
        Semantics(
          header: true,
          child: const Text('Vos informations', style: AppTextStyles.title),
        ),
        const SizedBox(height: AppSpacing.tight),
        Text(
          "L'administrateur les verra avec votre candidature.",
          style: AppTextStyles.supporting.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.inset),
        InfoLine(label: 'Nom complet', value: user.fullName),
        const SizedBox(height: AppSpacing.list),
        InfoLine(label: 'Adresse email', value: user.email),
        const SizedBox(height: AppSpacing.list),
        InfoLine(label: 'Téléphone', value: user.phone),
      ],
    );
  }
}

class _VehicleField extends StatelessWidget {
  const _VehicleField({
    super.key,
    required this.value,
    required this.error,
    required this.onChanged,
  });

  final VehicleType? value;
  final String? error;

  /// Null while the form is sent.
  final ValueChanged<VehicleType>? onChanged;

  static const _label = 'Comment vous déplacez-vous ?';

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return FieldFrame(
      label: _label,
      error: error,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: _label,
        child: Column(
          spacing: AppSpacing.icon,
          children: [
            for (final vehicle in VehicleType.values)
              AppOption(
                icon: switch (vehicle) {
                  VehicleType.motorcycle => Icons.two_wheeler_rounded,
                  VehicleType.car => Icons.directions_car_rounded,
                },
                label: vehicle.label,
                isSelected: vehicle == value,
                onTap: onChanged == null ? null : () => onChanged(vehicle),
              ),
          ],
        ),
      ),
    );
  }
}
