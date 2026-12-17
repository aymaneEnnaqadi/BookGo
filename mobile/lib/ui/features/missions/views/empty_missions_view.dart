import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/message_block.dart';

/// Tabs of the driver space that have no content yet: L01 comes with
/// milestone 6, and L04 with milestone 7.
class EmptyMissionsView extends StatelessWidget {
  const EmptyMissionsView.available({super.key})
    : title = 'Missions',
      emptyTitle = 'Aucune mission',
      message = "Les livraisons à faire s'afficheront ici.";

  const EmptyMissionsView.history({super.key})
    : title = 'Historique',
      emptyTitle = 'Aucune mission terminée',
      message = "Vos missions passées s'afficheront ici.";

  final String title;
  final String emptyTitle;
  final String message;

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
                  child: Text(title, style: AppTextStyles.headline),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.inset),
              sliver: SliverFillRemaining(
                hasScrollBody: false,
                child: MessageBlock(title: emptyTitle, message: message),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
