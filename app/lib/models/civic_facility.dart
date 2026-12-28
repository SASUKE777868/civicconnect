import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

enum FacilityCategory {
  municipalityHq('Municipality / Corp HQ', Icons.location_city_rounded, Color(0xFF0B2545)),
  wardOffice('Ward Office', Icons.account_balance_outlined, Color(0xFF0F2942)),
  panchayatOffice('Gram Panchayat / Mandal', Icons.holiday_village_outlined, Color(0xFF138808)),
  healthCentre('Health Centre', Icons.local_hospital_outlined, Color(0xFF059669)),
  wasteManagement('Sanitation / Waste', Icons.delete_outline, Color(0xFFD97706)),
  waterBoard('Water Supply', Icons.water_drop_outlined, Color(0xFF0284C7)),
  emergency('Emergency Cell', Icons.emergency_outlined, Color(0xFFDC2626));

  const FacilityCategory(this.displayName, this.icon, this.accentColor);
  final String displayName;
  final IconData icon;
  final Color accentColor;
}

class CivicFacility {
  const CivicFacility({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.phoneNumber,
    required this.timing,
    required this.servicesOffered,
    this.officerInCharge,
  });

  final String id;
  final String name;
  final FacilityCategory category;
  final String address;
  final double latitude;
  final double longitude;
  final String phoneNumber;
  final String timing;
  final List<String> servicesOffered;
  final String? officerInCharge;

  /// Calculate Euclidean geographic distance from a given point in meters
  double distanceMeters(double fromLat, double fromLon) {
    return Geolocator.distanceBetween(fromLat, fromLon, latitude, longitude);
  }

  /// Format distance into a citizen-readable string (e.g. "850 m" or "2.3 km")
  String formattedDistance(double fromLat, double fromLon) {
    final meters = distanceMeters(fromLat, fromLon);
    if (meters < 1000) {
      return '${meters.round()} m away';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km away';
  }
}
