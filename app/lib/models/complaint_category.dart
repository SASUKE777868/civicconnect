import 'package:flutter/material.dart';
import '../services/app_translations.dart';

/// ComplaintCategory defines all supported civic reporting domains.
enum ComplaintCategory {
  roadPothole(
    id: 'road_pothole',
    displayName: 'Road / Pothole',
    shortDescription: 'Damaged roads, potholes, broken sidewalks',
    icon: Icons.alt_route_rounded,
  ),
  garbage(
    id: 'garbage',
    displayName: 'Garbage',
    shortDescription: 'Overflowing bins, uncollected waste, illegal dumping',
    icon: Icons.delete_outline_rounded,
  ),
  waterSupply(
    id: 'water_supply',
    displayName: 'Water Supply',
    shortDescription: 'No water, contaminated supply, pipe leakages',
    icon: Icons.water_drop_outlined,
  ),
  drainage(
    id: 'drainage',
    displayName: 'Drainage',
    shortDescription: 'Blocked drains, sewer overflow, stormwater issues',
    icon: Icons.waves_rounded,
  ),
  streetLight(
    id: 'street_light',
    displayName: 'Street Light',
    shortDescription: 'Non-functional lights, flickering, damaged poles',
    icon: Icons.lightbulb_outline_rounded,
  ),
  traffic(
    id: 'traffic',
    displayName: 'Traffic',
    shortDescription: 'Faulty signals, congestion, missing signs',
    icon: Icons.traffic_rounded,
  ),
  other(
    id: 'other',
    displayName: 'Other',
    shortDescription: 'General municipal issues not listed above',
    icon: Icons.category_outlined,
  );

  const ComplaintCategory({
    required this.id,
    required this.displayName,
    required this.shortDescription,
    required this.icon,
  });

  final String id;
  final String displayName;
  final String shortDescription;
  final IconData icon;

  String get localizedName {
    switch (this) {
      case ComplaintCategory.roadPothole:
        return 'cat_roads'.tr;
      case ComplaintCategory.waterSupply:
        return 'cat_water'.tr;
      case ComplaintCategory.garbage:
        return 'cat_garbage'.tr;
      case ComplaintCategory.streetLight:
        return 'cat_lighting'.tr;
      case ComplaintCategory.drainage:
        return 'cat_drainage'.tr;
      case ComplaintCategory.traffic:
        return 'cat_electricity'.tr;
      case ComplaintCategory.other:
        return 'cat_other'.tr;
    }
  }
}
