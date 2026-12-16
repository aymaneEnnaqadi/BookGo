import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/message_block.dart';

/// M05 - Mes emprunts. Nobody can borrow before milestone 4, so it is empty.
class ActivityView extends StatelessWidget {
  const ActivityView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.inset),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Mes emprunts', style: AppTextStyles.headline),
                    Expanded(
                      child: MessageBlock(
                        title: 'Aucun emprunt pour le moment',
                        message: 'Trouvez un livre à emprunter.',
                        action: 'Trouver un livre',
                        onAction: () => context.go(AppRoutes.home),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
