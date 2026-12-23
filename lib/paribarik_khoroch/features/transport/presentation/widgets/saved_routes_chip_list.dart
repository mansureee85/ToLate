import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/models/transport_route_model.dart';

class SavedRoutesChipList extends StatelessWidget {
  final List<TransportRouteModel> routes;
  final ValueChanged<TransportRouteModel> onRouteSelected;

  const SavedRoutesChipList({
    super.key,
    required this.routes,
    required this.onRouteSelected,
  });

  @override
  Widget build(BuildContext context) {
    if (routes.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.star, size: 16, color: AppColors.accent),
            SizedBox(width: 4),
            Text(
              'Quick Saved & Favorite Routes (Tap to apply)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: routes.map((r) {
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: ActionChip(
                  avatar: const Icon(Icons.directions_bus, size: 16, color: AppColors.primary),
                  label: Text('${r.fromLocation} → ${r.toLocation} (${r.transportMode.name})'),
                  onPressed: () => onRouteSelected(r),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

