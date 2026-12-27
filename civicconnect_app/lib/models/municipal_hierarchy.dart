import 'package:flutter/material.dart';

/// Data model representing a level in the Indian Municipal Corporation Office Hierarchy.
/// Conforms to the administrative structure:
/// 1. State Government (Municipal Administration Department)
/// 2. Municipal Corporation (Commissioner / Mayor)
/// 3. Zones / Zonal Offices
/// 4. Circles / Circle Offices
/// 5. Wards / Ward Offices
class HierarchyLevel {
  const HierarchyLevel({
    required this.levelIndex,
    required this.title,
    required this.standardRole,
    required this.assignedEntity,
    required this.officerInCharge,
    required this.cardColor,
    required this.textColor,
    required this.icon,
    this.contactInfo,
    this.jurisdictionScope,
  });

  /// Hierarchical level (1 = Top State, 5 = Local Ward).
  final int levelIndex;

  /// Display title from the official hierarchy (e.g. 'State Government', 'Municipal Corporation').
  final String title;

  /// Standard administrative role or title (e.g. 'Municipal Administration Department', 'Commissioner / Mayor').
  final String standardRole;

  /// Real-world assigned entity based on citizen's secured location (e.g. 'Government of Andhra Pradesh - MA&UD').
  final String assignedEntity;

  /// Designation of the commanding officer or representative.
  final String officerInCharge;

  /// Header / card background tint.
  final Color cardColor;

  /// Primary text color.
  final Color textColor;

  /// Visual administrative icon.
  final IconData icon;

  /// Official phone / portal contact if available.
  final String? contactInfo;

  /// Scope description (e.g. 'Entire State', 'Metropolitan City', 'Zone 3 (Central)').
  final String? jurisdictionScope;
}

/// Information model for a recognized Municipal Corporation in India.
class MunicipalCorporationInfo {
  const MunicipalCorporationInfo({
    required this.id,
    required this.name,
    required this.shortName,
    required this.state,
    required this.stateDepartment,
    required this.city,
    required this.district,
    required this.headquarters,
    required this.latitude,
    required this.longitude,
    required this.commissionerTitle,
    required this.mayorTitle,
    required this.helpline,
    required this.website,
    required this.zones,
    required this.circles,
    required this.wards,
  });

  final String id;
  final String name;
  final String shortName;
  final String state;
  final String stateDepartment;
  final String city;
  final String district;
  final String headquarters;
  final double latitude;
  final double longitude;
  final String commissionerTitle;
  final String mayorTitle;
  final String helpline;
  final String website;
  final List<String> zones;
  final List<String> circles;
  final List<String> wards;
}

enum MunicipalOfficeType {
  headquarters('Corporation / Municipality HQ', Icons.location_city_rounded, Color(0xFF0B2545)),
  zonalOffice('Zonal Office', Icons.domain_rounded, Color(0xFF1E3A8A)),
  circleOffice('Circle / Divisional Office', Icons.account_balance_rounded, Color(0xFF0284C7)),
  wardOffice('Ward Secretariat / Ward Office', Icons.holiday_village_rounded, Color(0xFF0D9488)),
  panchayatOffice('Gram Panchayat / Mandal Office', Icons.nature_people_rounded, Color(0xFF15803D));

  const MunicipalOfficeType(this.displayName, this.icon, this.accentColor);
  final String displayName;
  final IconData icon;
  final Color accentColor;
}

/// Data model representing a physical nearby municipal office with real-world address,
/// GPS coordinates, officer in charge, and public citizen service counters.
class NearbyMunicipalOffice {
  const NearbyMunicipalOffice({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.officerInCharge,
    required this.timing,
    required this.phoneNumber,
    required this.services,
    this.jurisdiction,
    this.email,
    this.hasVerifiedCoordinates = false,
  });

  final String id;
  final String name;
  final MunicipalOfficeType type;
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final String officerInCharge;
  final String timing;
  final String phoneNumber;
  final List<String> services;
  final String? jurisdiction;
  final String? email;
  final bool hasVerifiedCoordinates;

  /// Distance formatted for citizen display (e.g. "450 m away" or "2.3 km away").
  String get formattedDistance {
    if (distanceKm < 1.0) {
      return '${(distanceKm * 1000).round()} m away';
    }
    return '${distanceKm.toStringAsFixed(1)} km away';
  }
}

/// Step describing how a municipal corporation works and handles governance & complaints.
class MunicipalWorkingStep {
  const MunicipalWorkingStep({
    required this.stepNumber,
    required this.title,
    required this.actor,
    required this.description,
    required this.icon,
  });

  final int stepNumber;
  final String title;
  final String actor;
  final String description;
  final IconData icon;
}

/// Classification level of Urban / Rural Local Bodies within a state (e.g. Corporation, Municipality, Town Panchayat).
class MunicipalityLevelInfo {
  const MunicipalityLevelInfo({
    required this.tierLevel,
    required this.levelName,
    required this.localName,
    required this.criteria,
    required this.administrativeHead,
    required this.electedHead,
    required this.responsibilities,
    this.countInState,
  });

  final int tierLevel;
  final String levelName;
  final String localName;
  final String criteria;
  final String administrativeHead;
  final String electedHead;
  final List<String> responsibilities;
  final String? countInState;
}

/// Comprehensive State-specific Municipal Governance profile covering administrative working and municipality tiers.
class StateMunicipalGovernance {
  const StateMunicipalGovernance({
    required this.stateName,
    required this.departmentName,
    required this.ministerTitle,
    required this.secretaryTitle,
    required this.governingAct,
    required this.helpline,
    required this.portalUrl,
    required this.workingOverview,
    required this.howItWorksSteps,
    required this.municipalityLevels,
    required this.majorCorporations,
  });

  final String stateName;
  final String departmentName;
  final String ministerTitle;
  final String secretaryTitle;
  final String governingAct;
  final String helpline;
  final String portalUrl;
  final String workingOverview;
  final List<MunicipalWorkingStep> howItWorksSteps;
  final List<MunicipalityLevelInfo> municipalityLevels;
  final List<String> majorCorporations;
}

/// Resolved result containing the nearby corporation, its 5-tier administrative hierarchy,
/// nearby offices, and full state governance model.
class MunicipalHierarchyResult {
  const MunicipalHierarchyResult({
    required this.corporation,
    required this.userLatitude,
    required this.userLongitude,
    required this.distanceKm,
    required this.assignedZone,
    required this.assignedCircle,
    required this.assignedWard,
    required this.levels,
    required this.securedAt,
    this.formattedAddress,
    this.nearbyOffices = const [],
    this.governance,
  });

  final MunicipalCorporationInfo corporation;
  final double userLatitude;
  final double userLongitude;
  final double distanceKm;
  final String assignedZone;
  final String assignedCircle;
  final String assignedWard;
  final List<HierarchyLevel> levels;
  final DateTime securedAt;
  final String? formattedAddress;
  final List<NearbyMunicipalOffice> nearbyOffices;
  final StateMunicipalGovernance? governance;

  /// Distance formatted for citizen display.
  String get formattedDistance {
    if (distanceKm < 1.0) {
      return '${(distanceKm * 1000).round()} m away';
    }
    return '${distanceKm.toStringAsFixed(1)} km away';
  }
}
