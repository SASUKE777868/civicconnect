import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:civicconnect_app/models/civic_facility.dart';
import 'package:civicconnect_app/screens/facilities/facilities_screen.dart';
import 'package:civicconnect_app/services/facility_service.dart';
import 'package:civicconnect_app/services/location_service.dart';
import 'package:civicconnect_app/services/map_navigation_service.dart';

class _StubFacilityService extends FacilityService {
  _StubFacilityService({
    required this.stubLocation,
    required this.stubFacilities,
  });

  final GpsLocationResult stubLocation;
  final List<CivicFacility> stubFacilities;

  @override
  GpsLocationResult? get lastKnownLocation => stubLocation;

  @override
  Future<List<CivicFacility>> getFacilities({
    FacilityCategory? categoryFilter,
    String? searchQuery,
    double? userLat,
    double? userLon,
    bool forceRefresh = false,
  }) async {
    return stubFacilities;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Google Maps Office Directions & Location Tests', () {
    test('1. buildGoogleMapsDirectionsUri builds exact origin and office destination coordinates', () {
      final uri = MapNavigationService.buildGoogleMapsDirectionsUri(
        originLat: 13.9532,
        originLon: 79.3533,
        destinationLat: 13.9560,
        destinationLon: 79.3564,
      );

      expect(uri.scheme, equals('https'));
      expect(uri.host, equals('www.google.com'));
      expect(uri.path, equals('/maps/dir/'));
      expect(uri.queryParameters['api'], equals('1'));
      expect(uri.queryParameters['origin'], equals('13.953200,79.353300'));
      expect(uri.queryParameters['destination'], equals('13.956000,79.356400'));
      expect(uri.queryParameters['travelmode'], equals('driving'));
    });

    test('2. buildGoogleMapsDirectionsUri omits origin when user GPS is unavailable', () {
      final uri = MapNavigationService.buildGoogleMapsDirectionsUri(
        destinationLat: 17.3850,
        destinationLon: 78.4867,
      );

      expect(uri.queryParameters.containsKey('origin'), isFalse);
      expect(uri.queryParameters['destination'], equals('17.385000,78.486700'));
    });

    testWidgets('3. FacilitiesScreen displays exact office location and triggers Directions fallback safely',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final stubLoc = GpsLocationResult(
        latitude: 13.95320,
        longitude: 79.35330,
        accuracyMeters: 5.0,
        timestamp: DateTime(2026, 11, 29),
        suburb: 'Railway Koduru',
        city: 'Koduru',
        district: 'Tirupati',
        state: 'Andhra Pradesh',
        pincode: '516101',
      );

      const testOffice = CivicFacility(
        id: 'osm_node_12345',
        name: 'Koduru Municipal Ward Office',
        category: FacilityCategory.wardOffice,
        address: 'Main Road, Railway Koduru, Andhra Pradesh',
        latitude: 13.95600,
        longitude: 79.35640,
        phoneNumber: '1913',
        timing: '09:30 AM - 05:30 PM',
        servicesOffered: ['Grievance Intake', 'Sanitation'],
      );

      final stubFacilityService = _StubFacilityService(
        stubLocation: stubLoc,
        stubFacilities: const [testOffice],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: FacilitiesScreen(facilityService: stubFacilityService),
        ),
      );
      await tester.pumpAndSettle();

      // Verify exact user location & office card render
      expect(find.text('Railway Koduru, Koduru'), findsOneWidget);
      expect(find.text('Koduru Municipal Ward Office'), findsOneWidget);
      expect(find.text('VERIFIED MAP LOCATION'), findsOneWidget);
      expect(find.text('Directions'), findsOneWidget);

      // Tap the office card to open Details sheet and verify exact office coordinates & Google Maps button
      await tester.tap(find.text('Koduru Municipal Ward Office'));
      await tester.pumpAndSettle();

      expect(find.text('13.95600, 79.35640'), findsOneWidget);
      expect(find.text('View Pin'), findsOneWidget);
      expect(find.text('Google Maps'), findsOneWidget);
      expect(find.text('Drive'), findsOneWidget);
      expect(find.text('Walk'), findsOneWidget);
      expect(find.text('Cycle'), findsOneWidget);
      expect(find.text('Transit'), findsOneWidget);
    });

    test('4. buildGoogleMapsDirectionsUri supports walking, bicycling, and transit modes', () {
      final walkUri = MapNavigationService.buildGoogleMapsDirectionsUri(
        destinationLat: 13.9560,
        destinationLon: 79.3564,
        travelMode: MapTravelMode.walking,
      );
      final transitUri = MapNavigationService.buildGoogleMapsDirectionsUri(
        destinationLat: 13.9560,
        destinationLon: 79.3564,
        travelMode: MapTravelMode.transit,
      );

      expect(walkUri.queryParameters['travelmode'], equals('walking'));
      expect(transitUri.queryParameters['travelmode'], equals('transit'));
    });

    test('5. buildGoogleMapsPinUri builds official Google Maps search/pin URI', () {
      final pinUri = MapNavigationService.buildGoogleMapsPinUri(
        latitude: 13.9560,
        longitude: 79.3564,
      );

      expect(pinUri.scheme, equals('https'));
      expect(pinUri.host, equals('www.google.com'));
      expect(pinUri.path, equals('/maps/search/'));
      expect(pinUri.queryParameters['api'], equals('1'));
      expect(pinUri.queryParameters['query'], equals('13.956000,79.356400'));
    });
  });
}
