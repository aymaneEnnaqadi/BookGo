import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/models/incident.dart';
import '../../../core/format/dates.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_content.dart';
import '../../../core/widgets/form_page.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/load_error.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/skeleton_block.dart';
import '../../../core/widgets/status_badge.dart';
import '../view_models/report_view_model.dart';
import '../view_models/send_report_view_model.dart';

const _title = Text('Signaler un problème', style: AppTextStyles.headline);

/// M10 - Signalement, about a borrowing or one of its deliveries.
class ReportView extends ConsumerWidget {
  const ReportView({super.key, this.borrowingId, this.deliveryId})
    : assert(borrowingId != null || deliveryId != null);

  final String? borrowingId;
  final String? deliveryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ReportTarget target = (
      borrowingId: borrowingId,
      deliveryId: deliveryId,
    );
    final provider = reportViewModelProvider(target);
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
      data: (page) => _Form(target: target, page: page),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.target, required this.page});

  final ReportTarget target;
  final ReportPage page;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  final _description = TextEditingController();
  IncidentCategory? _category;
  bool _isSent = false;

  late final _provider = sendReportViewModelProvider(widget.target);

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final isSent = await ref
        .read(_provider.notifier)
        .send(
          borrowingId: widget.page.borrowingId,
          chosen: _category,
          text: _description.text,
        );
    if (!isSent || !mounted) return;
    _description.clear();
    setState(() {
      _category = null;
      _isSent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.page;
    final status = ref.watch(_provider);
    final viewModel = ref.read(_provider.notifier);
    return FormPage(
      message: status.message,
      actions: [
        PrimaryButton(
          label: 'Envoyer le signalement',
          sendingLabel: 'Envoi en cours',
          isSending: status.isSending,
          onPressed: _send,
        ),
      ],
      children: [
        Semantics(container: true, header: true, child: _title),
        const SizedBox(height: AppSpacing.tight),
        Text(
          page.subject,
          style: AppTextStyles.supporting.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        if (_isSent) ...[
          const InfoCard(
            title: 'Signalement envoyé',
            message: "L'équipe BookGo vous répondra ici.",
          ),
          const SizedBox(height: AppSpacing.section),
        ],
        AppSelectField<IncidentCategory>(
          label: 'Motif',
          hint: 'Choisissez un motif',
          value: _category,
          options: IncidentCategory.values,
          labelOf: (category) => category.label,
          error: status.fieldErrors[SendReportViewModel.category],
          readOnly: status.isSending,
          onChanged: (category) {
            setState(() => _category = category);
            viewModel.clearError(SendReportViewModel.category);
          },
        ),
        const SizedBox(height: AppSpacing.section),
        AppTextField(
          label: 'Description',
          controller: _description,
          hint: "Ce qui s'est passé, et quand",
          help:
              "L'équipe BookGo lira votre message et vous répondra ici. Les "
              'autres membres ne le voient pas.',
          error: status.fieldErrors[SendReportViewModel.description],
          onChanged: (_) =>
              viewModel.clearError(SendReportViewModel.description),
          textCapitalization: TextCapitalization.sentences,
          readOnly: status.isSending,
          lines: 4,
        ),
        if (page.reports.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          _Reports(page.reports),
        ],
      ],
    );
  }
}

class _Reports extends StatelessWidget {
  const _Reports(this.reports);

  final List<Incident> reports;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.section,
      children: [
        Semantics(
          container: true,
          header: true,
          child: const Text(
            'Vos signalements pour cet emprunt',
            style: AppTextStyles.title,
          ),
        ),
        for (final report in reports) _Report(report),
      ],
    );
  }
}

class _Report extends StatelessWidget {
  const _Report(this.report);

  final Incident report;

  @override
  Widget build(BuildContext context) {
    final resolution = report.resolution;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.tight,
        children: [
          StatusBadge.incident(report.status),
          Text(report.category.label, style: AppTextStyles.title),
          Text(
            formatDayAndTime(report.createdAt),
            style: AppTextStyles.supporting.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            report.description,
            style: AppTextStyles.body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (resolution != null)
            Text('Réponse de BookGo : $resolution', style: AppTextStyles.body),
        ],
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement du signalement',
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
          SkeletonBlock(width: 0.6, height: 20),
          SizedBox(height: AppSpacing.section),
          SkeletonBlock(width: 0.3, height: 20),
          SizedBox(height: AppSpacing.tight),
          SkeletonBlock(height: 48),
          SizedBox(height: AppSpacing.section),
          SkeletonBlock(width: 0.4, height: 20),
          SizedBox(height: AppSpacing.tight),
          SkeletonBlock(height: 120),
        ],
      ),
    );
  }
}
