import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/models/app_exception.dart';
import '../../../../domain/models/delivery.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_content.dart';
import '../view_models/delivery_code_view_model.dart';

/// M08, code that the member gives to the driver.
class DeliveryCodeCard extends ConsumerWidget {
  const DeliveryCodeCard(this.codeKey, {super.key});

  final CodeKey codeKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = deliveryCodeViewModelProvider(codeKey);
    final isPickup = codeKey.operation == CodeOperation.pickup;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.inset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.list,
          children: [
            Semantics(
              container: true,
              header: true,
              child: Text(
                isPickup ? 'Votre code de collecte' : 'Votre code de livraison',
                style: AppTextStyles.label,
              ),
            ),
            AsyncContent(
              value: ref.watch(provider),
              loading: const _CodeSkeleton(),
              error: (error) => _Lines([
                Text(switch (error) {
                  AppException(code: AppException.networkCode) =>
                    "Le code n'a pas pu être chargé. Vérifiez votre réseau.",
                  AppException(:final message) => message,
                  _ => "Le code n'a pas pu être chargé.",
                }, style: AppTextStyles.body),
                OutlinedButton(
                  onPressed: ref.read(provider.notifier).retry,
                  child: const Text('Réessayer'),
                ),
              ]),
              data: (code) => _Lines([
                Semantics(
                  container: true,
                  child: Text(
                    '${code.substring(0, 3)}\u00A0${code.substring(3)}',
                    // Read digit by digit.
                    semanticsLabel: code.split('').join(' '),
                    style: AppTextStyles.headline.copyWith(letterSpacing: 2.24),
                  ),
                ),
                Text(
                  isPickup
                      ? 'Donnez ce code au livreur uniquement quand vous lui '
                            'remettez le livre.'
                      : 'Donnez ce code au livreur uniquement quand vous '
                            'recevez le livre.',
                  style: AppTextStyles.body,
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.list,
      children: children,
    );
  }
}

class _CodeSkeleton extends StatelessWidget {
  const _CodeSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement du code',
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          width: 144,
          height: 36,
          decoration: BoxDecoration(
            // The gray of the other skeletons does not show on a card.
            color: AppColors.bgApp,
            borderRadius: BorderRadius.circular(AppRadius.cover),
          ),
        ),
      ),
    );
  }
}
