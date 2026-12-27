import 'package:civicconnect_app/models/municipal_hierarchy.dart';
import 'package:civicconnect_app/screens/profile/municipal_hierarchy_screen.dart';
import 'package:civicconnect_app/services/citizen_profile_service.dart';
import 'package:civicconnect_app/services/municipal_hierarchy_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MunicipalHierarchyService Proximity & 5-Tier Hierarchy Tests', () {
    late MunicipalHierarchyService service;

    setUp(() {
      service = MunicipalHierarchyService();
    });

    test('1. findNearestCorporation returns GVMC for Visakhapatnam coordinates', () {
      // Visakhapatnam coordinates (17.72, 83.30)
      final corp = service.findNearestCorporation(17.7215, 83.3080);
      expect(corp.shortName, 'GVMC');
      expect(corp.city, 'Visakhapatnam');
      expect(corp.state, 'Andhra Pradesh');
    });

    test('2. findNearestCorporation returns GHMC for Hyderabad coordinates', () {
      // Hyderabad coordinates (17.40, 78.47)
      final corp = service.findNearestCorporation(17.4065, 78.4772);
      expect(corp.shortName, 'GHMC');
      expect(corp.city, 'Hyderabad');
      expect(corp.state, 'Telangana');
    });

    test('3. findNearestCorporation returns BBMP for Bengaluru coordinates', () {
      // Bengaluru coordinates (12.97, 77.59)
      final corp = service.findNearestCorporation(12.9716, 77.5946);
      expect(corp.shortName, 'BBMP');
      expect(corp.city, 'Bengaluru');
      expect(corp.state, 'Karnataka');
    });

    test('4. buildHierarchyLevels produces exact 5 levels from the official reference chart', () {
      final corp = MunicipalHierarchyService.knownCorporations.first;
      final levels = service.buildHierarchyLevels(corporation: corp);

      expect(levels.length, 5);

      // Level 1: State Government (Municipal Administration Department)
      expect(levels[0].levelIndex, 1);
      expect(levels[0].title, 'State Government');
      expect(levels[0].standardRole, 'Municipal Administration Department');

      // Level 2: Municipal Corporation (Commissioner / Mayor)
      expect(levels[1].levelIndex, 2);
      expect(levels[1].title, 'Municipal Corporation');
      expect(levels[1].standardRole, 'Commissioner / Mayor');

      // Level 3: Zones / Zonal Offices
      expect(levels[2].levelIndex, 3);
      expect(levels[2].title, 'Zones / Zonal Offices');

      // Level 4: Circles / Circle Offices
      expect(levels[3].levelIndex, 4);
      expect(levels[3].title, 'Circles / Circle Offices');

      // Level 5: Wards / Ward Offices
      expect(levels[4].levelIndex, 5);
      expect(levels[4].title, 'Wards / Ward Offices');
    });

    test('5. resolveHierarchyFromProfile correctly falls back to name matching if GPS is absent', () {
      const profile = CitizenProfile(
        fullName: 'Citizen Kumar',
        city: 'Hyderabad',
        state: 'Telangana',
        ward: 'Ward 142 (Begumpet)',
      );

      final result = service.resolveHierarchyFromProfile(profile);
      expect(result.corporation.shortName, 'GHMC');
      expect(result.assignedWard, 'Ward 142 (Begumpet)');
      expect(result.levels.length, 5);
    });

    test('6. CitizenProfile serialization preserves secured location and municipal office fields', () {
      final now = DateTime.now();
      final profile = CitizenProfile(
        fullName: 'Ravi Teja',
        latitude: 17.7215,
        longitude: 83.3080,
        isLocationSecured: true,
        securedLocationTimestamp: now,
        municipalCorporation: 'Greater Visakhapatnam Municipal Corporation',
        zonalOffice: 'Zone III (Central)',
        circleOffice: 'Circle 3 - Dwaraka Nagar',
        wardOffice: 'Ward 42 (MVP Colony)',
        stateDepartment: 'Municipal Administration & Urban Development (MA&UD)',
      );

      final map = profile.toMap();
      expect(map['isLocationSecured'], true);
      expect(map['latitude'], 17.7215);
      expect(map['longitude'], 83.3080);
      expect(map['municipalCorporation'], 'Greater Visakhapatnam Municipal Corporation');
      expect(map['zonalOffice'], 'Zone III (Central)');
      expect(map['circleOffice'], 'Circle 3 - Dwaraka Nagar');
      expect(map['wardOffice'], 'Ward 42 (MVP Colony)');

      final restored = CitizenProfile.fromMap(map);
      expect(restored.isLocationSecured, true);
      expect(restored.latitude, 17.7215);
      expect(restored.longitude, 83.3080);
      expect(restored.municipalCorporation, 'Greater Visakhapatnam Municipal Corporation');
      expect(restored.zonalOffice, 'Zone III (Central)');
      expect(restored.circleOffice, 'Circle 3 - Dwaraka Nagar');
      expect(restored.wardOffice, 'Ward 42 (MVP Colony)');
    });

    test('7. resolveCorporationForLocation resolves Gram Panchayat with 5-tier rural structure', () {
      final corp = service.resolveCorporationForLocation(
        latitude: 16.8000,
        longitude: 81.5000,
        city: 'Tadepalligudem Rural',
        district: 'West Godavari',
        state: 'Andhra Pradesh',
        suburb: 'Pentapadu',
        isGramPanchayat: true,
      );

      expect(corp.name, contains('Gram Panchayat'));
      expect(corp.commissionerTitle, contains('Panchayat Secretary'));

      final levels = service.buildHierarchyLevels(corporation: corp);
      expect(levels.length, 5);
      expect(levels[0].title, 'State Government');
      expect(levels[0].standardRole, contains('Panchayati Raj'));
      expect(levels[1].title, contains('District Administration'));
      expect(levels[2].title, contains('Mandal Praja Parishad'));
      expect(levels[3].title, contains('Gram Panchayat Office'));
      expect(levels[4].title, contains('Grama Sachivalayam'));
    });

    test('8. resolveHierarchyFromGps dynamically synthesizes local municipality for any Indian town', () {
      final result = service.resolveHierarchyFromGps(
        latitude: 16.9890,
        longitude: 82.2474,
        detectedCity: 'Kakinada',
        detectedDistrict: 'Kakinada',
        detectedState: 'Andhra Pradesh',
        detectedSuburb: 'Suryaraopeta',
        isGramPanchayat: false,
      );

      expect(result.corporation.name, contains('Kakinada Municipality'));
      expect(result.assignedWard, 'Suryaraopeta');
      expect(result.formattedAddress, contains('Kakinada'));
      expect(result.levels.length, 5);
      expect(result.levels[1].assignedEntity, contains('Kakinada Municipality'));
    });

    test('9. findNearestCorporation returns Tirupati Municipal Corporation for Tirupati coordinates', () {
      final corp = service.findNearestCorporation(13.6288, 79.4192);
      expect(corp.shortName, 'MCT');
      expect(corp.city, 'Tirupati');
      expect(corp.state, 'Andhra Pradesh');
    });

    test('10. findNearestCorporation returns Guntur Municipal Corporation for Guntur coordinates', () {
      final corp = service.findNearestCorporation(16.3067, 80.4365);
      expect(corp.shortName, 'GMC');
      expect(corp.city, 'Guntur');
      expect(corp.state, 'Andhra Pradesh');
    });

    test('11. findNearestCorporation returns Pune Municipal Corporation for Pune coordinates', () {
      final corp = service.findNearestCorporation(18.5204, 73.8567);
      expect(corp.shortName, 'PMC');
      expect(corp.city, 'Pune');
      expect(corp.state, 'Maharashtra');
    });

    test('12. findNearestCorporation returns Coimbatore Corporation for Coimbatore coordinates', () {
      final corp = service.findNearestCorporation(11.0168, 76.9558);
      expect(corp.shortName, 'CCMC');
      expect(corp.city, 'Coimbatore');
      expect(corp.state, 'Tamil Nadu');
    });

    test('13. resolveHierarchyFromGps returns true nearest corporation with local offices under 5 km', () {
      // User in Tirupati near Balaji Colony
      final result = service.resolveHierarchyFromGps(
        latitude: 13.6300,
        longitude: 79.4200,
        detectedCity: 'Tirupati',
      );

      expect(result.corporation.shortName, 'MCT');
      expect(result.distanceKm, lessThan(5.0)); // Headquarters within 5 km
      expect(result.nearbyOffices.isNotEmpty, true);

      // Verify ward office is in close proximity (< 1.5 km)
      final wardOffice = result.nearbyOffices.firstWhere(
        (o) => o.type == MunicipalOfficeType.wardOffice,
      );
      expect(wardOffice.distanceKm, lessThan(1.5));
    });
  });

  group('MunicipalHierarchyScreen Widget Tests', () {
    testWidgets('Renders official 5-tier hierarchy, arrows, and exact reference footnote',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final service = MunicipalHierarchyService();
      final sampleHierarchy = service.resolveHierarchyFromGps(
        latitude: 17.7215,
        longitude: 83.3080,
        userPreferredWard: 'Ward 42 (MVP Colony)',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalHierarchyScreen(
            initialHierarchy: sampleHierarchy,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Verify main title matching the image
      expect(
        find.text('Municipal Corporation office hierarchy'),
        findsOneWidget,
      );

      // 2. Verify all 5 levels are rendered
      expect(find.text('State Government'), findsOneWidget);
      expect(find.text('Municipal Administration Department'), findsOneWidget);

      expect(find.text('Municipal Corporation'), findsOneWidget);
      expect(find.text('Commissioner / Mayor'), findsOneWidget);

      expect(find.text('Zones / Zonal Offices'), findsOneWidget);
      expect(find.text('Circles / Circle Offices'), findsOneWidget);
      expect(find.text('Wards / Ward Offices'), findsOneWidget);

      // 3. Verify directional arrows ↓ are rendered
      expect(find.text('↓'), findsNWidgets(4));

      // 4. Verify exact footnote matching the image
      expect(
        find.text(
          'This is a general administrative structure; the exact levels and titles vary by state and corporation.',
        ),
        findsOneWidget,
      );

      // 5. Verify action button
      expect(
        find.text('Secure Live Location & Corporation'),
        findsOneWidget,
      );
    });

    testWidgets('Tapping hierarchy card expands assigned entity and officer details',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final service = MunicipalHierarchyService();
      final sampleHierarchy = service.resolveHierarchyFromGps(
        latitude: 17.7215,
        longitude: 83.3080,
        userPreferredWard: 'Ward 42 (MVP Colony)',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MunicipalHierarchyScreen(
            initialHierarchy: sampleHierarchy,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap on Wards / Ward Offices card to expand it
      await tester.tap(find.text('Wards / Ward Offices'));
      await tester.pumpAndSettle();

      // Verify expanded details
      expect(find.textContaining('Ward Administrative Secretary'), findsOneWidget);
    });

    test('All 5 hierarchy levels match locality-specific Zone, Circle, and Ward accurately', () {
      final service = MunicipalHierarchyService();

      // Visakhapatnam Gajuwaka locality -> Zone IV (Gajuwaka)
      final gvmcResult = service.resolveHierarchyFromGps(
        latitude: 17.7000,
        longitude: 83.2100,
        detectedCity: 'Visakhapatnam',
        detectedState: 'Andhra Pradesh',
        detectedSuburb: 'Gajuwaka',
      );
      expect(gvmcResult.corporation.shortName, 'GVMC');
      expect(gvmcResult.levels.length, 5);
      expect(gvmcResult.assignedZone, contains('Gajuwaka'));
      expect(gvmcResult.assignedWard, 'Gajuwaka');
      expect(gvmcResult.levels[2].assignedEntity, contains('Gajuwaka'));
      expect(gvmcResult.levels[4].assignedEntity, 'Gajuwaka');

      // Hyderabad Jubilee Hills locality -> Circle 18 - Jubilee Hills
      final ghmcResult = service.resolveHierarchyFromGps(
        latitude: 17.4326,
        longitude: 78.4071,
        detectedCity: 'Hyderabad',
        detectedState: 'Telangana',
        detectedSuburb: 'Jubilee Hills',
      );
      expect(ghmcResult.corporation.shortName, 'GHMC');
      expect(ghmcResult.assignedCircle, contains('Jubilee Hills'));
      expect(ghmcResult.levels[3].assignedEntity, contains('Jubilee Hills'));
    });

    test('Distinct town beyond 18 km metro boundary keeps its own localized municipality', () {
      final service = MunicipalHierarchyService();
      // Tenali (~26 km south of Vijayawada 16.5062, 80.6480)
      final townResult = service.resolveHierarchyFromGps(
        latitude: 16.2428,
        longitude: 80.6400,
        detectedCity: 'Tenali',
        detectedDistrict: 'Tenali',
        detectedState: 'Andhra Pradesh',
        detectedSuburb: 'Morrispet',
      );
      expect(townResult.corporation.name, contains('Tenali'));
      expect(townResult.corporation.shortName, isNot('VMC'));
      expect(townResult.assignedWard, 'Morrispet');
      expect(townResult.levels.length, 5);
    });
  });
}
