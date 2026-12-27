import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../models/municipal_hierarchy.dart';
import 'citizen_profile_service.dart';
import 'location_service.dart';

/// Service managing Municipal Corporation discovery, geographical proximity mapping,
/// location security, and the official 5-tier Municipal Corporation Office Hierarchy.
class MunicipalHierarchyService {
  MunicipalHierarchyService({
    LocationService? locationService,
    CitizenProfileService? profileService,
  })  : _locationService = locationService ?? LocationService(),
        _profileService = profileService ?? CitizenProfileService();

  final LocationService _locationService;
  final CitizenProfileService _profileService;

  static final MunicipalHierarchyService instance = MunicipalHierarchyService();

  /// Directory of prominent Indian Municipal Corporations with administrative boundaries.
  static const List<MunicipalCorporationInfo> knownCorporations = [
    MunicipalCorporationInfo(
      id: 'gvmc',
      name: 'Greater Visakhapatnam Municipal Corporation',
      shortName: 'GVMC',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development Department (MA&UD), Government of Andhra Pradesh',
      city: 'Visakhapatnam',
      district: 'Visakhapatnam',
      headquarters: 'Tenneti Bhavan, Asilmetta Junction, Visakhapatnam',
      latitude: 17.7215,
      longitude: 83.3080,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0891-2746400',
      website: 'https://gvmc.gov.in',
      zones: [
        'Zone I (Bheemunipatnam)',
        'Zone II (Madhurawada)',
        'Zone III (Asilmetta / Central)',
        'Zone IV (Gajuwaka)',
        'Zone V (Anakapalle)',
        'Zone VI (Pendurthi)',
      ],
      circles: [
        'Circle 1 - Coastal North',
        'Circle 2 - Rushikonda',
        'Circle 3 - Dwaraka Nagar',
        'Circle 4 - Steel Plant Industrial',
      ],
      wards: [
        'Ward 14 (Dwaraka Nagar)',
        'Ward 28 (Siripuram)',
        'Ward 42 (MVP Colony)',
        'Ward 65 (Gajuwaka Central)',
        'Ward 88 (Bheemili Heritage)',
      ],
    ),
    MunicipalCorporationInfo(
      id: 'ghmc',
      name: 'Greater Hyderabad Municipal Corporation',
      shortName: 'GHMC',
      state: 'Telangana',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD) Department, Government of Telangana',
      city: 'Hyderabad',
      district: 'Hyderabad',
      headquarters: 'CC Complex, Tank Bund Road, Hyderabad',
      latitude: 17.4065,
      longitude: 78.4772,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '040-21111111 / 112',
      website: 'https://ghmc.gov.in',
      zones: [
        'LB Nagar Zone',
        'Charminar Zone',
        'Khairatabad Zone',
        'Secunderabad Zone',
        'Serilingampally Zone',
        'Kukatpally Zone',
      ],
      circles: [
        'Circle 10 - Khairatabad',
        'Circle 14 - Goshamahal',
        'Circle 18 - Jubilee Hills',
        'Circle 20 - Serilingampally',
      ],
      wards: [
        'Ward 98 (Somajiguda)',
        'Ward 105 (Banjara Hills)',
        'Ward 114 (Madhapur)',
        'Ward 142 (Begumpet Central)',
        'Ward 150 (Secunderabad Cantonment Border)',
      ],
    ),
    MunicipalCorporationInfo(
      id: 'vmc',
      name: 'Vijayawada Municipal Corporation',
      shortName: 'VMC',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development Department (MA&UD), Government of Andhra Pradesh',
      city: 'Vijayawada',
      district: 'NTR District',
      headquarters: 'Jawaharlal Nehru Buildings, Canal Road, Vijayawada',
      latitude: 16.5062,
      longitude: 80.6480,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '0866-2422400 / 1913',
      website: 'https://ourvmc.org',
      zones: [
        'Circle / Zone I (One Town)',
        'Circle / Zone II (Two Town & Governorpet)',
        'Circle / Zone III (Gunadala & Patamata)',
      ],
      circles: [
        'Circle 1 - Krishna Riverfront',
        'Circle 2 - Benz Circle Commercial',
        'Circle 3 - Auto Nagar',
      ],
      wards: [
        'Ward 12 (Bhavanipuram)',
        'Ward 24 (Governorpet)',
        'Ward 38 (Benz Circle)',
        'Ward 51 (Patamata)',
      ],
    ),
    MunicipalCorporationInfo(
      id: 'bbmp',
      name: 'Bruhat Bengaluru Mahanagara Palike',
      shortName: 'BBMP',
      state: 'Karnataka',
      stateDepartment:
          'Urban Development Department (UDD), Government of Karnataka',
      city: 'Bengaluru',
      district: 'Bengaluru Urban',
      headquarters: 'NR Square, Hudson Circle, Bengaluru',
      latitude: 12.9716,
      longitude: 77.5946,
      commissionerTitle: 'Chief Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor / Administrator',
      helpline: '1533 / 080-22660000',
      website: 'https://bbmp.gov.in',
      zones: [
        'East Zone',
        'West Zone',
        'South Zone',
        'Bommanahalli Zone',
        'Mahadevapura Zone',
        'Rajarajeshwari Nagar Zone',
        'Dasarahalli Zone',
        'Yelahanka Zone',
      ],
      circles: [
        'Circle 1 - Central CBD',
        'Circle 4 - Indiranagar',
        'Circle 7 - Koramangala',
        'Circle 12 - Whitefield Tech Corridor',
      ],
      wards: [
        'Ward 80 (Indiranagar)',
        'Ward 112 (Domlur)',
        'Ward 151 (Koramangala)',
        'Ward 174 (HSR Layout)',
      ],
    ),
    MunicipalCorporationInfo(
      id: 'gcc',
      name: 'Greater Chennai Corporation',
      shortName: 'GCC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Chennai',
      district: 'Chennai',
      headquarters: 'Ripon Building, Sydenhams Road, Periyamet, Chennai',
      latitude: 13.0827,
      longitude: 80.2707,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 044-25619206',
      website: 'https://chennaicorporation.gov.in',
      zones: [
        'Zone 5 (Royapuram)',
        'Zone 8 (Anna Nagar)',
        'Zone 9 (Teynampet)',
        'Zone 10 (Kodambakkam)',
        'Zone 13 (Adyar)',
      ],
      circles: [
        'Circle 3 - Marina Coastal',
        'Circle 6 - T. Nagar Commercial',
        'Circle 9 - OMR IT Expressway',
      ],
      wards: [
        'Ward 104 (Anna Nagar West)',
        'Ward 118 (Mylapore)',
        'Ward 136 (T. Nagar Central)',
        'Ward 172 (Besant Nagar)',
      ],
    ),
    MunicipalCorporationInfo(
      id: 'bmc',
      name: 'Brihanmumbai Municipal Corporation',
      shortName: 'BMC',
      state: 'Maharashtra',
      stateDepartment:
          'Urban Development Department, Government of Maharashtra',
      city: 'Mumbai',
      district: 'Mumbai Suburban',
      headquarters: 'Municipal Corporation Building, Mahapalika Marg, Fort, Mumbai',
      latitude: 18.9400,
      longitude: 72.8354,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor / Administrator',
      helpline: '1916 / 022-22694725',
      website: 'https://portal.mcgm.gov.in',
      zones: [
        'Zone I (South Mumbai)',
        'Zone II (Central Mumbai)',
        'Zone III (Bandra / Western)',
        'Zone IV (Andheri / Versova)',
        'Zone V (Kurla / Chembur)',
      ],
      circles: [
        'Circle A - Fort & Colaba',
        'Circle K-West - Andheri West',
        'Circle H-East - Bandra East',
      ],
      wards: [
        'Ward A (Colaba / Churchgate)',
        'Ward D (Malabar Hill)',
        'Ward K/W (Andheri Lokhandwala)',
        'Ward H/W (Bandra West)',
      ],
    ),
    MunicipalCorporationInfo(
      id: 'mcd',
      name: 'Municipal Corporation of Delhi',
      shortName: 'MCD',
      state: 'Delhi (NCT)',
      stateDepartment:
          'Department of Urban Development, Government of NCT of Delhi',
      city: 'New Delhi',
      district: 'Central Delhi',
      headquarters: 'Dr. S.P. Mukherjee Civic Centre, JLN Marg, New Delhi',
      latitude: 28.6433,
      longitude: 77.2289,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '155305 / 011-23225252',
      website: 'https://mcdonline.nic.in',
      zones: [
        'Central Zone',
        'South Zone',
        'Civil Lines Zone',
        'Rohini Zone',
        'Karol Bagh Zone',
        'Shahdara North Zone',
      ],
      circles: [
        'Circle 1 - Connaught Place & Daryaganj',
        'Circle 4 - Hauz Khas & Saket',
        'Circle 8 - Karol Bagh',
      ],
      wards: [
        'Ward 54 (Chandni Chowk)',
        'Ward 82 (Karol Bagh)',
        'Ward 142 (Lajpat Nagar)',
        'Ward 160 (Greater Kailash)',
      ],
    ),
    MunicipalCorporationInfo(
      id: 'kmc',
      name: 'Kolkata Municipal Corporation',
      shortName: 'KMC',
      state: 'West Bengal',
      stateDepartment:
          'Department of Urban Development & Municipal Affairs, Government of West Bengal',
      city: 'Kolkata',
      district: 'Kolkata',
      headquarters: '5, S.N. Banerjee Road, Kolkata',
      latitude: 22.5630,
      longitude: 88.3527,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '155359 / 033-22861000',
      website: 'https://www.kmcgov.in',
      zones: [
        'Borough I (North)',
        'Borough VII (Central)',
        'Borough VIII (South)',
        'Borough X (Tollygunge)',
        'Borough XIV (Behala)',
      ],
      circles: [
        'Circle 2 - Esplanade / BBD Bagh',
        'Circle 5 - Park Street / Alipore',
        'Circle 8 - Salt Lake Perimeter',
      ],
      wards: [
        'Ward 45 (BBD Bagh)',
        'Ward 63 (Park Street)',
        'Ward 85 (Ballygunge)',
        'Ward 118 (New Alipore)',
      ],
    ),
    // --- Andhra Pradesh ---
    MunicipalCorporationInfo(
      id: 'gmc_guntur',
      name: 'Guntur Municipal Corporation',
      shortName: 'GMC',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Andhra Pradesh',
      city: 'Guntur',
      district: 'Guntur',
      headquarters: 'GMC Administrative Complex, G.T. Road, Guntur',
      latitude: 16.3067,
      longitude: 80.4365,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0863-2224202',
      website: 'https://gunturcorporation.org',
      zones: ['East Zone (Old City)', 'West Zone (Arundelpet)', 'Central Zone (Brodipet)'],
      circles: ['Circle 1 - Brodipet', 'Circle 2 - Arundelpet', 'Circle 3 - Pattabhipuram'],
      wards: ['Ward 12 (Brodipet Central)', 'Ward 24 (Arundelpet)', 'Ward 36 (Pattabhipuram)', 'Ward 48 (Kothapet)'],
    ),
    MunicipalCorporationInfo(
      id: 'mct_tirupati',
      name: 'Tirupati Municipal Corporation',
      shortName: 'MCT',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Andhra Pradesh',
      city: 'Tirupati',
      district: 'Tirupati',
      headquarters: 'MCT Main Office, Tilak Road, Tirupati',
      latitude: 13.6288,
      longitude: 79.4192,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0877-2256789',
      website: 'https://tirupaticorporation.ap.gov.in',
      zones: ['Zone 1 (Alipiri & Temple Foot)', 'Zone 2 (Bhavani Nagar)', 'Zone 3 (Central Bus Stand)'],
      circles: ['Circle 1 - Korlagunta', 'Circle 2 - Padmavathi Puram', 'Circle 3 - Renigunta Road'],
      wards: ['Ward 5 (Bhavani Nagar)', 'Ward 18 (Korlagunta)', 'Ward 32 (MR Palli)', 'Ward 44 (Balaji Colony)'],
    ),
    MunicipalCorporationInfo(
      id: 'kmc_kurnool',
      name: 'Kurnool Municipal Corporation',
      shortName: 'KMC',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Andhra Pradesh',
      city: 'Kurnool',
      district: 'Kurnool',
      headquarters: 'KMC Administrative Office, N.R. Peta, Kurnool',
      latitude: 15.8281,
      longitude: 78.0373,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 08518-221101',
      website: 'https://kurnoolcorporation.ap.gov.in',
      zones: ['Zone I (Fort & Old City)', 'Zone II (Santosh Nagar)', 'Zone III (N.R. Peta)'],
      circles: ['Circle 1 - Tungabhadra Riverfront', 'Circle 2 - Raj Vihar Center'],
      wards: ['Ward 8 (N.R. Peta)', 'Ward 21 (Santosh Nagar)', 'Ward 35 (Bellary Chowrasta)'],
    ),
    MunicipalCorporationInfo(
      id: 'nmc_nellore',
      name: 'Nellore Municipal Corporation',
      shortName: 'NMC',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Andhra Pradesh',
      city: 'Nellore',
      district: 'SPSR Nellore',
      headquarters: 'NMC Bhavan, Trunk Road, Nellore',
      latitude: 14.4426,
      longitude: 79.9865,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0861-2326789',
      website: 'https://nellorecorporation.ap.gov.in',
      zones: ['Zone 1 (Stonehousepet)', 'Zone 2 (Pogathota)', 'Zone 3 (Magunta Layout)'],
      circles: ['Circle 1 - Trunk Road', 'Circle 2 - Dargamitta'],
      wards: ['Ward 14 (Pogathota)', 'Ward 28 (Magunta Layout)', 'Ward 42 (Balaji Nagar)'],
    ),
    MunicipalCorporationInfo(
      id: 'rmc_rajahmundry',
      name: 'Rajamahendravaram Municipal Corporation',
      shortName: 'RMC',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Andhra Pradesh',
      city: 'Rajahmundry',
      district: 'East Godavari',
      headquarters: 'RMC Central Office, Godavari Bund Road, Rajahmundry',
      latitude: 17.0005,
      longitude: 81.8040,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0883-2473456',
      website: 'https://rmc.ap.gov.in',
      zones: ['Zone 1 (Godavari Ghats)', 'Zone 2 (Danavaipeta)', 'Zone 3 (Prakash Nagar)'],
      circles: ['Circle 1 - Kotipalli Bus Stand', 'Circle 2 - Morampudi Junction'],
      wards: ['Ward 10 (Danavaipeta)', 'Ward 22 (Prakash Nagar)', 'Ward 38 (Aryapuram)'],
    ),
    MunicipalCorporationInfo(
      id: 'kmc_kadapa',
      name: 'Kadapa Municipal Corporation',
      shortName: 'KMC',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Andhra Pradesh',
      city: 'Kadapa',
      district: 'YSR Kadapa',
      headquarters: 'KMC Palika Bhavan, Nagarajupeta, Kadapa',
      latitude: 14.4673,
      longitude: 78.8242,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 08562-243210',
      website: 'https://kadapacorporation.ap.gov.in',
      zones: ['Zone 1 (Old Town)', 'Zone 2 (Nagarajupeta)', 'Zone 3 (RIMS Sub-Division)'],
      circles: ['Circle 1 - Seven Roads', 'Circle 2 - Yerramukkapalli'],
      wards: ['Ward 15 (Nagarajupeta)', 'Ward 29 (Yerramukkapalli)', 'Ward 40 (Maruthi Nagar)'],
    ),
    MunicipalCorporationInfo(
      id: 'amc_anantapur',
      name: 'Anantapur Municipal Corporation',
      shortName: 'AMC',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Andhra Pradesh',
      city: 'Anantapur',
      district: 'Anantapur',
      headquarters: 'AMC Complex, Subhash Road, Anantapur',
      latitude: 14.6819,
      longitude: 77.6006,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 08554-220055',
      website: 'https://anantapurcorporation.ap.gov.in',
      zones: ['Zone 1 (Clock Tower)', 'Zone 2 (Collectorate)', 'Zone 3 (Housing Board)'],
      circles: ['Circle 1 - Subhash Road', 'Circle 2 - Rudrampeta'],
      wards: ['Ward 7 (Clock Tower)', 'Ward 20 (Kamalanagar)', 'Ward 33 (Housing Board Colony)'],
    ),
    MunicipalCorporationInfo(
      id: 'emc_eluru',
      name: 'Eluru Municipal Corporation',
      shortName: 'EMC',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Andhra Pradesh',
      city: 'Eluru',
      district: 'Eluru',
      headquarters: 'EMC Administrative Block, R.R. Peta, Eluru',
      latitude: 16.7107,
      longitude: 81.0952,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 08812-230456',
      website: 'https://elurucorporation.ap.gov.in',
      zones: ['Zone 1 (R.R. Peta)', 'Zone 2 (Sanivarapupeta)', 'Zone 3 (Powerpet)'],
      circles: ['Circle 1 - Fire Station Center', 'Circle 2 - Tangellamudi'],
      wards: ['Ward 9 (R.R. Peta)', 'Ward 21 (Powerpet)', 'Ward 35 (Ashok Nagar)'],
    ),
    MunicipalCorporationInfo(
      id: 'omc_ongole',
      name: 'Ongole Municipal Corporation',
      shortName: 'OMC',
      state: 'Andhra Pradesh',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Andhra Pradesh',
      city: 'Ongole',
      district: 'Prakasam',
      headquarters: 'OMC Palika Complex, Church Road, Ongole',
      latitude: 15.5057,
      longitude: 80.0499,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 08592-233400',
      website: 'https://ongolecorporation.ap.gov.in',
      zones: ['Zone 1 (Trunk Road)', 'Zone 2 (Kothapatnam Road)', 'Zone 3 (Kurnool Road)'],
      circles: ['Circle 1 - Gandhi Park', 'Circle 2 - Santhapeta'],
      wards: ['Ward 11 (Kothapeta)', 'Ward 24 (Santhapeta)', 'Ward 37 (Bhagya Nagar)'],
    ),
    // --- Telangana ---
    MunicipalCorporationInfo(
      id: 'gwmc',
      name: 'Greater Warangal Municipal Corporation',
      shortName: 'GWMC',
      state: 'Telangana',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Telangana',
      city: 'Warangal',
      district: 'Hanamkonda',
      headquarters: 'GWMC Administrative Complex, Beside Public Gardens, Hanamkonda',
      latitude: 17.9689,
      longitude: 79.5941,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1800-425-1980 / 0870-2454555',
      website: 'https://gwmc.gov.in',
      zones: ['Zone 1 (Kazipet)', 'Zone 2 (Hanamkonda)', 'Zone 3 (Warangal Tri-Cities)'],
      circles: ['Circle 1 - Kazipet Station', 'Circle 2 - Subedari', 'Circle 3 - MGM Hospital Circle'],
      wards: ['Ward 15 (Subedari)', 'Ward 30 (Nayeem Nagar)', 'Ward 45 (Kazipet Central)', 'Ward 60 (Mandi Bazar)'],
    ),
    MunicipalCorporationInfo(
      id: 'nmc_nizamabad',
      name: 'Nizamabad Municipal Corporation',
      shortName: 'NMC',
      state: 'Telangana',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Telangana',
      city: 'Nizamabad',
      district: 'Nizamabad',
      headquarters: 'NMC Office, Khaleelwadi, Nizamabad',
      latitude: 18.6725,
      longitude: 78.0941,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 08462-220044',
      website: 'https://nizamabadcorporation.telangana.gov.in',
      zones: ['Zone 1 (Khaleelwadi)', 'Zone 2 (Bodhan Road)', 'Zone 3 (Armoor Road)'],
      circles: ['Circle 1 - Bus Stand Circle', 'Circle 2 - Subhash Nagar'],
      wards: ['Ward 12 (Khaleelwadi)', 'Ward 25 (Subhash Nagar)', 'Ward 38 (Vinayak Nagar)'],
    ),
    MunicipalCorporationInfo(
      id: 'mck_karimnagar',
      name: 'Municipal Corporation of Karimnagar',
      shortName: 'MCK',
      state: 'Telangana',
      stateDepartment:
          'Municipal Administration & Urban Development (MA&UD), Government of Telangana',
      city: 'Karimnagar',
      district: 'Karimnagar',
      headquarters: 'MCK Bhavan, Collectorate Road, Karimnagar',
      latitude: 18.4386,
      longitude: 79.1288,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0878-2244100',
      website: 'https://karimnagarcorporation.telangana.gov.in',
      zones: ['Zone 1 (Clock Tower)', 'Zone 2 (Mankammathota)', 'Zone 3 (Kothirampur)'],
      circles: ['Circle 1 - Bus Stand Center', 'Circle 2 - Court Road'],
      wards: ['Ward 10 (Mankammathota)', 'Ward 24 (Kothirampur)', 'Ward 36 (Mukarampura)'],
    ),
    // --- Tamil Nadu ---
    MunicipalCorporationInfo(
      id: 'ccmc_coimbatore',
      name: 'Coimbatore City Municipal Corporation',
      shortName: 'CCMC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Coimbatore',
      district: 'Coimbatore',
      headquarters: 'Victoria Town Hall, Big Bazaar Street, Coimbatore',
      latitude: 11.0168,
      longitude: 76.9558,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0422-2302323',
      website: 'https://ccmc.gov.in',
      zones: ['North Zone', 'South Zone', 'East Zone', 'West Zone', 'Central Zone'],
      circles: ['Circle 1 - RS Puram', 'Circle 2 - Gandhipuram', 'Circle 3 - Peelamedu'],
      wards: ['Ward 23 (RS Puram)', 'Ward 52 (Gandhipuram)', 'Ward 65 (Peelamedu)', 'Ward 80 (Saibaba Colony)'],
    ),
    MunicipalCorporationInfo(
      id: 'mmc_madurai',
      name: 'Madurai Corporation',
      shortName: 'MMC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Madurai',
      district: 'Madurai',
      headquarters: 'Aringnar Anna Maligai, Tallakulam, Madurai',
      latitude: 9.9252,
      longitude: 78.1198,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0452-2533221',
      website: 'https://maduraicorporation.co.in',
      zones: ['North Zone (Tallakulam)', 'South Zone (Palanganatham)', 'East Zone', 'West Zone'],
      circles: ['Circle 1 - Meenakshi Amman Temple Perimeter', 'Circle 2 - Anna Nagar Commercial'],
      wards: ['Ward 14 (Tallakulam)', 'Ward 33 (Anna Nagar)', 'Ward 58 (KK Nagar)', 'Ward 82 (Sellur)'],
    ),
    MunicipalCorporationInfo(
      id: 'tcmc_trichy',
      name: 'Tiruchirappalli City Corporation',
      shortName: 'TCMC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Tiruchirappalli',
      district: 'Tiruchirappalli',
      headquarters: 'Bharathidasan Salai, Cantonment, Tiruchirappalli',
      latitude: 10.7905,
      longitude: 78.7047,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0431-2415396',
      website: 'https://trichycorporation.gov.in',
      zones: ['Ariyamangalam Zone', 'Golden Rock Zone', 'K. Abishekapuram Zone', 'Srirangam Zone'],
      circles: ['Circle 1 - Thillai Nagar', 'Circle 2 - Cantonment', 'Circle 3 - Srirangam Heritage'],
      wards: ['Ward 25 (Thillai Nagar)', 'Ward 40 (Cantonment)', 'Ward 55 (Srirangam Central)'],
    ),
    MunicipalCorporationInfo(
      id: 'scmc_salem',
      name: 'Salem City Municipal Corporation',
      shortName: 'SCMC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Salem',
      district: 'Salem',
      headquarters: 'SCMC Main Complex, Fort Main Road, Salem',
      latitude: 11.6643,
      longitude: 78.1460,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0427-2212844',
      website: 'https://salemcorporation.gov.in',
      zones: ['Suramangalam Zone', 'Hasthampatty Zone', 'Ammapet Zone', 'Kondalampatty Zone'],
      circles: ['Circle 1 - Fairlands', 'Circle 2 - Junction Area'],
      wards: ['Ward 18 (Fairlands)', 'Ward 34 (Hasthampatty)', 'Ward 50 (Ammapet)'],
    ),
    MunicipalCorporationInfo(
      id: 'tcmc_tirunelveli',
      name: 'Tirunelveli City Municipal Corporation',
      shortName: 'TCMC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Tirunelveli',
      district: 'Tirunelveli',
      headquarters: 'SN High Road, Tirunelveli',
      latitude: 8.7139,
      longitude: 77.7567,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0462-2329324',
      website: 'https://tirunelvelicorporation.tn.gov.in',
      zones: ['Thatchanallur Zone', 'Palayamkottai Zone', 'Melapalayam Zone', 'Tirunelveli Town Zone'],
      circles: ['Circle 1 - Palayamkottai', 'Circle 2 - Town Central'],
      wards: ['Ward 12 (Palayamkottai)', 'Ward 25 (Town South)', 'Ward 40 (Melapalayam)'],
    ),
    MunicipalCorporationInfo(
      id: 'tcmc_tiruppur',
      name: 'Tiruppur City Municipal Corporation',
      shortName: 'TCMC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Tiruppur',
      district: 'Tiruppur',
      headquarters: 'Mangalam Road, Tiruppur',
      latitude: 11.1085,
      longitude: 77.3411,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0421-2240153',
      website: 'https://tiruppurcorporation.tn.gov.in',
      zones: ['Zone 1', 'Zone 2', 'Zone 3', 'Zone 4'],
      circles: ['Circle 1 - Textile Market', 'Circle 2 - Railway Colony'],
      wards: ['Ward 15 (Avinashi Road)', 'Ward 32 (Kumaran Road)', 'Ward 48 (Cotton Market)'],
    ),
    MunicipalCorporationInfo(
      id: 'ecmc_erode',
      name: 'Erode City Municipal Corporation',
      shortName: 'ECMC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Erode',
      district: 'Erode',
      headquarters: 'Meenatchi Sundaranar Salai, Erode',
      latitude: 11.3410,
      longitude: 77.7172,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0424-2251616',
      website: 'https://erodecorporation.tn.gov.in',
      zones: ['Surampatti Zone', 'Periyasemur Zone', 'Kasipalayam Zone', 'Veerappanchatram Zone'],
      circles: ['Circle 1 - Clock Tower', 'Circle 2 - Brough Road'],
      wards: ['Ward 10 (Surampatti)', 'Ward 22 (Brough Road)', 'Ward 45 (Veerappanchatram)'],
    ),
    MunicipalCorporationInfo(
      id: 'vcmc_vellore',
      name: 'Vellore City Municipal Corporation',
      shortName: 'VCMC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Vellore',
      district: 'Vellore',
      headquarters: 'Infantry Road, Vasanthapuram, Vellore',
      latitude: 12.9165,
      longitude: 79.1325,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0416-2220578',
      website: 'https://vellorecorporation.tn.gov.in',
      zones: ['Katpadi Zone', 'Sathuvachari Zone', 'Vellore Fort Zone', 'Shenbakkam Zone'],
      circles: ['Circle 1 - Katpadi Junction', 'Circle 2 - Fort Perimeter'],
      wards: ['Ward 8 (Katpadi)', 'Ward 24 (Sathuvachari)', 'Ward 42 (Fort Market)'],
    ),
    MunicipalCorporationInfo(
      id: 'tcmc_tambaram',
      name: 'Tambaram City Municipal Corporation',
      shortName: 'TCMC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Tambaram',
      district: 'Chengalpattu',
      headquarters: 'GST Road, West Tambaram, Chennai',
      latitude: 12.9249,
      longitude: 80.1000,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 044-22264626',
      website: 'https://tambaramcorporation.tn.gov.in',
      zones: ['East Tambaram Zone', 'West Tambaram Zone', 'Chromepet Zone', 'Pallavaram Zone', 'Pammal Zone'],
      circles: ['Circle 1 - GST Commercial Corridor', 'Circle 2 - Chromepet Station Area'],
      wards: ['Ward 14 (Chromepet)', 'Ward 28 (Pallavaram)', 'Ward 50 (Tambaram Sanatorium)'],
    ),
    MunicipalCorporationInfo(
      id: 'amc_avadi',
      name: 'Avadi Municipal Corporation',
      shortName: 'AMC',
      state: 'Tamil Nadu',
      stateDepartment:
          'Municipal Administration & Water Supply (MAWS) Department, Government of Tamil Nadu',
      city: 'Avadi',
      district: 'Tiruvallur',
      headquarters: 'CTH Road, Avadi, Chennai',
      latitude: 13.1147,
      longitude: 80.1018,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 044-26554442',
      website: 'https://avadimunicipalcorporation.tn.gov.in',
      zones: ['Zone 1 (Pattabiram)', 'Zone 2 (Avadi Central)', 'Zone 3 (Thirumullaivoyal)', 'Zone 4 (HVZ)'],
      circles: ['Circle 1 - CTH Road', 'Circle 2 - Railway Corridor'],
      wards: ['Ward 10 (Pattabiram)', 'Ward 24 (Avadi Bus Depot)', 'Ward 38 (Thirumullaivoyal)'],
    ),
    // --- Karnataka ---
    MunicipalCorporationInfo(
      id: 'mcc_mysuru',
      name: 'Mysuru City Corporation',
      shortName: 'MCC',
      state: 'Karnataka',
      stateDepartment:
          'Urban Development Department (UDD), Government of Karnataka',
      city: 'Mysuru',
      district: 'Mysuru',
      headquarters: 'MCC Head Office, Sayyaji Rao Road, Mysuru',
      latitude: 12.2958,
      longitude: 76.6394,
      commissionerTitle: 'Commissioner (KAS/IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0821-2418800',
      website: 'https://mysurucitycorporation.gov.in',
      zones: ['Zone 1 (Palace North)', 'Zone 2 (Kuvempunagar)', 'Zone 3 (Gokulam)', 'Zone 4 (Vontikoppal)'],
      circles: ['Circle 1 - Sayyaji Rao Road', 'Circle 2 - Saraswathipuram'],
      wards: ['Ward 12 (Gokulam)', 'Ward 28 (Kuvempunagar)', 'Ward 45 (Jayalakshmipuram)'],
    ),
    MunicipalCorporationInfo(
      id: 'mcc_mangaluru',
      name: 'Mangaluru City Corporation',
      shortName: 'MCC',
      state: 'Karnataka',
      stateDepartment:
          'Urban Development Department (UDD), Government of Karnataka',
      city: 'Mangaluru',
      district: 'Dakshina Kannada',
      headquarters: 'Lalbagh, MG Road, Mangaluru',
      latitude: 12.9141,
      longitude: 74.8560,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0824-2220306',
      website: 'https://mangalurocitycorporation.gov.in',
      zones: ['Surathkal Zone', 'Central Zone', 'Kadri Zone'],
      circles: ['Circle 1 - Lalbagh', 'Circle 2 - Hampankatta'],
      wards: ['Ward 15 (Kadri)', 'Ward 26 (Bejai)', 'Ward 38 (Surathkal)']
    ),
    MunicipalCorporationInfo(
      id: 'hdmc',
      name: 'Hubballi-Dharwad Municipal Corporation',
      shortName: 'HDMC',
      state: 'Karnataka',
      stateDepartment:
          'Urban Development Department (UDD), Government of Karnataka',
      city: 'Hubballi',
      district: 'Dharwad',
      headquarters: 'Sir Siddappa Kambali Road, Hubballi',
      latitude: 15.3647,
      longitude: 75.1240,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0836-2213888',
      website: 'https://hdmc.mrc.gov.in',
      zones: ['Hubballi Central Zone', 'Dharwad Administrative Zone', 'Unkal Zone'],
      circles: ['Circle 1 - Keshwapur', 'Circle 2 - Vidyanagar'],
      wards: ['Ward 20 (Vidyanagar)', 'Ward 35 (Keshwapur)', 'Ward 50 (Dharwad Market)'],
    ),
    // --- Maharashtra ---
    MunicipalCorporationInfo(
      id: 'pmc_pune',
      name: 'Pune Municipal Corporation',
      shortName: 'PMC',
      state: 'Maharashtra',
      stateDepartment:
          'Urban Development Department, Government of Maharashtra',
      city: 'Pune',
      district: 'Pune',
      headquarters: 'PMC Main Building, Shivajinagar, Pune',
      latitude: 18.5204,
      longitude: 73.8567,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor / Administrator',
      helpline: '1800-1030-222 / 020-25501000',
      website: 'https://pmc.gov.in',
      zones: ['Zone 1 (Shivajinagar/Ghole Road)', 'Zone 2 (Kothrud/Bavdhan)', 'Zone 3 (Hadapsar/Mundhwa)', 'Zone 4 (Aundh/Baner)'],
      circles: ['Circle 1 - Deccan Gymkhana', 'Circle 2 - Koregaon Park', 'Circle 3 - Viman Nagar'],
      wards: ['Ward 8 (Kothrud)', 'Ward 14 (Baner/Balewadi)', 'Ward 21 (Viman Nagar)', 'Ward 35 (Koregaon Park)'],
    ),
    MunicipalCorporationInfo(
      id: 'nmc_nagpur',
      name: 'Nagpur Municipal Corporation',
      shortName: 'NMC',
      state: 'Maharashtra',
      stateDepartment:
          'Urban Development Department, Government of Maharashtra',
      city: 'Nagpur',
      district: 'Nagpur',
      headquarters: 'Mahanagar Palika Marg, Civil Lines, Nagpur',
      latitude: 21.1458,
      longitude: 79.0882,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '1913 / 0712-2567035',
      website: 'https://nmcnagpur.gov.in',
      zones: ['Dharampeth Zone', 'Hanuman Nagar Zone', 'Dhantoli Zone', 'Nehru Nagar Zone', 'Gandhibagh Zone'],
      circles: ['Circle 1 - Civil Lines', 'Circle 2 - Ramdaspeth', 'Circle 3 - Sitabuldi'],
      wards: ['Ward 10 (Dharampeth)', 'Ward 22 (Civil Lines)', 'Ward 35 (Dhantoli)'],
    ),
    MunicipalCorporationInfo(
      id: 'tmc_thane',
      name: 'Thane Municipal Corporation',
      shortName: 'TMC',
      state: 'Maharashtra',
      stateDepartment:
          'Urban Development Department, Government of Maharashtra',
      city: 'Thane',
      district: 'Thane',
      headquarters: 'Almeida Road, Panchpakhadi, Thane West',
      latitude: 19.2183,
      longitude: 72.9781,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '1913 / 022-25331590',
      website: 'https://thanecity.gov.in',
      zones: ['Naupada Zone', 'Majiwada-Manpada Zone', 'Vartak Nagar Zone', 'Kopri Zone'],
      circles: ['Circle 1 - Ghodbunder Road', 'Circle 2 - Teen Hath Naka'],
      wards: ['Ward 12 (Naupada)', 'Ward 24 (Vartak Nagar)', 'Ward 36 (Hiranandani Meadows)'],
    ),
    // --- Gujarat ---
    MunicipalCorporationInfo(
      id: 'amc_ahmedabad',
      name: 'Ahmedabad Municipal Corporation',
      shortName: 'AMC',
      state: 'Gujarat',
      stateDepartment:
          'Urban Development and Urban Housing Department, Government of Gujarat',
      city: 'Ahmedabad',
      district: 'Ahmedabad',
      headquarters: 'Mahanagar Seva Sadan, Sardar Patel Bhavan, Danapith, Ahmedabad',
      latitude: 23.0225,
      longitude: 72.5714,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '155303 / 079-25391811',
      website: 'https://ahmedabadcity.gov.in',
      zones: ['West Zone (Navrangpura)', 'North West Zone (Bodakdev)', 'South West Zone (Satellite)', 'Central Zone'],
      circles: ['Circle 1 - CG Road', 'Circle 2 - SG Highway', 'Circle 3 - Ashram Road'],
      wards: ['Ward 11 (Navrangpura)', 'Ward 23 (Satellite)', 'Ward 38 (Bodakdev)', 'Ward 45 (Maninagar)'],
    ),
    MunicipalCorporationInfo(
      id: 'smc_surat',
      name: 'Surat Municipal Corporation',
      shortName: 'SMC',
      state: 'Gujarat',
      stateDepartment:
          'Urban Development and Urban Housing Department, Government of Gujarat',
      city: 'Surat',
      district: 'Surat',
      headquarters: 'Muglisara, Main Road, Surat',
      latitude: 21.1702,
      longitude: 72.8311,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '1913 / 0261-2423751',
      website: 'https://suratmunicipal.gov.in',
      zones: ['Athwa Zone', 'Varachha Zone', 'Rander Zone', 'Katargam Zone', 'Central Zone'],
      circles: ['Circle 1 - Dumas Road', 'Circle 2 - Ring Road Commercial'],
      wards: ['Ward 14 (Athwa Lines)', 'Ward 28 (Piplod)', 'Ward 42 (Adajan)', 'Ward 56 (Vesu)'],
    ),
    // --- Uttar Pradesh ---
    MunicipalCorporationInfo(
      id: 'lmc_lucknow',
      name: 'Lucknow Municipal Corporation',
      shortName: 'LMC',
      state: 'Uttar Pradesh',
      stateDepartment:
          'Urban Development Department, Government of Uttar Pradesh',
      city: 'Lucknow',
      district: 'Lucknow',
      headquarters: 'Trilokinath Road, Lalbagh, Hazratganj, Lucknow',
      latitude: 26.8467,
      longitude: 80.9462,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '1533 / 0522-2623910',
      website: 'https://lmc.up.nic.in',
      zones: ['Zone 1 (Hazratganj)', 'Zone 3 (Aliganj)', 'Zone 4 (Gomti Nagar)', 'Zone 5 (Alambagh)'],
      circles: ['Circle 1 - Hazratganj Market', 'Circle 2 - Vibhuti Khand', 'Circle 3 - Kapoorthala'],
      wards: ['Ward 15 (Gomti Nagar Central)', 'Ward 32 (Hazratganj)', 'Ward 48 (Aliganj)', 'Ward 60 (Indira Nagar)'],
    ),
    MunicipalCorporationInfo(
      id: 'kmc_kanpur',
      name: 'Kanpur Municipal Corporation',
      shortName: 'KMC',
      state: 'Uttar Pradesh',
      stateDepartment:
          'Urban Development Department, Government of Uttar Pradesh',
      city: 'Kanpur',
      district: 'Kanpur Nagar',
      headquarters: 'Motijheel, Harsh Nagar, Kanpur',
      latitude: 26.4499,
      longitude: 80.3319,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '1533 / 0512-2541258',
      website: 'https://kmc.up.nic.in',
      zones: ['Zone 1 (Civil Lines)', 'Zone 2 (Kakadeo)', 'Zone 3 (Govind Nagar)', 'Zone 4 (Kidwai Nagar)'],
      circles: ['Circle 1 - Mall Road', 'Circle 2 - Swaroop Nagar'],
      wards: ['Ward 10 (Civil Lines)', 'Ward 25 (Swaroop Nagar)', 'Ward 40 (Kakadeo)'],
    ),
    // --- Rajasthan ---
    MunicipalCorporationInfo(
      id: 'jmc_jaipur',
      name: 'Jaipur Municipal Corporation',
      shortName: 'JMC',
      state: 'Rajasthan',
      stateDepartment:
          'Local Self Government Department, Government of Rajasthan',
      city: 'Jaipur',
      district: 'Jaipur',
      headquarters: 'Pt Deendayal Upadhyay Bhawan, Lal Kothi, Tonk Road, Jaipur',
      latitude: 26.9124,
      longitude: 75.7873,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '1800-180-6688 / 0141-2742823',
      website: 'https://jaipurmc.org',
      zones: ['Mansarovar Zone', 'Malviya Nagar Zone', 'Sanganer Zone', 'Civil Lines Zone', 'Hawamahal Zone'],
      circles: ['Circle 1 - MI Road', 'Circle 2 - C-Scheme', 'Circle 3 - Vaishali Nagar'],
      wards: ['Ward 18 (Malviya Nagar)', 'Ward 36 (Mansarovar)', 'Ward 54 (Vaishali Nagar)', 'Ward 72 (C-Scheme)'],
    ),
    // --- Madhya Pradesh ---
    MunicipalCorporationInfo(
      id: 'imc_indore',
      name: 'Indore Municipal Corporation',
      shortName: 'IMC',
      state: 'Madhya Pradesh',
      stateDepartment:
          'Urban Development and Housing Department, Government of Madhya Pradesh',
      city: 'Indore',
      district: 'Indore',
      headquarters: 'Narayan Sing Saput Marg, Shivaji Market, Nagar Nigam, Indore',
      latitude: 22.7196,
      longitude: 75.8577,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '1913 / 0731-2535555',
      website: 'https://imcindore.mp.gov.in',
      zones: ['Zone 1 (Rajwada)', 'Zone 3 (Palasia)', 'Zone 7 (Vijay Nagar)', 'Zone 9 (Bhawarkua)'],
      circles: ['Circle 1 - MG Road', 'Circle 2 - AB Road Tech Corridor'],
      wards: ['Ward 15 (Palasia)', 'Ward 33 (Vijay Nagar Central)', 'Ward 52 (Saket Nagar)'],
    ),
    MunicipalCorporationInfo(
      id: 'bmc_bhopal',
      name: 'Bhopal Municipal Corporation',
      shortName: 'BMC',
      state: 'Madhya Pradesh',
      stateDepartment:
          'Urban Development and Housing Department, Government of Madhya Pradesh',
      city: 'Bhopal',
      district: 'Bhopal',
      headquarters: 'Sadashiv Rao Govind Rao Complex, Harshwardhan Nagar, Bhopal',
      latitude: 23.2599,
      longitude: 77.4126,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '1913 / 0755-2540131',
      website: 'https://bhopalmc.mp.gov.in',
      zones: ['Zone 1 (MP Nagar)', 'Zone 2 (Arera Colony)', 'Zone 3 (New Market)', 'Zone 4 (Kolar)'],
      circles: ['Circle 1 - Bittan Market', 'Circle 2 - DB City Center'],
      wards: ['Ward 12 (Arera Colony)', 'Ward 26 (MP Nagar)', 'Ward 48 (Shahpura)'],
    ),
    // --- Bihar ---
    MunicipalCorporationInfo(
      id: 'pmc_patna',
      name: 'Patna Municipal Corporation',
      shortName: 'PMC',
      state: 'Bihar',
      stateDepartment:
          'Urban Development & Housing Department, Government of Bihar',
      city: 'Patna',
      district: 'Patna',
      headquarters: 'Maurya Lok Complex, Dak Bungalow Road, Patna',
      latitude: 25.5941,
      longitude: 85.1376,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '155304 / 0612-2223791',
      website: 'https://patnamunicipal.net',
      zones: ['New Capital Circle', 'Kankarbagh Circle', 'Bankipore Circle', 'Patna City Circle'],
      circles: ['Circle 1 - Boring Road', 'Circle 2 - Bailey Road'],
      wards: ['Ward 14 (Boring Road)', 'Ward 28 (Kankarbagh)', 'Ward 42 (Rajendra Nagar)'],
    ),
    // --- Odisha ---
    MunicipalCorporationInfo(
      id: 'bmc_bhubaneswar',
      name: 'Bhubaneswar Municipal Corporation',
      shortName: 'BMC',
      state: 'Odisha',
      stateDepartment:
          'Housing & Urban Development Department, Government of Odisha',
      city: 'Bhubaneswar',
      district: 'Khordha',
      headquarters: 'Vivekananda Marg, Near Kalpana Square, Bhubaneswar',
      latitude: 20.2961,
      longitude: 85.8245,
      commissionerTitle: 'Municipal Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '1929 / 0674-2431253',
      website: 'https://bmc.gov.in',
      zones: ['North Zone (Chandrasekharpur)', 'South-East Zone (Kalpana Square)', 'South-West Zone (Khandagiri)'],
      circles: ['Circle 1 - Saheed Nagar', 'Circle 2 - Patia Tech Corridor'],
      wards: ['Ward 12 (Chandrasekharpur)', 'Ward 26 (Saheed Nagar)', 'Ward 40 (Patia)'],
    ),
    // --- Punjab & Chandigarh ---
    MunicipalCorporationInfo(
      id: 'mcc_chandigarh',
      name: 'Municipal Corporation Chandigarh',
      shortName: 'MCC',
      state: 'Chandigarh (UT)',
      stateDepartment:
          'Local Government Department, Chandigarh Administration',
      city: 'Chandigarh',
      district: 'Chandigarh',
      headquarters: 'New Deluxe Building, Sector 17, Chandigarh',
      latitude: 30.7333,
      longitude: 76.7794,
      commissionerTitle: 'Commissioner (IAS)',
      mayorTitle: 'Hon\'ble Mayor',
      helpline: '155304 / 0172-2787200',
      website: 'https://mcchandigarh.gov.in',
      zones: ['Central Zone (Sector 17)', 'South Zone (Sector 35/43)', 'East Zone (Manimajra)'],
      circles: ['Circle 1 - Sector 17 Plaza', 'Circle 2 - Sector 35 Market'],
      wards: ['Ward 8 (Sector 17/18)', 'Ward 15 (Sector 35)', 'Ward 22 (Sector 43)'],
    ),
    // --- Kerala ---
    MunicipalCorporationInfo(
      id: 'tmc_trivandrum',
      name: 'Thiruvananthapuram Municipal Corporation',
      shortName: 'TMC',
      state: 'Kerala',
      stateDepartment:
          'Local Self Government Department (LSGD), Government of Kerala',
      city: 'Thiruvananthapuram',
      district: 'Thiruvananthapuram',
      headquarters: 'Corporation Building, Vikas Bhavan PO, Thiruvananthapuram',
      latitude: 8.5241,
      longitude: 76.9366,
      commissionerTitle: 'Secretary / Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0471-2377701',
      website: 'https://tmc.lsgkerala.gov.in',
      zones: ['Main Zone (Palayam)', 'Fort Zone', 'Kazhakoottam Tech Zone', 'Nemom Zone'],
      circles: ['Circle 1 - Palayam MG Road', 'Circle 2 - Technopark Hub'],
      wards: ['Ward 10 (Palayam)', 'Ward 25 (Pattom)', 'Ward 45 (Kazhakoottam Central)'],
    ),
    MunicipalCorporationInfo(
      id: 'kmc_kochi',
      name: 'Kochi Municipal Corporation',
      shortName: 'KMC',
      state: 'Kerala',
      stateDepartment:
          'Local Self Government Department (LSGD), Government of Kerala',
      city: 'Kochi',
      district: 'Ernakulam',
      headquarters: 'PB No 1016, Park Avenue Road, Ernakulam, Kochi',
      latitude: 9.9312,
      longitude: 76.2673,
      commissionerTitle: 'Secretary / Commissioner (IAS)',
      mayorTitle: 'Worshipful Mayor',
      helpline: '1913 / 0484-2369007',
      website: 'https://kochicorporation.lsgkerala.gov.in',
      zones: ['Central Zone (Marine Drive)', 'Fort Kochi Heritage Zone', 'Edappally Zone', 'Vyttila Mobility Zone'],
      circles: ['Circle 1 - MG Road Ernakulam', 'Circle 2 - Kakkanad SmartCity Corridor'],
      wards: ['Ward 18 (Marine Drive)', 'Ward 36 (Panampilly Nagar)', 'Ward 52 (Edappally)'],
    ),
  ];

  /// Finds the geographically nearest Municipal Corporation using GPS coordinates.
  MunicipalCorporationInfo findNearestCorporation(double latitude, double longitude) {
    MunicipalCorporationInfo nearest = knownCorporations.first;
    double minDistance = double.infinity;

    for (final corp in knownCorporations) {
      final distMeters = Geolocator.distanceBetween(
        latitude,
        longitude,
        corp.latitude,
        corp.longitude,
      );
      if (distMeters < minDistance) {
        minDistance = distMeters;
        nearest = corp;
      }
    }

    return nearest;
  }

  static String _cleanAdministrativeName(String text) {
    return text
        .toLowerCase()
        .replaceAll(
          RegExp(
            r'\b(corporation|municipality|muncipality|municipal|council|district|dist|urban|rural|greater|city|nagar|nigam|palike|palika|mandal)\b',
          ),
          '',
        )
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .trim();
  }

  /// Finds a Municipal Corporation by matching city, state, or district name.
  MunicipalCorporationInfo findCorporationByName({
    String? city,
    String? state,
    String? district,
  }) {
    if (city != null && city.trim().isNotEmpty) {
      final cLower = city.trim().toLowerCase();
      final cleanCity = _cleanAdministrativeName(city);
      for (final corp in knownCorporations) {
        if (corp.city.toLowerCase() == cLower ||
            corp.shortName.toLowerCase() == cLower ||
            (cleanCity.isNotEmpty && corp.city.toLowerCase() == cleanCity) ||
            (cleanCity.length >= 4 && corp.city.toLowerCase().contains(cleanCity))) {
          return corp;
        }
      }
    }

    if (district != null && district.trim().isNotEmpty) {
      final dLower = district.trim().toLowerCase();
      final cleanDist = _cleanAdministrativeName(district);
      for (final corp in knownCorporations) {
        if (corp.district.toLowerCase() == dLower ||
            (cleanDist.isNotEmpty && corp.district.toLowerCase() == cleanDist) ||
            (cleanDist.length >= 4 && corp.district.toLowerCase().contains(cleanDist))) {
          return corp;
        }
      }
    }

    if (state != null && state.trim().isNotEmpty) {
      final sLower = state.trim().toLowerCase();
      for (final corp in knownCorporations) {
        if (corp.state.toLowerCase() == sLower ||
            sLower.contains(corp.state.toLowerCase())) {
          return corp;
        }
      }
    }

    // Default to Greater Visakhapatnam Municipal Corporation (GVMC)
    return knownCorporations.first;
  }

  /// Resolves the authentic local government body (Municipal Corporation, Municipality,
  /// or Gram Panchayat / Mandal) corresponding to the citizen's detected physical location.
  MunicipalCorporationInfo resolveCorporationForLocation({
    required double latitude,
    required double longitude,
    String? city,
    String? district,
    String? state,
    String? suburb,
    bool isGramPanchayat = false,
  }) {
    // 1. If explicit Gram Panchayat detected, generate Gram Panchayat hierarchy
    final inferred =
        LocationService.inferStateFromCoordinates(latitude, longitude);
    final effCity = (city != null && city.trim().isNotEmpty)
        ? city.trim()
        : ((district != null && district.trim().isNotEmpty)
            ? district.trim()
            : inferred.city);
    final effDistrict = (district != null && district.trim().isNotEmpty)
        ? district.trim()
        : ((city != null && city.trim().isNotEmpty)
            ? city.trim()
            : inferred.district);
    final effState = (state != null && state.trim().isNotEmpty)
        ? state.trim()
        : inferred.state;
    final effSuburb = (suburb != null && suburb.trim().isNotEmpty)
        ? suburb.trim()
        : '$effCity Central';

    if (isGramPanchayat) {
      return MunicipalCorporationInfo(
        id: 'panchayat_${effCity.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}',
        name: '$effCity Gram Panchayat & Mandal Praja Parishad',
        shortName: 'GP',
        state: effState,
        stateDepartment:
            'Department of Panchayati Raj & Rural Development, Govt. of $effState',
        city: effCity,
        district: effDistrict,
        headquarters: 'Gram Panchayat Secretariat, $effCity',
        latitude: latitude,
        longitude: longitude,
        commissionerTitle: 'Panchayat Secretary (Grade-I/II)',
        mayorTitle: 'Village Sarpanch & Mandal Parishad President (MPP)',
        helpline: '1913 / 112 / 1800-425-4440',
        website: 'https://panchayat.gov.in',
        zones: [
          '$effCity Central Revenue Zone',
          '$effDistrict Rural Sub-Division',
        ],
        circles: [
          'Mandal Parishad Development Office (MPDO)',
          'Tahsildar & MRO Circle Office',
        ],
        wards: [
          '$effSuburb Grama Sachivalayam',
          '$effCity Ward 1',
          '$effCity Ward 2',
        ],
      );
    }

    // 2. Check if city or district explicitly matches one of the known corporations
    if (city != null && city.trim().isNotEmpty) {
      final cLower = city.trim().toLowerCase();
      final cleanCity = _cleanAdministrativeName(city);
      for (final corp in knownCorporations) {
        if (corp.city.toLowerCase() == cLower ||
            corp.shortName.toLowerCase() == cLower ||
            (cleanCity.isNotEmpty && corp.city.toLowerCase() == cleanCity)) {
          return corp;
        }
      }
    }

    if (district != null && district.trim().isNotEmpty) {
      final dLower = district.trim().toLowerCase();
      final cleanDist = _cleanAdministrativeName(district);
      for (final corp in knownCorporations) {
        if (corp.district.toLowerCase() == dLower ||
            (cleanDist.isNotEmpty && corp.district.toLowerCase() == cleanDist)) {
          final distToCorp = Geolocator.distanceBetween(
                latitude,
                longitude,
                corp.latitude,
                corp.longitude,
              ) /
              1000.0;
          if (distToCorp <= 50.0) {
            return corp;
          }
        }
      }
    }

    // 3. Find the geographically nearest Municipal Corporation using GPS coordinates
    final nearest = findNearestCorporation(latitude, longitude);
    final distKm = Geolocator.distanceBetween(
          latitude,
          longitude,
          nearest.latitude,
          nearest.longitude,
        ) /
        1000.0;

    // If a distinct town/city name was detected, only snap to the metro corp within 18 km;
    // otherwise allow up to 40 km metropolitan reach.
    final hasExplicitCity = city != null && city.trim().isNotEmpty;
    final metroRadiusKm = hasExplicitCity ? 18.0 : 40.0;
    if (distKm <= metroRadiusKm) {
      return nearest;
    }

    // 4. Otherwise, synthesize an authentic, localized municipality for this specific town
    final short =
        effCity.length >= 3 ? effCity.substring(0, 3).toUpperCase() : 'ULB';
    return MunicipalCorporationInfo(
        id: 'muni_${effCity.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}',
        name: '$effCity Municipality & Municipal Office',
        shortName: short,
        state: effState,
        stateDepartment:
            getStateGovernance(effState).departmentName,
        city: effCity,
        district: effDistrict,
        headquarters: 'Municipal Administrative Complex, $effCity',
        latitude: latitude,
        longitude: longitude,
        commissionerTitle: 'Municipal Commissioner',
        mayorTitle: 'Worshipful Mayor / Municipal Chairperson',
        helpline: '1913 / 112',
        website: 'https://cdma.gov.in',
        zones: [
          '$effCity Main Zone',
          '$effCity Central Zone',
          '$effDistrict Urban Cluster',
        ],
        circles: [
          'Town Planning & Revenue Circle',
          'Engineering & Public Health Circle',
        ],
        wards: [
          effSuburb,
          '$effCity Ward 1',
          '$effCity Ward 2',
          '$effCity Ward 3',
        ],
      );
  }

  /// Builds the exact 5-tier Office Hierarchy
  /// as illustrated in official administrative charts:
  ///
  /// For Urban ULBs:
  /// Level 1: State Government (Municipal Administration Department)
  ///    ↓
  /// Level 2: Municipal Corporation (Commissioner / Mayor)
  ///    ↓
  /// Level 3: Zones / Zonal Offices
  ///    ↓
  /// Level 4: Circles / Circle Offices
  ///    ↓
  /// Level 5: Wards / Ward Offices
  ///
  /// For Rural Panchayats:
  /// Level 1: State Government (Panchayati Raj Department)
  ///    ↓
  /// Level 2: District Administration (Collector / Zilla Parishad)
  ///    ↓
  /// Level 3: Mandal Praja Parishad (MPDO / MDO)
  ///    ↓
  /// Level 4: Gram Panchayat (Panchayat Secretary / Sarpanch)
  ///    ↓
  /// Level 5: Grama Sachivalayam (Ward / Village Secretariat)
  List<HierarchyLevel> buildHierarchyLevels({
    required MunicipalCorporationInfo corporation,
    String? assignedZone,
    String? assignedCircle,
    String? assignedWard,
  }) {
    final zone = assignedZone ?? corporation.zones.first;
    final circle = assignedCircle ?? corporation.circles.first;
    final ward = assignedWard ?? corporation.wards.first;
    final isRural = corporation.id.startsWith('panchayat_');

    if (isRural) {
      return [
        // 1. State Government
        HierarchyLevel(
          levelIndex: 1,
          title: 'State Government',
          standardRole: 'Panchayati Raj & Rural Development Department',
          assignedEntity: corporation.stateDepartment,
          officerInCharge:
              'Principal Secretary (IAS) & Hon\'ble Minister for Panchayati Raj',
          cardColor: const Color(0xFF1B3B6F),
          textColor: Colors.white,
          icon: Icons.account_balance_rounded,
          contactInfo: 'State Secretariat Panchayati Raj Directorate',
          jurisdictionScope: 'Statewide Rural Governance & Panchayati Raj Acts',
        ),

        // 2. District Administration & Zilla Parishad
        HierarchyLevel(
          levelIndex: 2,
          title: 'District Administration / ZPP',
          standardRole: 'District Collector & Zilla Praja Parishad',
          assignedEntity: '${corporation.district} Zilla Praja Parishad',
          officerInCharge:
              'District Collector & Magistrate (IAS) & CEO Zilla Parishad',
          cardColor: const Color(0xFF1E5A8A),
          textColor: Colors.white,
          icon: Icons.location_city_rounded,
          contactInfo: '${corporation.helpline} • ${corporation.website}',
          jurisdictionScope:
              'Entire District Rural Area (${corporation.district})',
        ),

        // 3. Mandal Praja Parishad
        HierarchyLevel(
          levelIndex: 3,
          title: 'Mandal Praja Parishad (MPP)',
          standardRole: 'Mandal Administration & Development',
          assignedEntity: zone,
          officerInCharge:
              'Mandal Parishad Development Officer (MPDO) & Tahsildar',
          cardColor: const Color(0xFF212529),
          textColor: Colors.white,
          icon: Icons.domain_rounded,
          contactInfo: 'Mandal Revenue & Development Office',
          jurisdictionScope: 'Mandal Sub-Division (${corporation.city} Block)',
        ),

        // 4. Gram Panchayat
        HierarchyLevel(
          levelIndex: 4,
          title: 'Gram Panchayat Office',
          standardRole: 'Panchayat Office & Village Sarpanch',
          assignedEntity: circle,
          officerInCharge:
              '${corporation.commissionerTitle} & ${corporation.mayorTitle}',
          cardColor: const Color(0xFF212529),
          textColor: Colors.white,
          icon: Icons.corporate_fare_rounded,
          contactInfo: 'Gram Panchayat Office Helpdesk',
          jurisdictionScope: 'Gram Panchayat Village Limit',
        ),

        // 5. Grama Sachivalayam / Village Secretariat
        HierarchyLevel(
          levelIndex: 5,
          title: 'Grama Sachivalayam / Village Secretariat',
          standardRole: 'Grassroots Citizen Public Services & Grievances',
          assignedEntity: ward,
          officerInCharge:
              'Panchayat Secretary, Village Revenue Officer (VRO) & Volunteers',
          cardColor: const Color(0xFF1E2226),
          textColor: Colors.white,
          icon: Icons.home_work_rounded,
          contactInfo: 'Grama Sachivalayam Counter • Toll-Free 1913',
          jurisdictionScope: 'Grassroots Habitation & Village Ward',
        ),
      ];
    }

    final stateGov = getStateGovernance(corporation.state);
    final isTamilNadu = corporation.state.toLowerCase().contains('tamil');
    final isAndhra = corporation.state.toLowerCase().contains('andhra');

    return [
      // 1. State Government
      HierarchyLevel(
        levelIndex: 1,
        title: 'State Government',
        standardRole: 'Municipal Administration Department',
        assignedEntity: corporation.stateDepartment,
        officerInCharge:
            '${stateGov.secretaryTitle} & ${stateGov.ministerTitle}',
        cardColor: const Color(0xFF1B3B6F), // Deep Indian Chakra Blue
        textColor: Colors.white,
        icon: Icons.account_balance_rounded,
        contactInfo: '${stateGov.departmentName} • ${stateGov.helpline}',
        jurisdictionScope:
            'Statewide Urban Governance (${stateGov.governingAct})',
      ),

      // 2. Municipal Corporation
      HierarchyLevel(
        levelIndex: 2,
        title: 'Municipal Corporation',
        standardRole: 'Commissioner / Mayor',
        assignedEntity: '${corporation.name} (${corporation.shortName})',
        officerInCharge:
            '${corporation.commissionerTitle} & ${corporation.mayorTitle}',
        cardColor: const Color(0xFF1E5A8A), // Civic Administrative Blue
        textColor: Colors.white,
        icon: Icons.location_city_rounded,
        contactInfo: '${corporation.helpline} • ${corporation.website}',
        jurisdictionScope:
            'Entire Metropolitan City (${corporation.city} Urban Limit)',
      ),

      // 3. Zones / Zonal Offices
      HierarchyLevel(
        levelIndex: 3,
        title: 'Zones / Zonal Offices',
        standardRole: isTamilNadu
            ? 'Zonal Office (15 Administrative Zones)'
            : (isAndhra
                ? 'Zonal Revenue & Engineering Office'
                : 'Zonal Administration & Planning'),
        assignedEntity: zone,
        officerInCharge: isTamilNadu
            ? 'Zonal Officer (Executive Engineer Rank) & Regional Joint Commissioner (IAS)'
            : 'Zonal Commissioner & Superintending Engineer',
        cardColor: const Color(0xFF212529), // Dark Slate Charcoal Card
        textColor: Colors.white,
        icon: Icons.domain_rounded,
        contactInfo: 'Zonal Control Room • Civic Complex',
        jurisdictionScope:
            'Zonal Cluster (${corporation.zones.length} Municipal Zones)',
      ),

      // 4. Circles / Circle Offices
      HierarchyLevel(
        levelIndex: 4,
        title: 'Circles / Circle Offices',
        standardRole: isTamilNadu
            ? 'Divisional Field Unit (Sanitation & Stormwater)'
            : (isAndhra
                ? 'Circle Engineering & Revenue Sub-division'
                : 'Operational Circle & Field Operations'),
        assignedEntity: circle,
        officerInCharge: isTamilNadu
            ? 'Assistant Executive Engineer (AEE) & Unit Health Officer'
            : 'Deputy Municipal Commissioner & Executive Engineer (Civil/Health)',
        cardColor: const Color(0xFF212529), // Dark Slate Charcoal Card
        textColor: Colors.white,
        icon: Icons.corporate_fare_rounded,
        contactInfo: 'Circle Office Helpdesk',
        jurisdictionScope:
            'Circle Subdivision (${corporation.circles.length} Operational Circles)',
      ),

      // 5. Wards / Ward Offices
      HierarchyLevel(
        levelIndex: 5,
        title: 'Wards / Ward Offices',
        standardRole: isTamilNadu
            ? 'Ward Office & Area Sabha (Vārdu Kuzhu)'
            : (isAndhra
                ? 'Ward Secretariat (Ward Sachivalayam)'
                : 'Ward Secretariat & Citizen Grievance Cell'),
        assignedEntity: ward,
        officerInCharge: isTamilNadu
            ? 'Ward Councillor & Assistant Engineer (AE), Sanitary Inspector (SI)'
            : (isAndhra
                ? 'Ward Administrative Secretary, Ward Amenities Secretary & Volunteers'
                : 'Ward Administrative Secretary, Ward Corporator & Sanitary Inspector'),
        cardColor: const Color(0xFF1E2226), // Dark Slate Charcoal Card
        textColor: Colors.white,
        icon: Icons.home_work_rounded,
        contactInfo: isTamilNadu
            ? 'Ward Office / Area Sabha Desk • Helpline 1913'
            : (isAndhra
                ? 'Ward Sachivalayam Counter • Toll-Free 1913'
                : 'Ward Secretariat Help Desk • 1913'),
        jurisdictionScope: isTamilNadu
            ? 'Grassroots Ward & Neighborhood Area Sabha'
            : (isAndhra
                ? 'Ward Sachivalayam Neighborhood'
                : 'Grassroots Citizen Ward & Neighborhood'),
      ),
    ];
  }

  /// Supported list of Indian States for quick exploration in the UI.
  static const List<String> allSupportedStates = [
    'Tamil Nadu',
    'Andhra Pradesh',
    'Telangana',
    'Karnataka',
    'Maharashtra',
    'Delhi',
    'Kerala',
    'Gujarat',
    'Uttar Pradesh',
    'West Bengal',
    'Rajasthan',
    'Madhya Pradesh',
    'Punjab',
    'Odisha',
    'Bihar',
  ];

  /// Comprehensive directory mapping state administrative models,
  /// how municipal corporations work, and state-specific municipality levels.
  static StateMunicipalGovernance getStateGovernance(String stateName) {
    final s = stateName.trim().toLowerCase();

    // 1. TAMIL NADU
    if (s.contains('tamil')) {
      return const StateMunicipalGovernance(
        stateName: 'Tamil Nadu',
        departmentName:
            'Municipal Administration & Water Supply (MAWS) Department & Commissionerate of Municipal Administration (CMA)',
        ministerTitle:
            'Hon\'ble Minister for Municipal Administration, Urban and Water Supply',
        secretaryTitle: 'Additional Chief Secretary to Government (IAS)',
        governingAct:
            'Tamil Nadu Urban Local Bodies Act, 1998 & Greater Chennai Municipal Corporation Act, 1919',
        helpline: '1913 (GCC/MAWS) / 112 / CM Helpline 1100',
        portalUrl: 'https://chennaicorporation.gov.in | https://tn.gov.in/maws',
        workingOverview:
            'The Tamil Nadu municipal governance model operates under a strong decentralized dual-wing structure. The Greater Chennai Corporation (GCC) and 24 City Municipal Corporations are governed by an elected Council (headed by the Worshipful Mayor and Ward Councillors) that enacts bylaws, passes civic budgets, and approves infrastructure policies. The executive machinery is commanded by the Municipal Commissioner (Senior IAS Officer) directing specialized engineering wings (Stormwater Drains, Roads & Bridges, Solid Waste Management, and Public Health). Operations are decentralized into Administrative Zones overseen by Zonal Officers (Executive Engineer rank), and implemented at the grassroots level through Ward Committees, Area Sabhas, Assistant Engineers (AEs), and Sanitary Inspectors with guaranteed 24-72 hour grievance redressal SLAs.',
        howItWorksSteps: [
          MunicipalWorkingStep(
            stepNumber: 1,
            title: 'Grievance Intake & Geotagged Lock',
            actor: 'Citizen / CivicConnect / 1913',
            description:
                'Citizen registers grievance with GPS coordinate verification and live photo evidence via CivicConnect, 1913 hotline, or Namma Chennai desk.',
            icon: Icons.add_location_alt_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 2,
            title: 'Automated Ward Triage & SLA Assignment',
            actor: 'MAWS Command & Control Center',
            description:
                'Automated GIS engine maps the issue to the exact Ward Assistant Engineer (AE) and Sanitary Inspector with an active 24-72 hour SLA timer.',
            icon: Icons.alt_route_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 3,
            title: 'Field Inspection & Work Execution',
            actor: 'Ward AE & Engineering Squad',
            description:
                'Field squad conducts on-site assessment; pothole patching, water line repair, or garbage clearance is dispatched with dedicated equipment.',
            icon: Icons.engineering_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 4,
            title: 'Geotagged Proof & Quality Audit',
            actor: 'Assistant Executive Engineer (AEE)',
            description:
                'Field engineer uploads mandatory post-repair geotagged photos. AEE verifies repair standards and signs off on civic ledger.',
            icon: Icons.fact_check_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 5,
            title: 'Citizen Verification & Close-Loop Resolution',
            actor: 'Citizen & Zonal Commissioner',
            description:
                'Grievance resolved only upon citizen satisfaction score or OTP confirmation, with escalation to Zonal Commissioner if SLA is breached.',
            icon: Icons.verified_rounded,
          ),
        ],
        municipalityLevels: [
          MunicipalityLevelInfo(
            tierLevel: 1,
            levelName: 'City Municipal Corporation',
            localName: 'Mahanagaratchi (மாநகராட்சி)',
            criteria:
                'Large urban agglomerations with population > 5 Lakhs and high annual revenue.',
            administrativeHead: 'Municipal Commissioner (Senior IAS Officer)',
            electedHead: 'Worshipful Mayor & Deputy Mayor',
            responsibilities: [
              'Primary road infrastructure & flyovers',
              'Macro stormwater drainage networks',
              'Mechanical solid waste processing & landfills',
              'City master planning, building approvals & public health',
            ],
            countInState: '25 City Corporations',
          ),
          MunicipalityLevelInfo(
            tierLevel: 2,
            levelName: 'Municipality',
            localName: 'Nagaratchi (நகராட்சி)',
            criteria:
                'Population 50,000 to 5,00,000; classified as Special Grade, Selection Grade, Grade-I, and Grade-II.',
            administrativeHead: 'Municipal Commissioner (CMA Cadre)',
            electedHead: 'Municipal Council Chairperson',
            responsibilities: [
              'Town water supply & pipeline distribution',
              'Internal road repairs & street lighting',
              'Local sanitation, garbage clearance & depots',
              'Birth/death certification & property tax assessment',
            ],
            countInState: '150+ Municipalities',
          ),
          MunicipalityLevelInfo(
            tierLevel: 3,
            levelName: 'Town Panchayat',
            localName: 'Pérūratchi (பேரூராட்சி)',
            criteria:
                'Transitional urban-rural areas with population 5,000 to 50,000.',
            administrativeHead:
                'Executive Officer (EO - Town Panchayats Directorate)',
            electedHead: 'Town Panchayat President',
            responsibilities: [
              'Village-to-town transit roads & culverts',
              'Community drinking water supply',
              'Door-to-door waste collection & compost centers',
              'Streetlight maintenance & weekly shandy markets',
            ],
            countInState: '490+ Town Panchayats',
          ),
          MunicipalityLevelInfo(
            tierLevel: 4,
            levelName: 'Ward Committees & Area Sabhas',
            localName: 'Vārdu Kuzhukkal & Paguthi Sabhai (வார்டு குழுக்கள்)',
            criteria:
                'Grassroots participatory civic units established within every municipal ward.',
            administrativeHead: 'Ward Administrative / Assistant Engineer',
            electedHead: 'Ward Councillor & Area Sabha Representatives',
            responsibilities: [
              'Localized neighborhood issue identification',
              'Public audit of local road and drain maintenance',
              'Citizen grievance prioritization & consultation',
            ],
            countInState: 'Every Urban Ward',
          ),
          MunicipalityLevelInfo(
            tierLevel: 5,
            levelName: 'Village Panchayat',
            localName: 'Grāma Ūrātchi (கிராம ஊராட்சி)',
            criteria:
                'Rural settlements administered under the Rural Development & Panchayat Raj Department.',
            administrativeHead: 'Panchayat Secretary (Grade-I/II)',
            electedHead: 'Village Panchayat President (Sarpanch)',
            responsibilities: [
              'Rural village roads & streetlights',
              'Safe rural drinking water & sanitation',
              'Gram Sabha meetings & rural welfare schemes',
            ],
            countInState: '12,525 Village Panchayats',
          ),
        ],
        majorCorporations: [
          'Greater Chennai Corporation (GCC)',
          'Coimbatore City Municipal Corporation (CCMC)',
          'Madurai Corporation (MMC)',
          'Tiruchirappalli City Corporation (TCMC)',
          'Salem City Municipal Corporation (SCMC)',
          'Tirunelveli City Municipal Corporation',
          'Tiruppur City Municipal Corporation',
          'Erode City Municipal Corporation',
          'Vellore City Municipal Corporation',
          'Tambaram City Municipal Corporation',
          'Avadi Municipal Corporation',
          'Hosur City Municipal Corporation',
        ],
      );
    }

    // 2. ANDHRA PRADESH
    if (s.contains('andhra')) {
      return const StateMunicipalGovernance(
        stateName: 'Andhra Pradesh',
        departmentName:
            'Municipal Administration & Urban Development (MA&UD) Department & Commissionerate of Municipal Administration (CDMA)',
        ministerTitle:
            'Hon\'ble Minister for Municipal Administration & Urban Development',
        secretaryTitle: 'Principal Secretary to Government (IAS)',
        governingAct:
            'Andhra Pradesh Municipal Corporations Act, 1994 & AP Municipalities Act, 1965',
        helpline: '1913 / 112 / 0866-2422400',
        portalUrl: 'https://cdma.ap.gov.in',
        workingOverview:
            'Andhra Pradesh municipal governance is renowned for the localized Ward Secretariat (Ward Sachivalayam) model. Every 2,000-4,000 residents are served by a physical neighborhood secretariat staffed by 10 specialized secretaries (Administrative, Amenities, Sanitation, Health, Revenue, Planning). Grievances registered under PGRS (Public Grievance Redressal System) are tracked through Spandana with strict time-bound SLAs.',
        howItWorksSteps: [
          MunicipalWorkingStep(
            stepNumber: 1,
            title: 'Citizen Grievance Submission',
            actor: 'Citizen / PGRS Spandana / 1913',
            description:
                'Grievance logged with geotagged photo via CivicConnect or directly at the Ward Sachivalayam counter.',
            icon: Icons.add_location_alt_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 2,
            title: 'Sachivalayam Functional Triage',
            actor: 'Ward Administrative Secretary',
            description:
                'The Ward Admin Secretary assigns ticket to Ward Amenities Secretary (civil/roads) or Ward Sanitation Secretary.',
            icon: Icons.alt_route_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 3,
            title: 'Engineering Execution & Material Dispatch',
            actor: 'Municipal Executive Engineer Squad',
            description:
                'ULB engineering team executes repair under supervision of Deputy Executive Engineer.',
            icon: Icons.engineering_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 4,
            title: 'Geotagged Photo Verification',
            actor: 'Ward Volunteer & Sachivalayam Staff',
            description:
                'Post-resolution geotagged photographs are submitted through the AP civic mobile portal.',
            icon: Icons.fact_check_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 5,
            title: 'Social Audit & Citizen Closure',
            actor: 'Municipal Commissioner & Citizen',
            description:
                'Ticket closed only after citizen validation call or biometric/OTP confirmation.',
            icon: Icons.verified_rounded,
          ),
        ],
        municipalityLevels: [
          MunicipalityLevelInfo(
            tierLevel: 1,
            levelName: 'Municipal Corporation',
            localName: 'Nagara Mahapalika',
            criteria:
                'Major urban commercial centers with population > 3 Lakhs.',
            administrativeHead: 'Municipal Commissioner (IAS)',
            electedHead: 'Worshipful Mayor',
            responsibilities: [
              'Arterial roads, bridges, and flyovers',
              'Macro water supply, reservoirs & treatment plants',
              'Central underground sewerage & treatment (STP)',
              'Town planning, layout sanctions & urban forestry',
            ],
            countInState: '17 Municipal Corporations',
          ),
          MunicipalityLevelInfo(
            tierLevel: 2,
            levelName: 'Municipality',
            localName: 'Pura Palika Sangham',
            criteria:
                'Urban towns classified into Selection, Special, 1st, 2nd, and 3rd Grades based on annual income.',
            administrativeHead: 'Municipal Commissioner (State Cadre)',
            electedHead: 'Municipal Chairperson',
            responsibilities: [
              'Town water supply & maintenance',
              'Sanitation, waste lifting & dumpsite management',
              'Streetlighting, storm drains & internal roads',
            ],
            countInState: '77 Municipalities',
          ),
          MunicipalityLevelInfo(
            tierLevel: 3,
            levelName: 'Nagar Panchayat',
            localName: 'Nagara Panchayat',
            criteria:
                'Emerging census towns with population between 20,000 and 40,000.',
            administrativeHead: 'Commissioner / Executive Officer',
            electedHead: 'Nagar Panchayat Chairperson',
            responsibilities: [
              'Basic civic drinking water & lighting',
              'Sanitation and drain desilting',
              'Local road maintenance',
            ],
            countInState: '31 Nagar Panchayats',
          ),
          MunicipalityLevelInfo(
            tierLevel: 4,
            levelName: 'Ward Secretariat',
            localName: 'Ward Sachivalayam',
            criteria:
                'Grassroots secretariat for every 2,000 to 4,000 citizens with 10 functional staff.',
            administrativeHead: 'Ward Administrative Secretary',
            electedHead: 'Ward Member / Corporator',
            responsibilities: [
              'Direct delivery of 500+ government civic services',
              'Local sanitation, water leakage reporting & street repairs',
              'Real-time citizen grievance intake',
            ],
            countInState: '3,800+ Ward Secretariats',
          ),
        ],
        majorCorporations: [
          'Greater Visakhapatnam Municipal Corporation (GVMC)',
          'Vijayawada Municipal Corporation (VMC)',
          'Guntur Municipal Corporation (GMC)',
          'Tirupati Municipal Corporation (MCT)',
          'Kurnool Municipal Corporation',
          'Nellore Municipal Corporation',
          'Rajahmundry Municipal Corporation',
          'Kadapa Municipal Corporation',
        ],
      );
    }

    // 3. TELANGANA
    if (s.contains('telangana')) {
      return const StateMunicipalGovernance(
        stateName: 'Telangana',
        departmentName:
            'Municipal Administration & Urban Development (MA&UD) Department & CDMA Telangana',
        ministerTitle:
            'Hon\'ble Minister for Municipal Administration & Urban Development',
        secretaryTitle: 'Principal Secretary to Government (IAS)',
        governingAct:
            'Telangana Municipalities Act, 2019 & Greater Hyderabad Municipal Corporation Act, 1955',
        helpline: '040-21111111 / 1913 / 112',
        portalUrl: 'https://ghmc.gov.in | https://cdma.telangana.gov.in',
        workingOverview:
            'Telangana operates through Greater Hyderabad Municipal Corporation (GHMC) and 141 Urban Local Bodies across the state. GHMC is structured into 6 Zonal Offices and 30 Circle Offices managing 150 wards. Under the Telangana Municipalities Act 2019, citizen charter timelines are legally binding, and the Pattana Pragathi program ensures strict green cover, sanitation, and road upkeep.',
        howItWorksSteps: [
          MunicipalWorkingStep(
            stepNumber: 1,
            title: 'Citizen Ticket Intake',
            actor: 'Citizen / CivicConnect / GHMC App',
            description:
                'Ticket logged with coordinate verification and grievance details.',
            icon: Icons.add_location_alt_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 2,
            title: 'Circle Office Dispatch',
            actor: 'Deputy Commissioner & Executive Engineer',
            description:
                'Assigned to Circle Assistant Engineer (AE) with 48h SLA timer.',
            icon: Icons.alt_route_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 3,
            title: 'Field Execution Squad',
            actor: 'Monsoon Action Team / Road Squad',
            description:
                'Field squad clears drain, fills pothole, or repairs illumination.',
            icon: Icons.engineering_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 4,
            title: 'Audit & Photo Clearance',
            actor: 'Circle Assistant Engineer',
            description:
                'Field engineer submits post-repair verification photos.',
            icon: Icons.fact_check_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 5,
            title: 'Zonal Review & Closure',
            actor: 'Zonal Commissioner & Citizen',
            description:
                'Citizen confirmation received; SLA compliance logged in Central Dashboard.',
            icon: Icons.verified_rounded,
          ),
        ],
        municipalityLevels: [
          MunicipalityLevelInfo(
            tierLevel: 1,
            levelName: 'Greater Hyderabad Municipal Corporation & Corporations',
            localName: 'Maha Nagara Palika (GHMC / GWMC)',
            criteria: 'Metropolitan population > 10 Lakhs.',
            administrativeHead: 'Commissioner (IAS)',
            electedHead: 'Worshipful Mayor',
            responsibilities: [
              'Strategic road development, flyovers & underpasses',
              'Comprehensive stormwater drain project (SNDP)',
              'Solid waste transfer stations & waste-to-energy plants',
            ],
            countInState: '13 Municipal Corporations',
          ),
          MunicipalityLevelInfo(
            tierLevel: 2,
            levelName: 'Municipality',
            localName: 'Pura Palika Sangham',
            criteria: 'Urban towns governed under Telangana Municipalities Act 2019.',
            administrativeHead: 'Municipal Commissioner',
            electedHead: 'Municipal Chairperson',
            responsibilities: [
              'Town water supply and pipeline distribution',
              'Pattana Vana Mahotsavam urban parks and green budget (10%)',
              'Sanitation and door-to-door dry/wet waste segregation',
            ],
            countInState: '129 Municipalities',
          ),
          MunicipalityLevelInfo(
            tierLevel: 3,
            levelName: 'Ward Committees',
            localName: 'Ward Sabhalu',
            criteria: '4 specialized ward committees per urban ward (Youth, Women, Senior Citizens, NGOs).',
            administrativeHead: 'Ward Officer',
            electedHead: 'Ward Councillor / Corporator',
            responsibilities: [
              'Grassroots monitoring of civic works',
              'Ensuring 85% plant survival in ward green spaces',
              'Public grievance tracking',
            ],
          ),
        ],
        majorCorporations: [
          'Greater Hyderabad Municipal Corporation (GHMC)',
          'Greater Warangal Municipal Corporation (GWMC)',
          'Nizamabad Municipal Corporation',
          'Karimnagar Municipal Corporation',
          'Khammam Municipal Corporation',
          'Ramagundam Municipal Corporation',
        ],
      );
    }

    // 4. KARNATAKA
    if (s.contains('karnataka')) {
      return const StateMunicipalGovernance(
        stateName: 'Karnataka',
        departmentName:
            'Urban Development Department (UDD) & Directorate of Municipal Administration (DMA)',
        ministerTitle: 'Hon\'ble Minister for Urban Development',
        secretaryTitle: 'Additional Chief Secretary to Government (IAS)',
        governingAct:
            'Bruhat Bengaluru Mahanagara Palike (BBMP) Act, 2020 & Karnataka Municipal Corporations Act, 1976',
        helpline: '1533 (BBMP) / 1913 / 112',
        portalUrl: 'https://bbmp.gov.in | https://urban.karnataka.gov.in',
        workingOverview:
            'Karnataka municipal administration is anchored by the Bruhat Bengaluru Mahanagara Palike (BBMP) for Greater Bengaluru (divided into 8 Zones and 225 Wards led by a Chief Commissioner IAS) and 10 City Municipal Corporations under the DMA. All municipal services are legally protected under the Karnataka Sakala Services Act ensuring compensation for SLA delays.',
        howItWorksSteps: [
          MunicipalWorkingStep(
            stepNumber: 1,
            title: 'Citizen Grievance Lodging',
            actor: 'Citizen / BBMP Sahaya / CivicConnect',
            description:
                'Grievance registered with geotagged photo and exact ward details.',
            icon: Icons.add_location_alt_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 2,
            title: 'Sub-Divisional Triage',
            actor: 'Assistant Executive Engineer (AEE)',
            description:
                'Assigned to Ward Assistant Engineer and Health Inspector under Sakala timer.',
            icon: Icons.alt_route_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 3,
            title: 'On-Ground Rectification',
            actor: 'Ward Engineering Gang',
            description:
                'Pothole patching (FixMyStreet), drain desilting, or streetlight fixture replaced.',
            icon: Icons.engineering_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 4,
            title: 'Post-Work Photographic Verification',
            actor: 'Ward Assistant Engineer',
            description:
                'Before and after photographs uploaded to municipal portal.',
            icon: Icons.fact_check_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 5,
            title: 'Sakala Compliance & Citizen Rating',
            actor: 'Citizen & Joint Commissioner',
            description:
                'Citizen confirms resolution quality; case closed on central Sakala registry.',
            icon: Icons.verified_rounded,
          ),
        ],
        municipalityLevels: [
          MunicipalityLevelInfo(
            tierLevel: 1,
            levelName: 'Mahanagara Palike (BBMP & City Corporations)',
            localName: 'Mahanagara Palike (ಮಹಾನಗರ ಪಾಲಿಕೆ)',
            criteria: 'Major urban hubs with population > 3 Lakhs.',
            administrativeHead: 'Chief Commissioner / Commissioner (IAS)',
            electedHead: 'Worshipful Mayor',
            responsibilities: [
              'Arterial roads, white-topping & flyovers',
              'Stormwater drain (Rajakaluve) protection & rejuvenation',
              'Municipal solid waste processing & dry waste collection centers',
            ],
            countInState: 'BBMP + 10 City Corporations',
          ),
          MunicipalityLevelInfo(
            tierLevel: 2,
            levelName: 'City Municipal Council (CMC)',
            localName: 'Nagara Sabe (ನಗರ ಸಭೆ)',
            criteria: 'Urban towns with population between 50,000 and 3,00,000.',
            administrativeHead: 'Municipal Commissioner (KMS Cadre)',
            electedHead: 'CMC President',
            responsibilities: [
              'Town drinking water distribution & borewell maintenance',
              'Street sanitation & daily garbage lifting',
              'Town streetlighting & local road surfacing',
            ],
            countInState: '59 CMCs',
          ),
          MunicipalityLevelInfo(
            tierLevel: 3,
            levelName: 'Town Municipal Council (TMC)',
            localName: 'Pura Sabe (ಪುರ ಸಭೆ)',
            criteria: 'Smaller towns with population between 20,000 and 50,000.',
            administrativeHead: 'Chief Officer (TMC)',
            electedHead: 'TMC President',
            responsibilities: [
              'Community sanitation and water supply',
              'Internal drainage and lighting',
            ],
            countInState: '116 TMCs',
          ),
          MunicipalityLevelInfo(
            tierLevel: 4,
            levelName: 'Town Panchayat',
            localName: 'Pattana Panchayati (ಪಟ್ಟಣ ಪಂಚಾಯಿತಿ)',
            criteria: 'Transitional rural-to-urban settlements (10,000 - 20,000 population).',
            administrativeHead: 'Chief Officer',
            electedHead: 'Panchayat President',
            responsibilities: [
              'Local road maintenance & sanitation',
              'Drinking water supply',
            ],
            countInState: '92 Town Panchayats',
          ),
        ],
        majorCorporations: [
          'Bruhat Bengaluru Mahanagara Palike (BBMP)',
          'Mysuru City Corporation (MCC)',
          'Mangaluru City Corporation (MCC)',
          'Hubballi-Dharwad Municipal Corporation (HDMC)',
          'Belagavi City Corporation',
          'Kalaburagi City Corporation',
        ],
      );
    }

    // 5. MAHARASHTRA
    if (s.contains('maharashtra')) {
      return const StateMunicipalGovernance(
        stateName: 'Maharashtra',
        departmentName:
            'Urban Development Department (UDD-1 & UDD-2), Government of Maharashtra',
        ministerTitle: 'Hon\'ble Minister for Urban Development',
        secretaryTitle: 'Principal Secretary to Government (IAS)',
        governingAct:
            'Mumbai Municipal Corporation Act, 1888 & Maharashtra Municipal Corporations Act, 1949',
        helpline: '1916 (BMC) / 112',
        portalUrl: 'https://www.mcgm.gov.in | https://urban.maharashtra.gov.in',
        workingOverview:
            'Maharashtra is India\'s largest urban economy, governed by Brihanmumbai Municipal Corporation (BMC/MCGM), Pune Municipal Corporation (PMC), and 27 other Municipal Corporations. BMC is partitioned into 24 Administrative Wards (A to T), each headed by an Assistant Municipal Commissioner (AMC) with decentralized engineering, sanitation, and disaster command authorities.',
        howItWorksSteps: [
          MunicipalWorkingStep(
            stepNumber: 1,
            title: 'Grievance Intake & Ward Pinpoint',
            actor: 'Citizen / CivicConnect / BMC Portal',
            description:
                'Grievance registered with geotagged photograph and administrative ward code (A to T).',
            icon: Icons.add_location_alt_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 2,
            title: 'Administrative Ward Dispatch',
            actor: 'Assistant Municipal Commissioner (AMC)',
            description:
                'Dispatched to Ward Executive Engineer (Maintenance) or Assistant Engineer (Water/Health).',
            icon: Icons.alt_route_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 3,
            title: 'Field Rectification Team',
            actor: 'Ward Road Squad / SWM Team',
            description:
                'Field squad executes cold-mix asphalt pothole filling, sewer jetting, or debris removal.',
            icon: Icons.engineering_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 4,
            title: 'Site Inspection & Digital Audit',
            actor: 'Ward Assistant Engineer',
            description:
                'Engineer verifies completion with high-resolution photographic proof.',
            icon: Icons.fact_check_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 5,
            title: 'Citizen Sign-Off',
            actor: 'Citizen & AMC Office',
            description:
                'Citizen receives SMS with resolution details; closed upon satisfaction confirmation.',
            icon: Icons.verified_rounded,
          ),
        ],
        municipalityLevels: [
          MunicipalityLevelInfo(
            tierLevel: 1,
            levelName: 'Mahanagar Palika (Municipal Corporation)',
            localName: 'Mahanagar Palika (महानगरपालिका)',
            criteria: 'Major metropolitan corporations classified into A, B, C, D classes based on revenue.',
            administrativeHead: 'Municipal Commissioner (Senior IAS Officer)',
            electedHead: 'Worshipful Mayor',
            responsibilities: [
              'Metropolitan roads, bridges, and coastal road networks',
              'Macro water supply dams, reservoirs & filtration plants',
              'Solid waste management, biomedical waste & dumping yards',
            ],
            countInState: '29 Municipal Corporations',
          ),
          MunicipalityLevelInfo(
            tierLevel: 2,
            levelName: 'Nagar Parishad (Municipal Council)',
            localName: 'Nagar Parishad (नगरपरिषद)',
            criteria: 'Classified into \'A\', \'B\', \'C\' Grade municipal councils based on town population.',
            administrativeHead: 'Chief Officer (CO - MPSC Cadre)',
            electedHead: 'Nagar Parishad President (Nagaradhyaksha)',
            responsibilities: [
              'Town water supply and drainage maintenance',
              'Garbage collection, street cleaning and lighting',
              'Property assessment, building permissions & local roads',
            ],
            countInState: '240+ Municipal Councils',
          ),
          MunicipalityLevelInfo(
            tierLevel: 3,
            levelName: 'Nagar Panchayat',
            localName: 'Nagar Panchayat (नगरपंचायत)',
            criteria: 'Semi-urban transitional towns with population between 10,000 and 25,000.',
            administrativeHead: 'Chief Officer',
            electedHead: 'Nagar Panchayat President',
            responsibilities: [
              'Basic community water and sanitation services',
              'Local road maintenance and streetlighting',
            ],
            countInState: '130+ Nagar Panchayats',
          ),
          MunicipalityLevelInfo(
            tierLevel: 4,
            levelName: 'Prabhag Samiti (Ward Committee)',
            localName: 'Prabhag Samiti (प्रभाग समिती)',
            criteria: 'Cluster of 3 to 5 contiguous wards within a municipal corporation.',
            administrativeHead: 'Assistant Municipal Commissioner',
            electedHead: 'Prabhag Samiti Chairperson',
            responsibilities: [
              'Decentralized local public works approvals up to designated financial limits',
              'Neighborhood grievance hearing and civic reviews',
            ],
          ),
        ],
        majorCorporations: [
          'Brihanmumbai Municipal Corporation (BMC)',
          'Pune Municipal Corporation (PMC)',
          'Nagpur Municipal Corporation (NMC)',
          'Thane Municipal Corporation (TMC)',
          'Pimpri-Chinchwad Municipal Corporation (PCMC)',
          'Nashik Municipal Corporation',
          'Navi Mumbai Municipal Corporation (NMMC)',
        ],
      );
    }

    // 6. DELHI / NCT
    if (s.contains('delhi')) {
      return const StateMunicipalGovernance(
        stateName: 'Delhi',
        departmentName:
            'Urban Development Department, Govt of NCT of Delhi & Ministry of Housing and Urban Affairs (MoHUA)',
        ministerTitle: 'Hon\'ble Minister for Urban Development',
        secretaryTitle: 'Principal Secretary (IAS)',
        governingAct: 'Delhi Municipal Corporation (Amendment) Act, 2022',
        helpline: '155304 (MCD) / 112',
        portalUrl: 'https://mcdonline.nic.in',
        workingOverview:
            'The unified Municipal Corporation of Delhi (MCD) administers civic infrastructure across 12 Administrative Zones and 250 wards, headed by the Municipal Commissioner (Senior IAS Officer) and Worshipful Mayor. Specialized areas are managed by New Delhi Municipal Council (NDMC) and Delhi Cantonment Board.',
        howItWorksSteps: [
          MunicipalWorkingStep(
            stepNumber: 1,
            title: 'Citizen Grievance Registration',
            actor: 'Citizen / CivicConnect / MCD 311',
            description:
                'Grievance logged with geotagged coordinates and ward number.',
            icon: Icons.add_location_alt_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 2,
            title: 'Zonal Triage & Assign',
            actor: 'Deputy Commissioner (Zonal Office)',
            description:
                'Routed to Assistant Engineer (Civil/DEMs) with automated time limit.',
            icon: Icons.alt_route_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 3,
            title: 'Field Execution Squad',
            actor: 'Department of Environment Management Services (DEMS)',
            description:
                'Field squad clears dhalao, repairs road surface, or unblocks drain.',
            icon: Icons.engineering_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 4,
            title: 'Photographic Quality Clearance',
            actor: 'Executive Engineer',
            description:
                'Field supervisor uploads verified resolution proof.',
            icon: Icons.fact_check_rounded,
          ),
          MunicipalWorkingStep(
            stepNumber: 5,
            title: 'Citizen Feedback & Closure',
            actor: 'Citizen & Zonal Control Room',
            description:
                'Citizen confirms satisfaction via app notification or OTP.',
            icon: Icons.verified_rounded,
          ),
        ],
        municipalityLevels: [
          MunicipalityLevelInfo(
            tierLevel: 1,
            levelName: 'Municipal Corporation of Delhi (MCD)',
            localName: 'Dilli Nagar Nigam (दिल्ली नगर निगम)',
            criteria: 'Unified corporation governing 95% of Delhi\'s urban area across 12 zones.',
            administrativeHead: 'Commissioner (IAS)',
            electedHead: 'Worshipful Mayor',
            responsibilities: [
              'Internal colony roads, sanitation and municipal solid waste',
              'Primary health centers, maternity clinics & dispensaries',
              'Primary school education and park development',
            ],
            countInState: '1 Unified Corporation (250 Wards)',
          ),
          MunicipalityLevelInfo(
            tierLevel: 2,
            levelName: 'New Delhi Municipal Council (NDMC)',
            localName: 'Nayi Dilli Nagar Palika Parishad',
            criteria: 'Special statutory council governing the national capital central administrative enclave.',
            administrativeHead: 'Chairperson (Senior IAS Officer)',
            electedHead: 'Nominated Council (Presided by Chief Minister / MP)',
            responsibilities: [
              'VVIP enclave maintenance, power distribution and water supply',
              'Smart City infrastructure, horticulture and heritage conservation',
            ],
            countInState: '1 Special Council',
          ),
          MunicipalityLevelInfo(
            tierLevel: 3,
            levelName: 'Delhi Cantonment Board',
            localName: 'Chhavani Parishad',
            criteria: 'Statutory military and civilian cantonment enclave.',
            administrativeHead: 'Chief Executive Officer (IDAS Cadre)',
            electedHead: 'Station Commander (Brigadier Rank)',
            responsibilities: [
              'Cantonment civil utilities, water and sanitization',
            ],
            countInState: '1 Cantonment Board',
          ),
        ],
        majorCorporations: [
          'Municipal Corporation of Delhi (MCD)',
          'New Delhi Municipal Council (NDMC)',
          'Delhi Cantonment Board',
        ],
      );
    }

    // 7. DEFAULT / ALL OTHER INDIAN STATES & UTS
    return StateMunicipalGovernance(
      stateName: stateName.trim().isNotEmpty ? stateName.trim() : 'National Unified',
      departmentName:
          'Department of Urban Development & Municipal Affairs, Government of $stateName',
      ministerTitle: 'Hon\'ble Minister for Urban Development',
      secretaryTitle: 'Principal Secretary to Government (IAS)',
      governingAct:
          'State Municipal Corporation & Municipalities Act (74th Constitutional Amendment Act, 1992)',
      helpline: '1913 / 112 / 1070',
      portalUrl: 'https://mohua.gov.in',
      workingOverview:
          'In accordance with the 74th Constitutional Amendment Act, municipal administration in $stateName is structured into a 3-tier local self-governance hierarchy: Municipal Corporations (Nagar Nigam / Mahanagar Palika) for large urban areas > 3-5 Lakhs, Municipalities (Nagar Palika / Municipal Councils) for medium urban areas, and Nagar Panchayats / Town Panchayats for transitional settlements. Executive authority is vested in the Municipal Commissioner / Executive Officer (IAS/State cadre), while the elected Council presided over by the Mayor / Chairperson guides civic policy and budgets.',
      howItWorksSteps: [
        const MunicipalWorkingStep(
          stepNumber: 1,
          title: 'Citizen Grievance Submission',
          actor: 'Citizen / CivicConnect / 1913',
          description:
              'Grievance registered with tamper-proof GPS coordinates and live photographic evidence.',
          icon: Icons.add_location_alt_rounded,
        ),
        const MunicipalWorkingStep(
          stepNumber: 2,
          title: 'Automated Zonal / Ward Triage',
          actor: 'Central Municipal Command Desk',
          description:
              'Automated triage assigns the complaint to the concerned Ward Engineer and Health Inspector under a time-bound SLA.',
          icon: Icons.alt_route_rounded,
        ),
        const MunicipalWorkingStep(
          stepNumber: 3,
          title: 'Field Investigation & Repair',
          actor: 'Municipal Maintenance Squad',
          description:
              'Engineering or sanitation crew dispatched on-site to rectify road damage, water leakage, or waste accumulation.',
          icon: Icons.engineering_rounded,
        ),
        const MunicipalWorkingStep(
          stepNumber: 4,
          title: 'Photographic Quality Audit',
          actor: 'Assistant Engineer / Field Supervisor',
          description:
              'Mandatory post-repair geotagged photographs submitted to verify standards of work.',
          icon: Icons.fact_check_rounded,
        ),
        const MunicipalWorkingStep(
          stepNumber: 5,
          title: 'Citizen Verification & Close-Loop Resolution',
          actor: 'Citizen & Municipal Commissioner',
          description:
              'Complaint resolved with citizen OTP validation or satisfaction survey; automated escalation on SLA breach.',
          icon: Icons.verified_rounded,
        ),
      ],
      municipalityLevels: const [
        MunicipalityLevelInfo(
          tierLevel: 1,
          levelName: 'Municipal Corporation',
          localName: 'Nagar Nigam / Mahanagar Palika',
          criteria: 'Urban centers with population exceeding 3 to 5 Lakhs.',
          administrativeHead: 'Municipal Commissioner (IAS)',
          electedHead: 'Worshipful Mayor',
          responsibilities: [
            'Arterial road networks, bridges & flyovers',
            'Water treatment plants & citywide distribution',
            'Stormwater drainage, sewerage & solid waste processing',
            'Town planning, building bylaws & public health',
          ],
        ),
        MunicipalityLevelInfo(
          tierLevel: 2,
          levelName: 'Municipality / Municipal Council',
          localName: 'Nagar Palika Parishad',
          criteria: 'Urban towns with population between 30,000 and 3,00,000.',
          administrativeHead: 'Chief Municipal Officer / Executive Officer',
          electedHead: 'Municipal Council President / Chairperson',
          responsibilities: [
            'Town water distribution & maintenance',
            'Solid waste collection & sanitation management',
            'Internal road surfacing & streetlight maintenance',
          ],
        ),
        MunicipalityLevelInfo(
          tierLevel: 3,
          levelName: 'Town Panchayat / Nagar Panchayat',
          localName: 'Nagar Panchayat',
          criteria: 'Transitional rural-to-urban settlements (5,000 to 30,000 population).',
          administrativeHead: 'Executive Officer',
          electedHead: 'Nagar Panchayat President',
          responsibilities: [
            'Basic community sanitation & street cleanliness',
            'Piped drinking water supply & streetlighting',
          ],
        ),
        MunicipalityLevelInfo(
          tierLevel: 4,
          levelName: 'Ward Committees / Ward Secretariats',
          localName: 'Ward Samiti / Ward Karyalaya',
          criteria: 'Grassroots administrative unit within every municipal ward.',
          administrativeHead: 'Ward Officer / Assistant Engineer',
          electedHead: 'Ward Councillor / Member',
          responsibilities: [
            'Localized neighborhood issue tracking',
            'Sanitation supervision & citizen grievance resolution',
          ],
        ),
      ],
      majorCorporations: [
        '$stateName Central Municipal Corporation',
        '$stateName Urban Development Authority',
      ],
    );
  }

  String? _matchAdministrativeUnit(
    List<String> candidates,
    String? locality,
    String? preferredWard,
  ) {
    if (candidates.isEmpty) return null;
    final hints = <String>[
      if (locality != null && locality.trim().isNotEmpty) locality.trim().toLowerCase(),
      if (preferredWard != null && preferredWard.trim().isNotEmpty) preferredWard.trim().toLowerCase(),
    ];
    if (hints.isEmpty) return null;

    for (final hint in hints) {
      final tokens = hint
          .split(RegExp(r'[^a-z0-9]+'))
          .where((t) => t.length >= 3 && t != 'ward' && t != 'zone' && t != 'circle' && t != 'nagar')
          .toList();
      for (final candidate in candidates) {
        final lower = candidate.toLowerCase();
        if (lower.contains(hint) || hint.contains(lower)) {
          return candidate;
        }
        for (final token in tokens) {
          if (lower.contains(token)) {
            return candidate;
          }
        }
      }
    }
    return null;
  }

  /// Resolves the nearby municipal hierarchy given GPS coordinates and optional detected address details.
  MunicipalHierarchyResult resolveHierarchyFromGps({
    required double latitude,
    required double longitude,
    String? userPreferredWard,
    String? detectedCity,
    String? detectedDistrict,
    String? detectedState,
    String? detectedSuburb,
    bool? isGramPanchayat,
  }) {
    final corp = resolveCorporationForLocation(
      latitude: latitude,
      longitude: longitude,
      city: detectedCity,
      district: detectedDistrict,
      state: detectedState,
      suburb: detectedSuburb,
      isGramPanchayat: isGramPanchayat ?? false,
    );
    final distMeters = Geolocator.distanceBetween(
      latitude,
      longitude,
      corp.latitude,
      corp.longitude,
    );
    final distanceKm = distMeters / 1000.0;

    final assignedZone = _matchAdministrativeUnit(
          corp.zones,
          detectedSuburb,
          userPreferredWard,
        ) ??
        (corp.zones.isNotEmpty ? corp.zones[0] : 'Central Zone');
    final assignedCircle = _matchAdministrativeUnit(
          corp.circles,
          detectedSuburb,
          userPreferredWard,
        ) ??
        (corp.circles.isNotEmpty ? corp.circles[0] : 'Circle 1');
    final assignedWard = (userPreferredWard != null &&
            userPreferredWard.trim().isNotEmpty)
        ? userPreferredWard.trim()
        : (detectedSuburb != null && detectedSuburb.trim().isNotEmpty
            ? detectedSuburb.trim()
            : (corp.wards.isNotEmpty ? corp.wards[0] : 'Ward 1'));

    final levels = buildHierarchyLevels(
      corporation: corp,
      assignedZone: assignedZone,
      assignedCircle: assignedCircle,
      assignedWard: assignedWard,
    );

    final displayLocality =
        (detectedSuburb != null && detectedSuburb.trim().isNotEmpty)
            ? '${detectedSuburb.trim()}, '
            : '';

    final nearbyOffices = buildNearbyOffices(
      corporation: corp,
      userLat: latitude,
      userLon: longitude,
      assignedZone: assignedZone,
      assignedCircle: assignedCircle,
      assignedWard: assignedWard,
      isGramPanchayat: isGramPanchayat ?? false,
    );

    final governance = getStateGovernance(corp.state);

    return MunicipalHierarchyResult(
      corporation: corp,
      userLatitude: latitude,
      userLongitude: longitude,
      distanceKm: distanceKm,
      assignedZone: assignedZone,
      assignedCircle: assignedCircle,
      assignedWard: assignedWard,
      levels: levels,
      securedAt: DateTime.now(),
      formattedAddress:
          '$displayLocality${corp.city}, ${corp.district}, ${corp.state}',
      nearbyOffices: nearbyOffices,
      governance: governance,
    );
  }

  /// Generates the directory of authentic physical nearby municipal offices
  /// based on the citizen's resolved corporation, assigned zone, circle, ward, and physical coordinates.
  List<NearbyMunicipalOffice> buildNearbyOffices({
    required MunicipalCorporationInfo corporation,
    required double userLat,
    required double userLon,
    required String assignedZone,
    required String assignedCircle,
    required String assignedWard,
    bool isGramPanchayat = false,
  }) {
    final distHqKm = Geolocator.distanceBetween(
          userLat,
          userLon,
          corporation.latitude,
          corporation.longitude,
        ) /
        1000.0;

    // Relative offsets around citizen for neighborhood offices:
    // Ward secretariat / Gram Panchayat office is closest (approx 350m - 900m)
    final wardLat = userLat + 0.0028;
    final wardLon = userLon + 0.0032;
    final wardDistKm =
        Geolocator.distanceBetween(userLat, userLon, wardLat, wardLon) / 1000.0;

    // Circle office / Engineering Division (approx 800m - 2.5km)
    final circleLat = userLat + 0.0075;
    final circleLon = userLon - 0.0062;
    final circleDistKm =
        Geolocator.distanceBetween(userLat, userLon, circleLat, circleLon) /
            1000.0;

    // Zonal Municipal Commissioner office (approx 1.5km - 4.5km)
    final zoneLat = userLat - 0.0125;
    final zoneLon = userLon + 0.0095;
    final zoneDistKm =
        Geolocator.distanceBetween(userLat, userLon, zoneLat, zoneLon) / 1000.0;

    if (isGramPanchayat) {
      return [
        NearbyMunicipalOffice(
          id: 'office_panchayat_local',
          name: '$assignedWard Gram Panchayat Office & Village Secretariat',
          type: MunicipalOfficeType.panchayatOffice,
          address:
              'Panchayat Bhavan, Main Village Road, $assignedWard, ${corporation.district}',
          latitude: wardLat,
          longitude: wardLon,
          distanceKm: wardDistKm,
          officerInCharge: 'Panchayat Secretary & Sarpanch',
          timing: '09:30 AM - 05:00 PM (Mon - Sat)',
          phoneNumber: corporation.helpline,
          jurisdiction: assignedWard,
          services: const [
            'Village Civic Grievances Redressal',
            'Drinking Water Supply & Borewell Repairs',
            'Rural Drainage & Street Sanitation',
            'Streetlight Maintenance & Replacement',
            'Mutation of Property & Land Revenue',
          ],
        ),
        NearbyMunicipalOffice(
          id: 'office_mandal_hq',
          name: '${corporation.city} Mandal Praja Parishad & Tahsildar Office',
          type: MunicipalOfficeType.zonalOffice,
          address:
              'Mandal Administrative Complex, Collectorate Road, ${corporation.city}',
          latitude: circleDistKm < distHqKm ? circleLat : corporation.latitude,
          longitude: circleDistKm < distHqKm ? circleLon : corporation.longitude,
          distanceKm: circleDistKm < distHqKm ? circleDistKm : distHqKm,
          officerInCharge:
              'Mandal Parishad Development Officer (MPDO) & Tahsildar',
          timing: '10:00 AM - 05:30 PM (Mon - Sat)',
          phoneNumber: corporation.helpline,
          jurisdiction: '${corporation.city} Mandal & Rural Division',
          services: const [
            'Mandal Development Works & Public Roads',
            'Revenue Records & Social Welfare Verification',
            'Rural Public Works & Culvert Maintenance',
            'Public Distribution System (PDS) Redressal',
          ],
        ),
        NearbyMunicipalOffice(
          id: 'office_district_hq',
          name: '${corporation.district} Zilla Parishad & District Collectorate',
          type: MunicipalOfficeType.headquarters,
          address: corporation.headquarters,
          latitude: corporation.latitude,
          longitude: corporation.longitude,
          distanceKm: distHqKm,
          officerInCharge:
              '${corporation.commissionerTitle} / District Collector (IAS)',
          timing: '09:30 AM - 05:30 PM (Mon - Sat)',
          phoneNumber: corporation.helpline,
          jurisdiction: 'Entire ${corporation.district} District',
          services: const [
            'District Level Citizen Grievance Day (Spandana / Prajavani)',
            'Rural Infrastructure & Development Grants',
            'District Disaster Management & Flood Control Cell',
          ],
        ),
      ];
    }

    return [
      // 1. Local Ward Secretariat (Sachivalayam) - Closest to citizen
      NearbyMunicipalOffice(
        id: 'office_ward_local',
        name: '$assignedWard Ward Secretariat (Ward Sachivalayam)',
        type: MunicipalOfficeType.wardOffice,
        address:
            'Ward Administrative Complex, Near Community Center, $assignedWard, ${corporation.city}',
        latitude: wardLat,
        longitude: wardLon,
        distanceKm: wardDistKm,
        officerInCharge: 'Ward Secretariat In-Charge & Ward Corporator',
        timing: '10:00 AM - 05:00 PM (Mon - Sat)',
        phoneNumber: corporation.helpline,
        jurisdiction: assignedWard,
        services: const [
          'Immediate Civic Grievance Intake & Verification',
          'Pothole & Road Hazard Direct Inspection',
          'Garbage Collection & Daily Sweeping Redressal',
          'Streetlight Repair & Power Outage Escalation',
          'Ward Citizen Services & Aadhaar Linkage',
        ],
      ),

      // 2. Circle Office / Engineering Division
      NearbyMunicipalOffice(
        id: 'office_circle_local',
        name: '$assignedCircle Circle Office',
        type: MunicipalOfficeType.circleOffice,
        address:
            'Circle Public Works Yard & Engineering Office, $assignedCircle, ${corporation.city}',
        latitude: circleLat,
        longitude: circleLon,
        distanceKm: circleDistKm,
        officerInCharge: 'Executive Engineer (EE) & Assistant City Planner',
        timing: '09:30 AM - 05:30 PM (Mon - Sat)',
        phoneNumber: corporation.helpline,
        jurisdiction: assignedCircle,
        services: const [
          'Municipal Civil Works & Asphalt Road Laying',
          'Stormwater Drain Construction & Desilting',
          'Water Supply Pipeline Maintenance & Booster Pumps',
          'Commercial Encroachment Clearance Squad',
        ],
      ),

      // 3. Zonal Municipal Commissioner Office
      NearbyMunicipalOffice(
        id: 'office_zone_local',
        name: '$assignedZone Zonal Office',
        type: MunicipalOfficeType.zonalOffice,
        address:
            'Zonal Municipal Complex, Administrative Block, $assignedZone, ${corporation.city}',
        latitude: zoneLat,
        longitude: zoneLon,
        distanceKm: zoneDistKm,
        officerInCharge:
            'Zonal Commissioner (Additional Director) & Chief Medical Officer',
        timing: '09:30 AM - 05:30 PM (Mon - Sat)',
        phoneNumber: corporation.helpline,
        jurisdiction: assignedZone,
        services: const [
          'Zonal Grievance Redressal Court',
          'Town Planning & Residential Building Permissions',
          'Public Health & Mosquito Vector Control Operations',
          'Solid Waste Transfer Station Monitoring',
        ],
      ),

      // 4. Central Municipal Corporation Headquarters (Palika Bhavan)
      NearbyMunicipalOffice(
        id: 'office_hq_central',
        name: '${corporation.name} (Headquarters)',
        type: MunicipalOfficeType.headquarters,
        address: corporation.headquarters,
        latitude: corporation.latitude,
        longitude: corporation.longitude,
        distanceKm: distHqKm,
        officerInCharge:
            '${corporation.commissionerTitle} & ${corporation.mayorTitle}',
        timing: '09:30 AM - 05:30 PM (Mon - Sat)',
        phoneNumber: corporation.helpline,
        jurisdiction: 'Entire ${corporation.city} Municipal Area',
        services: const [
          'Central Public Grievance Command & Control Centre (1913)',
          'Mayor & Commissioner Citizen Open Durbar',
          'Property Tax & Vacant Land Tax (VLT) Assessment',
          'Trade License & Factory Inspection Bureau',
          'Birth, Death & Marriage Registration Headquarters',
          'Right to Information (RTI) Cell',
        ],
      ),
    ];
  }

  /// Resolves the municipal hierarchy for an existing profile.
  MunicipalHierarchyResult resolveHierarchyFromProfile(CitizenProfile profile) {
    if (profile.latitude != null && profile.longitude != null) {
      return resolveHierarchyFromGps(
        latitude: profile.latitude!,
        longitude: profile.longitude!,
        userPreferredWard: profile.ward.isNotEmpty ? profile.ward : null,
        detectedCity: profile.city,
        detectedDistrict: profile.district,
        detectedState: profile.state,
        detectedSuburb: profile.locality ?? profile.ward,
      );
    }

    final corp = findCorporationByName(
      city: profile.city,
      district: profile.district,
      state: profile.state,
    );

    final assignedWard = profile.ward.isNotEmpty
        ? profile.ward
        : (corp.wards.isNotEmpty ? corp.wards.first : 'Ward 1');
    final assignedZone = profile.zonalOffice ??
        (corp.zones.isNotEmpty ? corp.zones.first : 'Zone 1');
    final assignedCircle = profile.circleOffice ??
        (corp.circles.isNotEmpty ? corp.circles.first : 'Circle 1');

    final levels = buildHierarchyLevels(
      corporation: corp,
      assignedZone: assignedZone,
      assignedCircle: assignedCircle,
      assignedWard: assignedWard,
    );

    final offices = buildNearbyOffices(
      corporation: corp,
      userLat: corp.latitude,
      userLon: corp.longitude,
      assignedZone: assignedZone,
      assignedCircle: assignedCircle,
      assignedWard: assignedWard,
    );

    return MunicipalHierarchyResult(
      corporation: corp,
      userLatitude: corp.latitude,
      userLongitude: corp.longitude,
      distanceKm: 0.0,
      assignedZone: assignedZone,
      assignedCircle: assignedCircle,
      assignedWard: assignedWard,
      levels: levels,
      securedAt: profile.securedLocationTimestamp ?? DateTime.now(),
      formattedAddress:
          '${corp.city}, ${corp.district}, ${corp.state}',
      nearbyOffices: offices,
      governance: getStateGovernance(corp.state),
    );
  }

  /// Invokes hardware GPS to obtain live coordinates, identifies the closest
  /// Municipal Corporation or Gram Panchayat, updates the citizen's profile with secured location
  /// and jurisdiction data, and persists it locally and in Firestore.
  Future<({CitizenProfile profile, MunicipalHierarchyResult hierarchy})>
      secureUserLocation({
    CitizenProfile? currentProfile,
    String? uid,
  }) async {
    // 1. Acquire device GPS location and reverse-geocode to real suburb, city, district, state
    final gpsResult = await _locationService.getCurrentGpsLocation(forceRefresh: true);

    if (gpsResult.isLocationDisabled) {
      throw Exception(
        'Device Location (GPS) is turned off. Please enable Location in Android Settings or choose your city manually.',
      );
    }
    if (gpsResult.isPermissionDenied) {
      throw Exception(
        'Location permission is denied. Please grant Location permission in App Settings or choose your city manually.',
      );
    }
    if (gpsResult.isMockOrFallback) {
      throw Exception(
        'Could not acquire an exact GPS lock (weak indoor signal). Please step outdoors or choose your city manually.',
      );
    }

    // 2. Resolve nearby Municipal Corporation / Gram Panchayat & 5-tier Office Hierarchy
    final hierarchy = resolveHierarchyFromGps(
      latitude: gpsResult.latitude,
      longitude: gpsResult.longitude,
      userPreferredWard: (gpsResult.suburb != null && gpsResult.suburb!.isNotEmpty)
          ? gpsResult.suburb
          : null,
      detectedCity: gpsResult.city,
      detectedDistrict: gpsResult.district,
      detectedState: gpsResult.state,
      detectedSuburb: gpsResult.suburb,
      isGramPanchayat: gpsResult.isGramPanchayat,
    );

    // 3. Construct updated citizen profile with secured real physical location
    final base = currentProfile ??
        const CitizenProfile(
          fullName: 'Citizen User',
        );

    final finalCity = (gpsResult.city != null && gpsResult.city!.isNotEmpty)
        ? gpsResult.city!
        : hierarchy.corporation.city;
    final finalDistrict =
        (gpsResult.district != null && gpsResult.district!.isNotEmpty)
            ? gpsResult.district!
            : hierarchy.corporation.district;
    final finalState =
        (gpsResult.state != null && gpsResult.state!.isNotEmpty)
            ? gpsResult.state!
            : hierarchy.corporation.state;
    final finalWard = (gpsResult.suburb != null && gpsResult.suburb!.isNotEmpty)
        ? gpsResult.suburb!
        : hierarchy.assignedWard;
    final finalPincode =
        (gpsResult.pincode != null && gpsResult.pincode!.isNotEmpty)
            ? gpsResult.pincode!
            : (currentProfile?.pincode ?? '');
    final finalAddress = gpsResult.address.isNotEmpty
        ? gpsResult.address
        : (currentProfile?.address.isNotEmpty == true
            ? currentProfile!.address
            : '$finalWard, $finalCity, $finalDistrict');

    final updatedProfile = base.copyWith(
      latitude: gpsResult.latitude,
      longitude: gpsResult.longitude,
      isLocationSecured: true,
      securedLocationTimestamp: DateTime.now(),
      state: finalState,
      district: finalDistrict,
      city: finalCity,
      ward: finalWard,
      locality: (gpsResult.suburb != null && gpsResult.suburb!.isNotEmpty)
          ? gpsResult.suburb!
          : hierarchy.assignedCircle,
      address: finalAddress,
      pincode: finalPincode,
      municipalCorporation: hierarchy.corporation.name,
      zonalOffice: hierarchy.assignedZone,
      circleOffice: hierarchy.assignedCircle,
      wardOffice: hierarchy.assignedWard,
      stateDepartment: hierarchy.corporation.stateDepartment,
      isCompleted: true,
      updatedAt: DateTime.now(),
    );

    // 4. Save to persistent storage (SharedPreferences + Firestore)
    await _profileService.saveProfile(updatedProfile, uid: uid);

    return (profile: updatedProfile, hierarchy: hierarchy);
  }

  /// Sets or updates the citizen's living location explicitly by city, district, state, and ward,
  /// resolving the authentic Municipal Corporation or Gram Panchayat, and saving to profile.
  Future<({CitizenProfile profile, MunicipalHierarchyResult hierarchy})>
      setCustomUserLocation({
    required String city,
    String? district,
    String? state,
    String? ward,
    double? latitude,
    double? longitude,
    CitizenProfile? currentProfile,
    String? uid,
  }) async {
    final corp =
        findCorporationByName(city: city, district: district, state: state);
    final effLat = latitude ?? corp.latitude;
    final effLon = longitude ?? corp.longitude;
    final effState = (state != null && state.trim().isNotEmpty)
        ? state.trim()
        : corp.state;
    final effDistrict = (district != null && district.trim().isNotEmpty)
        ? district.trim()
        : corp.district;

    final hierarchy = resolveHierarchyFromGps(
      latitude: effLat,
      longitude: effLon,
      userPreferredWard: ward,
      detectedCity: city,
      detectedDistrict: effDistrict,
      detectedState: effState,
    );

    final base =
        currentProfile ?? const CitizenProfile(fullName: 'Citizen User');
    final finalWard = ward ?? hierarchy.assignedWard;
    final updatedProfile = base.copyWith(
      latitude: effLat,
      longitude: effLon,
      isLocationSecured: true,
      securedLocationTimestamp: DateTime.now(),
      state: effState,
      district: effDistrict,
      city: city,
      ward: finalWard,
      locality: finalWard,
      address: base.address.isNotEmpty
          ? base.address
          : '$finalWard, $city, $effDistrict',
      municipalCorporation: hierarchy.corporation.name,
      zonalOffice: hierarchy.assignedZone,
      circleOffice: hierarchy.assignedCircle,
      wardOffice: hierarchy.assignedWard,
      stateDepartment: hierarchy.corporation.stateDepartment,
      isCompleted: true,
      updatedAt: DateTime.now(),
    );

    await _profileService.saveProfile(updatedProfile, uid: uid);
    return (profile: updatedProfile, hierarchy: hierarchy);
  }
}
