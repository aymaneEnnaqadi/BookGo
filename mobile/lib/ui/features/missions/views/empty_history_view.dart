import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/message_block.dart';

/// Tab of the driver space that has no content until L04, in milestone 7.
class EmptyHistoryView extends StatelessWidget {
  const EmptyHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.inset),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  header: true,
                  child: const Text(
                    'Historique',
                    style: AppTextStyles.headline,
                  ),
                ),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.all(AppSpacing.inset),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: MessageBlock(
                  title: 'Aucune mission terminée',
                  message: "Vos missions passées s'afficheront ici.",
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
