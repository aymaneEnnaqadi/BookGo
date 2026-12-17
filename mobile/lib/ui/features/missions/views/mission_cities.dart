import 'package:flutter/material.dart';

import '../../../../domain/models/delivery.dart';
import '../../../core/theme/app_tokens.dart';

/// The way of a mission in a list, with the cities that the server knows.
class MissionCities extends StatelessWidget {
  const MissionCities(this.mission, {super.key, required this.style});

  static bool isKnown(MissionSummary mission) =>
      mission.pickupCity != null || mission.destinationCity != null;

  /// At least one of its cities is known.
  final MissionSummary mission;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final MissionSummary(:pickupCity, :destinationCity) = mission;
    if (pickupCity == null) return Text('Vers $destinationCity', style: style);
    if (destinationCity == null) {
      return Text('Depuis $pickupCity', style: style);
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.icon,
      children: [
        Text(pickupCity, style: style),
        const Icon(
          Icons.arrow_forward_rounded,
          size: 18,
          color: AppColors.textSecondary,
          semanticLabel: 'vers',
        ),
        Text(destinationCity, style: style),
      ],
    );
  }
}
