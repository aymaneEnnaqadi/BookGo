import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/money.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/auto_direction_text.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/route_stops.dart';
import '../../../core/widgets/skeleton_block.dart';
import '../view_models/confirm_delivery_view_model.dart';
import '../view_models/delivery_request_view_model.dart';

const _title = Text('Organiser la livraison', style: AppTextStyles.headline);

/// M07 - Demande de livraison. The return uses it too, in milestone 8.
class DeliveryRequestView extends ConsumerWidget {
  const DeliveryRequestView({super.key, required this.borrowingId});

  final String borrowingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = deliveryRequestViewModelProvider(borrowingId);
    return AsyncContent(
      value: ref.watch(provider),
      loading: Scaffold(appBar: AppBar(), body: const _Skeleton()),
      error: (error) => Scaffold(
        appBar: AppBar(),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.inset),
          child: LoadError(
            error: error,
            onRetry: ref.read(provider.notifier).refresh,
          ),
        ),
      ),
      data: (request) => _Form(borrowingId: borrowingId, request: request),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.borrowingId, required this.request});

  final String borrowingId;
  final DeliveryRequest request;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  final _address = TextEditingController();

  late final _provider = confirmDeliveryViewModelProvider(widget.borrowingId);

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    FocusScope.of(context).unfocus();
    final id = widget.borrowingId;
    final delivery = await ref.read(_provider.notifier).confirm(_address.text);
    if (!mounted) return;
    if (delivery != null) {
      context.go(AppRoutes.delivery(id, delivery.id));
    } else if (_hasChanged(ref.read(_provider).errorCode)) {
      await showNotice(
        context,
        title: 'Cet emprunt a changé',
        message: "Une livraison est déjà organisée, ou l'emprunt a été annulé.",
        action: "Voir l'emprunt",
      );
      if (mounted) context.go(AppRoutes.borrowing(id));
    }
  }

  static bool _hasChanged(String? errorCode) =>
      ConfirmDeliveryViewModel.changedCodes.contains(errorCode);

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final owner = request.borrowing.ownerName;
    final status = ref.watch(_provider);
    return FormPage(
      message: _hasChanged(status.errorCode) ? null : status.message,
      actions: [
        PrimaryButton(
          label: status.errorCode == AppException.networkCode
              ? 'Réessayer'
              : 'Confirmer pour ${request.total.label}',
          sendingLabel: 'Envoi en cours',
          isSending: status.isSending,
          onPressed: _confirm,
        ),
        Text(
          'Le prix ne changera plus ensuite.',
          style: AppTextStyles.supporting.copyWith(
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
      children: [
        Semantics(container: true, header: true, child: _title),
        const SizedBox(height: AppSpacing.tight),
        AutoDirectionText(
          request.borrowing.bookTitle,
          style: AppTextStyles.supporting.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        RouteStops(
          from: RouteStop(
            label: 'Chez $owner',
            address:
                "Adresse déjà confirmée. Elle s'affichera après votre "
                'confirmation.',
          ),
          to: AppTextField(
            label: 'Votre adresse',
            controller: _address,
            hint: 'Numéro, rue, quartier, ville',
            help:
                'Finissez par la ville. $owner et le livreur affecté verront '
                'cette adresse.',
            error: status.fieldErrors[ConfirmDeliveryViewModel.address],
            onChanged: (_) => ref
                .read(_provider.notifier)
                .clearError(ConfirmDeliveryViewModel.address),
            textCapitalization: TextCapitalization.sentences,
            autofillHints: const [AutofillHints.fullStreetAddress],
            readOnly: status.isSending,
            lines: 2,
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        _Price(
          request: request,
          isLocked: status.isSending,
          viewModel: ref.read(
            deliveryRequestViewModelProvider(widget.borrowingId).notifier,
          ),
        ),
      ],
    );
  }
}

class _Price extends StatelessWidget {
  const _Price({
    required this.request,
    required this.isLocked,
    required this.viewModel,
  });

  final DeliveryRequest request;

  /// While the request is sent.
  final bool isLocked;
  final DeliveryRequestViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.list,
      children: [
        Semantics(
          container: true,
          header: true,
          child: const Text('Prix du transport', style: AppTextStyles.title),
        ),
        MergeSemantics(
          child: _Amount(
            label: 'Prix minimum',
            child: Text(request.minimum.label, style: AppTextStyles.body),
          ),
        ),
        _Amount(
          label: 'Supplément',
          child: _Stepper(
            amount: request.supplement,
            onLower: isLocked || !request.hasSupplement
                ? null
                : viewModel.lower,
            onRaise: isLocked ? null : viewModel.raise,
          ),
        ),
        MergeSemantics(
          child: _Amount(
            label: 'Total',
            labelStyle: AppTextStyles.label,
            child: Text(request.total.label, style: AppTextStyles.headline),
          ),
        ),
        Text(
          'Le supplément est facultatif et revient au livreur. Vous payez le '
          'total en espèces à la remise.',
          style: AppTextStyles.supporting.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// A name and its amount, one under the other when the text is large.
class _Amount extends StatelessWidget {
  const _Amount({
    required this.label,
    this.labelStyle = AppTextStyles.body,
    required this.child,
  });

  final String label;
  final TextStyle labelStyle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.list,
      runSpacing: AppSpacing.tight,
      children: [
        Text(label, style: labelStyle),
        child,
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.amount,
    required this.onLower,
    required this.onRaise,
  });

  final Money amount;
  final VoidCallback? onLower;
  final VoidCallback? onRaise;

  static final _style = IconButton.styleFrom(
    backgroundColor: AppColors.bgSurface,
    foregroundColor: AppColors.textPrimary,
    disabledBackgroundColor: AppColors.bgSurface,
    minimumSize: const Size.square(AppSize.touch),
  );

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.tight,
      children: [
        IconButton(
          onPressed: onLower,
          style: _style,
          tooltip: 'Enlever 1 MAD',
          icon: const Icon(Icons.remove_rounded),
        ),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 88),
            child: Semantics(
              liveRegion: true,
              child: Text(
                amount.label,
                style: AppTextStyles.body,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: onRaise,
          style: _style,
          tooltip: 'Ajouter 1 MAD',
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement de la demande de livraison',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.inset,
          AppSpacing.icon,
          AppSpacing.inset,
          AppSpacing.inset,
        ),
        children: const [
          _title,
          SizedBox(height: AppSpacing.tight),
          SkeletonBlock(width: 0.5, height: 20),
          SizedBox(height: AppSpacing.section),
          SkeletonBlock(width: 0.8, height: 44),
          SizedBox(height: AppSpacing.section),
          SkeletonBlock(height: 72),
          SizedBox(height: AppSpacing.section),
          SkeletonBlock(width: 0.6, height: 28),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(height: 24),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(height: 48),
          SizedBox(height: AppSpacing.list),
          SkeletonBlock(height: 36),
        ],
      ),
    );
  }
}
