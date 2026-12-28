import 'language_service.dart';

/// Centralized localization dictionary for CivicConnect.
/// Provides native translations for English, Hindi (हिन्दी), Telugu (తెలుగు),
/// Tamil (தமிழ்), Kannada (ಕನ್ನಡ), Marathi (मराठी), and Bengali (বাংলা).
class AppTranslations {
  AppTranslations._();

  static const Map<String, Map<String, String>> _localizedValues = {
    // -------------------------------------------------------------
    // ENGLISH (Default)
    // -------------------------------------------------------------
    'en': {
      // Navigation
      'nav_home': 'Home',
      'nav_report': 'Report',
      'nav_my_reports': 'My Reports',
      'nav_profile': 'Profile',

      // Greetings & App Bar
      'app_name': 'CivicConnect',
      'good_morning': 'Good Morning',
      'good_afternoon': 'Good Afternoon',
      'good_evening': 'Good Evening',
      'citizen': 'Citizen',
      'services_online': 'Services Online',
      'active_zone': 'Ward 142 • Active Municipal Zone',
      'emergency_control': 'Emergency Control Room',
      'citizen_helpline': 'Citizen Helpline',
      'control_room_numbers': 'Municipal Disaster Control Room: 112 / 1913',
      'toll_free_number': 'Municipal Citizen Helpline: 1913 (Toll Free)',

      // Hero Banner
      'geotagged_reporting': 'GEOTAGGED REPORTING',
      'hero_title': 'What would you like to report?',
      'hero_subtitle':
          'Submit civic grievances directly to municipal authorities with tamper-proof GPS location and photos.',
      'report_problem_btn': 'Report a Problem',

      // Smart Tools
      'smart_tools': 'Smart Civic Tools',
      'ai_assistant_title': 'AI Civic Assistant',
      'ai_assistant_desc': 'Auto-triage, polish & chat advisor',
      'facilities_title': 'Nearby Facilities',
      'facilities_desc': 'Ward offices, clinics & depots',

      // Categories
      'explore_categories': 'Explore Categories',
      'view_all': 'View All',
      'cat_roads': 'Road / Pothole',
      'cat_water': 'Water Supply',
      'cat_garbage': 'Street Sanitation',
      'cat_lighting': 'Streetlight',
      'cat_drainage': 'Drainage / Sewage',
      'cat_electricity': 'Electricity / Power',
      'cat_health': 'Public Health',
      'cat_other': 'Other Civic Issue',

      // Filters & Tracking
      'filter_all': 'All Reports',
      'filter_active': 'Active',
      'filter_resolved': 'Resolved',
      'no_complaints_record': 'No complaints on record',
      'no_complaints_record_desc':
          'Sign in to track your submitted grievances, or report a new civic issue in your neighborhood.',

      // Reports & Empty State
      'recent_reports': 'Recent Reports',
      'recent_reports_sub': 'Track your submitted grievances and municipal updates.',
      'no_reports_yet': 'No reports filed yet',
      'no_reports_desc':
          'You have not submitted any complaints yet. When you file a report, live tracking status will appear here once the backend is connected.',
      'report_issue_now': 'Report an Issue',

      // Draft recovery
      'draft_title': 'Unfinished Complaint Draft',
      'draft_local_badge': 'Local Draft',
      'draft_saved_msg': 'Your unfinished grievance draft is saved locally on your device.',
      'draft_discard': 'Discard',
      'draft_resume': 'Resume Draft',
      'discard_dialog_title': 'Discard Unfinished Draft?',
      'discard_dialog_msg':
          'Are you sure you want to discard this complaint draft? All entered text, attached photos, and locations will be permanently removed.',
      'cancel': 'Cancel',

      // Profile Screen
      'citizen_profile': 'Citizen Profile',
      'email_verified': 'Email Verified',
      'email_unverified': 'Email Unverified',
      'verify_email_msg':
          'Verifying your email ensures you receive important municipal status updates on your reports.',
      'send_verification_email': 'Send Verification Email',
      'check_status': 'Check Status',
      'account_details': 'Account Details',
      'citizen_uid': 'Citizen User ID (UID)',
      'registered_email': 'Registered Email',
      'registered_mobile': 'Registered Mobile',
      'not_linked': 'Not linked',
      'link_otp': 'Link (OTP)',
      'member_since': 'Member Since',
      'preferences_support': 'Preferences & Support',
      'language_settings': 'Language Settings',
      'about_civicconnect': 'About CivicConnect',
      'about_civicconnect_desc':
          'CivicConnect is an open digital portal empowering residents to engage with municipal governance and resolve neighborhood civic problems.',
      'sign_out': 'Sign Out',
      'confirm_sign_out': 'Confirm Sign Out',
      'confirm_sign_out_msg':
          'Are you sure you want to end your current CivicConnect citizen session?',

      // Residential & Location Profile
      'residential_profile': 'Residential & Location Profile',
      'street_residential_address': 'Street / Residential Address',
      'municipal_ward': 'Municipal Ward / Locality',
      'postal_pincode': 'Postal Pincode',
      'gps_coordinates': 'GPS Coordinates',
      'not_configured': 'Not configured yet',
      'update': 'Update',

      // Language Screen
      'choose_language': 'Choose your preferred regional language',
      'save_language_btn': 'Save Language Preference',
      'language_updated_to': 'Language preference updated to',

      // Offline
      'offline_banner': 'Offline — Connect to internet to submit or sync complaints',
      'retry': 'Retry',

      // Nearby Facilities Screen
      'facilities_search_hint': 'Search ward office, hospital, water board...',
      'facilities_all': 'All',
      'facilities_quick_helplines': 'Quick Helplines:',
      'facilities_nearest_badge': 'NEAREST TO YOU',
      'facilities_verified_map': 'VERIFIED MAP LOCATION',
      'facilities_directions': 'Directions',
      'facilities_clear_filters': 'Clear filters',
      'facilities_empty_title': 'No matching municipal offices found',
      'facilities_empty_desc': 'Try clearing your search or selecting a different municipal category.',
      'facilities_show_all': 'Show All Nearby Offices',
      'facilities_available_services': 'Available Services',
      'facilities_copy_coordinates': 'Copy Coordinates',
    },

    // -------------------------------------------------------------
    // HINDI (हिन्दी)
    // -------------------------------------------------------------
    'hi': {
      // Navigation
      'nav_home': 'होम',
      'nav_report': 'शिकायत दर्ज करें',
      'nav_my_reports': 'मेरी शिकायतें',
      'nav_profile': 'प्रोफाइल',

      // Greetings & App Bar
      'app_name': 'सिविककनेक्ट',
      'good_morning': 'शुभ प्रभात',
      'good_afternoon': 'शुभ दोपहर',
      'good_evening': 'शुभ संध्या',
      'citizen': 'नागरिक',
      'services_online': 'सेवाएं ऑनलाइन',
      'active_zone': 'वार्ड 142 • सक्रिय नगर निगम क्षेत्र',
      'emergency_control': 'आपातकालीन नियंत्रण कक्ष',
      'citizen_helpline': 'नागरिक हेल्पलाइन',
      'control_room_numbers': 'नगर निगम आपदा नियंत्रण कक्ष: 112 / 1913',
      'toll_free_number': 'नागरिक हेल्पलाइन: 1913 (टोल फ्री)',

      // Hero Banner
      'geotagged_reporting': 'जियोटैग रिपोर्टिंग',
      'hero_title': 'आप क्या शिकायत दर्ज करना चाहते हैं?',
      'hero_subtitle':
          'जीपीएस स्थान और तस्वीरों के साथ सीधे नगर निगम अधिकारियों को अपनी नागरिक शिकायतें भेजें।',
      'report_problem_btn': 'समस्या की रिपोर्ट करें',

      // Smart Tools
      'smart_tools': 'स्मार्ट नागरिक सुविधाएं',
      'ai_assistant_title': 'एआई नागरिक सहायक',
      'ai_assistant_desc': 'स्वतः वर्गीकरण व चैट सलाहकार',
      'facilities_title': 'निकटतम नागरिक सुविधाएं',
      'facilities_desc': 'वार्ड कार्यालय, क्लीनिक और डिपो',

      // Categories
      'explore_categories': 'श्रेणियां देखें',
      'view_all': 'सभी देखें',
      'cat_roads': 'सड़क / गड्ढा',
      'cat_water': 'पानी की आपूर्ति',
      'cat_garbage': 'कचरा / सफाई',
      'cat_lighting': 'स्ट्रीट लाइट',
      'cat_drainage': 'नाली / सीवेज',
      'cat_electricity': 'बिजली आपूर्ति',
      'cat_health': 'सार्वजनिक स्वास्थ्य',
      'cat_other': 'अन्य नागरिक समस्या',

      // Filters & Tracking
      'filter_all': 'सभी शिकायतें',
      'filter_active': 'सक्रिय',
      'filter_resolved': 'समाधानित',
      'no_complaints_record': 'रिकॉर्ड में कोई शिकायत नहीं',
      'no_complaints_record_desc':
          'अपनी शिकायतों को ट्रैक करने या नई शिकायत दर्ज करने के लिए साइन इन करें।',

      // Reports & Empty State
      'recent_reports': 'हाल की शिकायतें',
      'recent_reports_sub': 'अपनी दर्ज शिकायतों और नगर निगम अपडेट को ट्रैक करें।',
      'no_reports_yet': 'अभी तक कोई शिकायत दर्ज नहीं',
      'no_reports_desc':
          'आपने अभी तक कोई शिकायत दर्ज नहीं की है। जब आप रिपोर्ट करेंगे, स्थिति यहां दिखाई देगी।',
      'report_issue_now': 'अभी शिकायत दर्ज करें',

      // Draft recovery
      'draft_title': 'अधूरी शिकायत ड्राफ्ट',
      'draft_local_badge': 'लोकल ड्राफ्ट',
      'draft_saved_msg': 'आपकी अधूरी शिकायत ड्राफ्ट डिवाइस पर सुरक्षित है।',
      'draft_discard': 'हटाएं',
      'draft_resume': 'ड्राफ्ट जारी रखें',
      'discard_dialog_title': 'अधूरी ड्राफ्ट हटाएं?',
      'discard_dialog_msg':
          'क्या आप वाकई इस शिकायत ड्राफ्ट को हटाना चाहते हैं? सभी विवरण हटा दिए जाएंगे।',
      'cancel': 'रद्द करें',

      // Profile Screen
      'citizen_profile': 'नागरिक प्रोफाइल',
      'email_verified': 'ईमेल सत्यापित है',
      'email_unverified': 'ईमेल असत्यापित है',
      'verify_email_msg': 'ईमेल सत्यापित करने से आपको समय पर नगर निगम अपडेट मिलते रहेंगे।',
      'send_verification_email': 'सत्यापन ईमेल भेजें',
      'check_status': 'स्थिति जांचें',
      'account_details': 'खाता विवरण',
      'citizen_uid': 'नागरिक यूजर आईडी (UID)',
      'registered_email': 'पंजीकृत ईमेल',
      'registered_mobile': 'पंजीकृत मोबाइल',
      'not_linked': 'लिंक नहीं है',
      'link_otp': 'लिंक करें (OTP)',
      'member_since': 'सदस्यता तिथि',
      'preferences_support': 'प्राथमिकताएं एवं सहायता',
      'language_settings': 'भाषा सेटिंग्स',
      'about_civicconnect': 'सिविककनेक्ट के बारे में',
      'about_civicconnect_desc':
          'सिविककनेक्ट नागरिकों को नगर निगम प्रशासन से जोड़ने और समस्याओं का समाधान करने का डिजिटल मंच है।',
      'sign_out': 'साइन आउट',
      'confirm_sign_out': 'साइन आउट की पुष्टि करें',
      'confirm_sign_out_msg': 'क्या आप अपने वर्तमान सत्र को समाप्त करना चाहते हैं?',

      // Residential & Location Profile
      'residential_profile': 'आवासीय एवं स्थान प्रोफाइल',
      'street_residential_address': 'गली / मकान का पता',
      'municipal_ward': 'नगर निगम वार्ड / क्षेत्र',
      'postal_pincode': 'पिनकोड',
      'gps_coordinates': 'जीपीएस निर्देशांक',
      'not_configured': 'अभी दर्ज नहीं है',
      'update': 'अपडेट करें',

      // Language Screen
      'choose_language': 'अपनी पसंदीदा क्षेत्रीय भाषा चुनें',
      'save_language_btn': 'भाषा प्राथमिकता सहेजें',
      'language_updated_to': 'भाषा बदलकर कर दी गई है:',

      // Offline
      'offline_banner': 'ऑफ़लाइन — शिकायत दर्ज करने या सिंक करने के लिए इंटरनेट से जुड़ें',
      'retry': 'पुनः प्रयास करें',

      // Nearby Facilities Screen
      'facilities_search_hint': 'वार्ड कार्यालय, अस्पताल, जल बोर्ड खोजें...',
      'facilities_all': 'सभी',
      'facilities_quick_helplines': 'त्वरित हेल्पलाइन:',
      'facilities_nearest_badge': 'सबसे नजदीकी',
      'facilities_verified_map': 'सत्यापित मानचित्र स्थान',
      'facilities_directions': 'दिशा-निर्देश',
      'facilities_clear_filters': 'फ़िल्टर हटाएं',
      'facilities_empty_title': 'कोई संबंधित नगर निगम कार्यालय नहीं मिला',
      'facilities_empty_desc': 'अपनी खोज साफ़ करें या कोई अन्य श्रेणी चुनें।',
      'facilities_show_all': 'सभी नज़दीकी कार्यालय दिखाएं',
      'facilities_available_services': 'उपलब्ध सेवाएं',
      'facilities_copy_coordinates': 'निर्देशांक कॉपी करें',
    },

    // -------------------------------------------------------------
    // TELUGU (తెలుగు)
    // -------------------------------------------------------------
    'te': {
      // Navigation
      'nav_home': 'హోమ్',
      'nav_report': 'ఫిర్యాదు చేయండి',
      'nav_my_reports': 'నా ఫిర్యాదులు',
      'nav_profile': 'ప్రొఫైల్',

      // Greetings & App Bar
      'app_name': 'సివిక్‌కనెక్ట్',
      'good_morning': 'శుభోదయం',
      'good_afternoon': 'శుభ మధ్యాహ్నం',
      'good_evening': 'శుభ సాయంత్రం',
      'citizen': 'పౌరుడు',
      'services_online': 'సేవలు ఆన్‌లైన్',
      'active_zone': 'వార్డ్ 142 • క్రియాశీల మునిసిపల్ జోన్',
      'emergency_control': 'అత్యవసర నియంత్రణ విభాగం',
      'citizen_helpline': 'పౌర సహాయ కేంద్రం',
      'control_room_numbers': 'మున్సిపల్ విపత్తు నియంత్రణ విభాగం: 112 / 1913',
      'toll_free_number': 'పౌర సహాయ కేంద్రం: 1913 (టోల్ ఫ్రీ)',

      // Hero Banner
      'geotagged_reporting': 'జియోట్యాగ్డ్ రిపోర్టింగ్',
      'hero_title': 'మీరు దేనిపై ఫిర్యాదు చేయాలనుకుంటున్నారు?',
      'hero_subtitle':
          'జీపీఎస్ లొకేషన్ మరియు ఫోటోలతో నేరుగా మున్సిపల్ అధికారులకు మీ సమస్యలను తెలియజేయండి.',
      'report_problem_btn': 'సమస్యను నివేదించండి',

      // Smart Tools
      'smart_tools': 'స్మార్ట్ సివిక్ సాధనాలు',
      'ai_assistant_title': 'ఏఐ సివిక్ అసిస్టెంట్',
      'ai_assistant_desc': 'స్వయంచాలక వర్గీకరణ & చాట్ సలహాదారు',
      'facilities_title': 'సమీప సౌకర్యాలు',
      'facilities_desc': 'వార్డు కార్యాలయాలు, క్లినిక్‌లు & డిపోలు',

      // Categories
      'explore_categories': 'వర్గాలను చూడండి',
      'view_all': 'అన్నీ చూడండి',
      'cat_roads': 'రహదారి / గుంతలు',
      'cat_water': 'తాగునీటి సరఫరా',
      'cat_garbage': 'చెత్త / పారిశుధ్యం',
      'cat_lighting': 'వీధి దీపాలు',
      'cat_drainage': 'డ్రైనేజీ / మురుగునీరు',
      'cat_electricity': 'విద్యుత్ సరఫరా',
      'cat_health': 'ప్రజా ఆరోగ్యం',
      'cat_other': 'ఇతర పౌర సమస్య',

      // Filters & Tracking
      'filter_all': 'అన్ని ఫిర్యాదులు',
      'filter_active': 'యాక్టివ్',
      'filter_resolved': 'పరిష్కరించబడింది',
      'no_complaints_record': 'ఎలాంటి ఫిర్యాదులు లేవు',
      'no_complaints_record_desc':
          'మీ ఫిర్యాదులను ట్రాక్ చేయడానికి లేదా కొత్త సమస్యను నివేదించడానికి సైన్ ఇన్ చేయండి.',

      // Reports & Empty State
      'recent_reports': 'ఇటీవలి ఫిర్యాదులు',
      'recent_reports_sub': 'మీరు సమర్పించిన ఫిర్యాదులు మరియు స్థితిగతులను ట్రాక్ చేయండి.',
      'no_reports_yet': 'ఇంకా ఎలాంటి ఫిర్యాదులు లేవు',
      'no_reports_desc':
          'మీరు ఇంకా ఎలాంటి ఫిర్యాదులు నమోదు చేయలేదు. ఫిర్యాదు చేసిన తర్వాత ఇక్కడ కనిపిస్తుంది.',
      'report_issue_now': 'ఇప్పుడే సమస్యను నమోదు చేయండి',

      // Draft recovery
      'draft_title': 'అసంపూర్తి ఫిర్యాదు డ్రాఫ్ట్',
      'draft_local_badge': 'లోకల్ డ్రాఫ్ట్',
      'draft_saved_msg': 'మీ అసంపూర్తి ఫిర్యాదు మీ పరికరంలో భద్రపరచబడింది.',
      'draft_discard': 'తొలగించండి',
      'draft_resume': 'కొనసాగించండి',
      'discard_dialog_title': 'డ్రాఫ్ట్ తొలగించాలా?',
      'discard_dialog_msg':
          'మీరు నిజంగా ఈ ఫిర్యాదు డ్రాఫ్ట్‌ను తొలగించాలనుకుంటున్నారా? నమోదు చేసిన వివరాలు తొలగించబడతాయి.',
      'cancel': 'రద్దు చేయండి',

      // Profile Screen
      'citizen_profile': 'పౌరుడి ప్రొఫైల్',
      'email_verified': 'ఇమెయిల్ ధృవీకరించబడింది',
      'email_unverified': 'ఇమెయిల్ ధృవీకరించబడలేదు',
      'verify_email_msg':
          'ఇమెయిల్ ధృవీకరించడం ద్వారా మీకు ముఖ్యమైన మున్సిపల్ సమాచారం అందుతుంది.',
      'send_verification_email': 'ధృవీకరణ ఇమెయిల్ పంపండి',
      'check_status': 'స్థితిని తనిఖీ చేయండి',
      'account_details': 'ఖాతా వివరాలు',
      'citizen_uid': 'సిటిజెన్ యూజర్ ఐడి (UID)',
      'registered_email': 'నమోదైన ఇమెయిల్',
      'registered_mobile': 'నమోదైన మొబైల్ నంబర్',
      'not_linked': 'లింక్ చేయబడలేదు',
      'link_otp': 'లింక్ చేయండి (OTP)',
      'member_since': 'చేరిన తేదీ',
      'preferences_support': 'ప్రాధాన్యతలు & మద్దతు',
      'language_settings': 'భాష అమరికలు',
      'about_civicconnect': 'సివిక్‌కనెక్ట్ గురించి',
      'about_civicconnect_desc':
          'సివిక్‌కనెక్ట్ అనేది పౌరులను మునిసిపల్ పాలనతో అనుసంధానించే డిజిటల్ పోర్టల్.',
      'sign_out': 'లాగ్ అవుట్',
      'confirm_sign_out': 'లాగ్ అవుట్ నిర్ధారించండి',
      'confirm_sign_out_msg': 'మీరు నిజంగా ప్రస్తుత సెషన్‌ను ముగించాలనుకుంటున్నారా?',

      // Residential & Location Profile
      'residential_profile': 'నివాస & స్థాన ప్రొఫైల్',
      'street_residential_address': 'వీధి / నివాస చిరునామా',
      'municipal_ward': 'మున్సిపల్ వార్డ్ / ప్రాంతం',
      'postal_pincode': 'పిన్‌కోడ్',
      'gps_coordinates': 'జీపీఎస్ కోఆర్డినేట్స్',
      'not_configured': 'ఇంకా నమోదు కాలేదు',
      'update': 'అప్‌డేట్ చేయండి',

      // Language Screen
      'choose_language': 'మీకు నచ్చిన ప్రాంతీయ భాషను ఎంచుకోండి',
      'save_language_btn': 'భాష ప్రాధాన్యతను సేవ్ చేయండి',
      'language_updated_to': 'భాష దీనికి మార్చబడింది:',

      // Offline
      'offline_banner': 'ఆఫ్‌లైన్ — ఫిర్యాదులు సమర్పించడానికి ఇంటర్నెట్‌కి కనెక్ట్ అవ్వండి',
      'retry': 'మళ్ళీ ప్రయత్నించండి',

      // Nearby Facilities Screen
      'facilities_search_hint': 'వార్డు కార్యాలయం, ఆసుపత్రి, వాటర్ బోర్డ్ వెతకండి...',
      'facilities_all': 'అన్నీ',
      'facilities_quick_helplines': 'త్వరిత హెల్ప్‌లైన్లు:',
      'facilities_nearest_badge': 'మీకు అత్యంత సమీపంలో',
      'facilities_verified_map': 'ధృవీకరించిన మ్యాప్ స్థానం',
      'facilities_directions': 'దిశలు',
      'facilities_clear_filters': 'ఫిల్టర్‌లను క్లియర్ చేయండి',
      'facilities_empty_title': 'సరిపోయే మున్సిపల్ కార్యాలయాలు కనుగొనబడలేదు',
      'facilities_empty_desc': 'మీ శోధనను క్లియర్ చేసి లేదా వేరే వర్గాన్ని ఎంచుకోండి.',
      'facilities_show_all': 'సమీపంలోని అన్ని కార్యాలయాలను చూపండి',
      'facilities_available_services': 'అందుబాటులో ఉన్న సేవలు',
      'facilities_copy_coordinates': 'కోఆర్డినేట్‌లను కాపీ చేయండి',
    },

    // -------------------------------------------------------------
    // TAMIL (தமிழ்)
    // -------------------------------------------------------------
    'ta': {
      // Navigation
      'nav_home': 'முகப்பு',
      'nav_report': 'புகார் செய்க',
      'nav_my_reports': 'என் புகார்கள்',
      'nav_profile': 'சுயவிவரம்',

      // Greetings & App Bar
      'app_name': 'சிவிக் கனெக்ட்',
      'good_morning': 'காலை வணக்கம்',
      'good_afternoon': 'மதிய வணக்கம்',
      'good_evening': 'மாலை வணக்கம்',
      'citizen': 'குடிமகன்',
      'services_online': 'சேவைகள் நேரலை',
      'active_zone': 'வார்டு 142 • நகராட்சி மண்டலம்',
      'emergency_control': 'அவசர கட்டுப்பாட்டு அறை',
      'citizen_helpline': 'குடிமக்கள் உதவி எண்',
      'control_room_numbers': 'நகராட்சி கட்டுப்பாட்டு அறை: 112 / 1913',
      'toll_free_number': 'உதவி எண்: 1913 (கட்டணமில்லா எண்)',

      // Hero Banner
      'geotagged_reporting': 'புவிக்குறியிடப்பட்ட புகார்',
      'hero_title': 'எந்த பிரச்சனையை நீங்கள் புகாரளிக்க விரும்புகிறீர்கள்?',
      'hero_subtitle':
          'ஜிபிஎஸ் இருப்பிடம் மற்றும் புகைப்படங்களுடன் நகராட்சி அதிகாரிகளுக்கு நேரடியாக புகார்களை அனுப்பவும்.',
      'report_problem_btn': 'பிரச்சனையை புகாரளிக்கவும்',

      // Smart Tools
      'smart_tools': 'ஸ்மார்ட் நகராட்சி கருவிகள்',
      'ai_assistant_title': 'ஏஐ சிட்டிசன் உதவியாளர்',
      'ai_assistant_desc': 'தானியங்கி உதவி & சாட் வழிகாட்டி',
      'facilities_title': 'அருகிலுள்ள வசதிகள்',
      'facilities_desc': 'வார்டு அலுவலகங்கள், மருத்துவமனைகள்',

      // Categories
      'explore_categories': 'பிரிவுகளைப் பார்க்கவும்',
      'view_all': 'அனைத்தும் பார்க்க',
      'cat_roads': 'சாலை / குழி',
      'cat_water': 'குடிநீர் விநியோகம்',
      'cat_garbage': 'குப்பை / கழிவு',
      'cat_lighting': 'தெரு விளக்கு',
      'cat_drainage': 'வடிகால் / கழிவுநீர்',
      'cat_electricity': 'மின்சார விநியோகம்',
      'cat_health': 'பொது சுகாதாரம்',
      'cat_other': 'பிற நகராட்சி பிரச்சனை',

      // Filters & Tracking
      'filter_all': 'அனைத்து புகார்கள்',
      'filter_active': 'செயலில்',
      'filter_resolved': 'தீர்க்கப்பட்டது',
      'no_complaints_record': 'புகார்கள் எதுவும் இல்லை',
      'no_complaints_record_desc':
          'புகார்களை கண்காணிக்க அல்லது புதிய புகாரை தெரிவிக்க உள்நுழையவும்.',

      // Reports & Empty State
      'recent_reports': 'சமீபத்திய புகார்கள்',
      'recent_reports_sub': 'உங்கள் புகார்கள் மற்றும் நகராட்சி நிலவரங்களைக் கண்காணிக்கவும்.',
      'no_reports_yet': 'இன்னும் புகார்கள் எதுவும் இல்லை',
      'no_reports_desc':
          'நீங்கள் இன்னும் எந்த புகாரையும் சமர்ப்பிக்கவில்லை. புகார் செய்த பிறகு இங்கு நிலவரம் காட்டப்படும்.',
      'report_issue_now': 'இப்போதே புகார் செய்க',

      // Draft recovery
      'draft_title': 'முடிக்கப்படாத புகார் வரைவு',
      'draft_local_badge': 'உள்ளூர் வரைவு',
      'draft_saved_msg': 'உங்கள் முடிக்கப்படாத புகார் சாதனத்தில் சேமிக்கப்பட்டுள்ளது.',
      'draft_discard': 'நீக்குக',
      'draft_resume': 'தொடரவும்',
      'discard_dialog_title': 'வரைவை நீக்கவா?',
      'discard_dialog_msg':
          'இந்த புகார் வரைவை நீக்க விரும்புகிறீர்களா? உள்ளிட்ட விவரங்கள் அழிக்கப்படும்.',
      'cancel': 'ரத்து',

      // Profile Screen
      'citizen_profile': 'குடிமக்கள் விவரக்குறிப்பு',
      'email_verified': 'மின்னஞ்சல் சரிபார்க்கப்பட்டது',
      'email_unverified': 'மின்னஞ்சல் சரிபார்க்கப்படவில்லை',
      'verify_email_msg':
          'மின்னஞ்சலைச் சரிபார்ப்பதன் மூலம் முக்கிய நகராட்சி அறிவிப்புகளைப் பெறலாம்.',
      'send_verification_email': 'சரிபார்ப்பு மின்னஞ்சல் அனுப்பு',
      'check_status': 'நிலையை சரிபார்க்கவும்',
      'account_details': 'கணக்கு விவரங்கள்',
      'citizen_uid': 'பயனர் ஐடி (UID)',
      'registered_email': 'பதிவுசெய்யப்பட்ட மின்னஞ்சல்',
      'registered_mobile': 'பதிவுசெய்யப்பட்ட மொபைல்',
      'not_linked': 'இணைக்கப்படவில்லை',
      'link_otp': 'இணைக்கவும் (OTP)',
      'member_since': 'உறுப்பினர் காலம்',
      'preferences_support': 'விருப்பத்தேர்வுகள் & உதவி',
      'language_settings': 'மொழி அமைப்புகள்',
      'about_civicconnect': 'சிவிக் கனெக்ட் பற்றி',
      'about_civicconnect_desc':
          'சிவிக் கனெக்ட் என்பது பொதுமக்களின் குறைகளைத் தீர்க்க உதவும் நகராட்சி இணைய தளமாகும்.',
      'sign_out': 'வெளியேறு',
      'confirm_sign_out': 'வெளியேறுவதை உறுதிப்படுத்தவும்',
      'confirm_sign_out_msg': 'நீங்கள் அமர்வை முடிக்க விரும்புகிறீர்களா?',

      // Residential & Location Profile
      'residential_profile': 'குடியிருப்பு & இருப்பிட விவரம்',
      'street_residential_address': 'தெரு / குடியிருப்பு முகவரி',
      'municipal_ward': 'நகராட்சி வார்டு / பகுதி',
      'postal_pincode': 'அஞ்சல் குறியீட்டு எண்',
      'gps_coordinates': 'ஜிபிஎஸ் ஆயத்தொலைவுகள்',
      'not_configured': 'இன்னும் பதிவு செய்யப்படவில்லை',
      'update': 'புதுப்பிக்கவும்',

      // Language Screen
      'choose_language': 'உங்கள் விருப்பமான பிராந்திய மொழியைத் தேர்ந்தெடுக்கவும்',
      'save_language_btn': 'மொழி விருப்பத்தைச் சேமிக்கவும்',
      'language_updated_to': 'மொழி மாற்றப்பட்டது:',

      // Offline
      'offline_banner': 'ஆஃப்லைன் — புகார்களை அனுப்ப இணையத்துடன் இணையவும்',
      'retry': 'மீண்டும் முயற்சி செய்க',

      // Nearby Facilities Screen
      'facilities_search_hint': 'வார்டு அலுவலகம், மருத்துவமனை, குடிநீர் வாரியம் தேடுங்கள்...',
      'facilities_all': 'அனைத்தும்',
      'facilities_quick_helplines': 'உடனடி உதவி எண்கள்:',
      'facilities_nearest_badge': 'உங்களுக்கு அருகில்',
      'facilities_verified_map': 'சரிபார்க்கப்பட்ட வரைபட இடம்',
      'facilities_directions': 'வழிகாட்டுதல்',
      'facilities_clear_filters': 'வடிகட்டிகளை நீக்கு',
      'facilities_empty_title': 'பொருந்தும் நகராட்சி அலுவலகங்கள் இல்லை',
      'facilities_empty_desc': 'தேடலை அழிக்கவும் அல்லது வேறு வகையைத் தேர்ந்தெடுக்கவும்.',
      'facilities_show_all': 'அருகிலுள்ள அனைத்து அலுவலகங்களையும் காட்டு',
      'facilities_available_services': 'கிடைக்கும் சேவைகள்',
      'facilities_copy_coordinates': 'ஆயத்தொலைவுகளை நகலெடு',
    },

    // -------------------------------------------------------------
    // KANNADA (ಕನ್ನಡ)
    // -------------------------------------------------------------
    'kn': {
      // Navigation
      'nav_home': 'ಮುಖಪುಟ',
      'nav_report': 'ದೂರು ನೀಡಿ',
      'nav_my_reports': 'ನನ್ನ ದೂರುಗಳು',
      'nav_profile': 'ಪ್ರೊಫೈಲ್',

      // Greetings & App Bar
      'app_name': 'ಸಿವಿಕ್ ಕನೆಕ್ಟ್',
      'good_morning': 'ಶುಭೋದಯ',
      'good_afternoon': 'ಶುಭ ಮಧ್ಯಾಹ್ನ',
      'good_evening': 'ಶುಭ ಸಂಜೆ',
      'citizen': 'ನಾಗರಿಕ',
      'services_online': 'ಸೇವೆಗಳು ಆನ್‌ಲೈನ್',
      'active_zone': 'ವಾರ್ಡ್ 142 • ಸಕ್ರಿಯ ಪಾಲಿಕೆ ವಲಯ',
      'emergency_control': 'ತುರ್ತು ನಿಯಂತ್ರಣ ಕೊಠಡಿ',
      'citizen_helpline': 'ನಾಗರಿಕ ಸಹಾಯವಾಣಿ',
      'control_room_numbers': 'ಪಾಲಿಕೆ ವಿಪತ್ತು ನಿಯಂತ್ರಣ ಕೊಠಡಿ: 112 / 1913',
      'toll_free_number': 'ಸಹಾಯವಾಣಿ: 1913 (ಶುಲ್ಕರಹಿತ)',

      // Hero Banner
      'geotagged_reporting': 'ಜಿಯೋಟ್ಯಾಗ್ ವರದಿ',
      'hero_title': 'ನೀವು ಯಾವುದರ ಬಗ್ಗೆ ದೂರು ನೀಡಲು ಬಯಸುತ್ತೀರಿ?',
      'hero_subtitle':
          'ಜಿಪಿಎಸ್ ಸ್ಥಳ ಮತ್ತು ಫೋಟೋಗಳೊಂದಿಗೆ ನಿಮ್ಮ ದೂರುಗಳನ್ನು ನೇರವಾಗಿ ಪಾಲಿಕೆ ಅಧಿಕಾರಿಗಳಿಗೆ ಕಳುಹಿಸಿ.',
      'report_problem_btn': 'ಸಮಸ್ಯೆಯನ್ನು ವರದಿ ಮಾಡಿ',

      // Smart Tools
      'smart_tools': 'ಸ್ಮಾರ್ಟ್ ನಾಗರಿಕ ಸೌಲಭ್ಯಗಳು',
      'ai_assistant_title': 'ಎಐ ನಾಗರಿಕ ಸಹಾಯಕ',
      'ai_assistant_desc': 'ಸ್ವಯಂಚಾಲಿತ ವರ್ಗೀಕರಣ ಮತ್ತು ಚಾಟ್ ಸಲಹೆಗಾರ',
      'facilities_title': 'ಹತ್ತಿರದ ಸೌಲಭ್ಯಗಳು',
      'facilities_desc': 'ವಾರ್ಡ್ ಕಚೇರಿಗಳು, ಚಿಕಿತ್ಸಾಲಯಗಳು',

      // Categories
      'explore_categories': 'ವರ್ಗಗಳನ್ನು ಅನ್ವೇಷಿಸಿ',
      'view_all': 'ಎಲ್ಲವನ್ನೂ ವೀಕ್ಷಿಸಿ',
      'cat_roads': 'ರಸ್ತೆ / ಗುಂಡಿ',
      'cat_water': 'ನೀರು ಸರಬರಾಜು',
      'cat_garbage': 'ಕಸ / ತ್ಯಾಜ್ಯ',
      'cat_lighting': 'ಬೀದಿ ದೀಪ',
      'cat_drainage': 'ಚರಂಡಿ / ಒಳಚರಂಡಿ',
      'cat_electricity': 'ವಿದ್ಯುತ್ ಸರಬರಾಜು',
      'cat_health': 'ಸಾರ್ವಜನಿಕ ಆರೋಗ್ಯ',
      'cat_other': 'ಇತರ ನಾಗರಿಕ ಸಮಸ್ಯೆ',

      // Filters & Tracking
      'filter_all': 'ಎಲ್ಲಾ ದೂರುಗಳು',
      'filter_active': 'ಸಕ್ರಿಯ',
      'filter_resolved': 'ಪರಿಹರಿಸಲಾಗಿದೆ',
      'no_complaints_record': 'ಯಾವುದೇ ದೂರುಗಳಿಲ್ಲ',
      'no_complaints_record_desc':
          'ನಿಮ್ಮ ದೂರುಗಳನ್ನು ಟ್ರ್ಯಾಕ್ ಮಾಡಲು ಅಥವಾ ಹೊಸ ಸಮಸ್ಯೆಯನ್ನು ವರದಿ ಮಾಡಲು ಸೈನ್ ಇನ್ ಮಾಡಿ.',

      // Reports & Empty State
      'recent_reports': 'ಇತ್ತೀಚಿನ ದೂರುಗಳು',
      'recent_reports_sub': 'ನಿಮ್ಮ ದೂರುಗಳು ಮತ್ತು ಪಾಲಿಕೆಯ ಸ್ಥಿತಿ ನವೀಕರಣಗಳನ್ನು ಟ್ರ್ಯಾಕ್ ಮಾಡಿ.',
      'no_reports_yet': 'ಇನ್ನೂ ಯಾವುದೇ ದೂರುಗಳಿಲ್ಲ',
      'no_reports_desc':
          'ನೀವು ಇನ್ನೂ ಯಾವುದೇ ದೂರು ಸಲ್ಲಿಸಿಲ್ಲ. ನೀವು ದೂರು ದಾಖಲಿಸಿದ ನಂತರ ಸ್ಥಿತಿ ಇಲ್ಲಿ ಕಾಣಿಸುತ್ತದೆ.',
      'report_issue_now': 'ಈಗಲೇ ದೂರು ದಾಖಲಿಸಿ',

      // Draft recovery
      'draft_title': 'ಅಪೂರ್ಣ ದೂರು ಡ್ರಾಫ್ಟ್',
      'draft_local_badge': 'ಸ್ಥಳೀಯ ಡ್ರಾಫ್ಟ್',
      'draft_saved_msg': 'ನಿಮ್ಮ ಅಪೂರ್ಣ ದೂರು ಸಾಧನದಲ್ಲಿ ಸುರಕ್ಷಿತವಾಗಿದೆ.',
      'draft_discard': 'ತೆಗೆದುಹಾಕಿ',
      'draft_resume': 'ಮುಂದುವರಿಸಿ',
      'discard_dialog_title': 'ಡ್ರಾಫ್ಟ್ ತೆಗೆದುಹಾಕಬೇಕೆ?',
      'discard_dialog_msg':
          'ನೀವು ನಿಜವಾಗಿಯೂ ಈ ಡ್ರಾಫ್ಟ್ ಅನ್ನು ತೆಗೆದುಹಾಕಲು ಬಯಸುವಿರಾ? ಎಲ್ಲಾ ವಿವರಗಳು ಅಳಿಸಲ್ಪಡುತ್ತವೆ.',
      'cancel': 'ರದ್ದುಮಾಡಿ',

      // Profile Screen
      'citizen_profile': 'ನಾಗರಿಕ ಪ್ರೊಫೈಲ್',
      'email_verified': 'ಇಮೇಲ್ ಪರಿಶೀಲಿಸಲಾಗಿದೆ',
      'email_unverified': 'ಇಮೇಲ್ ಪರಿಶೀಲಿಸಲಾಗಿಲ್ಲ',
      'verify_email_msg':
          'ಇಮೇಲ್ ಪರಿಶೀಲಿಸುವುದರಿಂದ ನಿಮಗೆ ಪ್ರಮುಖ ಪಾಲಿಕೆಯ ಅಪ್‌ಡೇಟ್‌ಗಳು ಸಿಗುತ್ತವೆ.',
      'send_verification_email': 'ಪರಿಶೀಲನಾ ಇಮೇಲ್ ಕಳುಹಿಸಿ',
      'check_status': 'ಸ್ಥಿತಿ ಪರಿಶೀಲಿಸಿ',
      'account_details': 'ಖಾತೆ ವಿವರಗಳು',
      'citizen_uid': 'ಬಳಕೆದಾರ ಐಡಿ (UID)',
      'registered_email': 'ನೋಂದಾಯಿತ ಇಮೇಲ್',
      'registered_mobile': 'ನೋಂದಾಯಿತ ಮೊಬೈಲ್',
      'not_linked': 'ಲಿಂಕ್ ಮಾಡಲಾಗಿಲ್ಲ',
      'link_otp': 'ಲಿಂಕ್ ಮಾಡಿ (OTP)',
      'member_since': 'ಸದಸ್ಯತ್ವ ದಿನಾಂಕ',
      'preferences_support': 'ಆದ್ಯತೆಗಳು & ಬೆಂಬಲ',
      'language_settings': 'ಭಾಷಾ ಸೆಟ್ಟಿಂಗ್‌ಗಳು',
      'about_civicconnect': 'ಸಿವಿಕ್ ಕನೆಕ್ಟ್ ಬಗ್ಗೆ',
      'about_civicconnect_desc':
          'ಸಿವಿಕ್ ಕನೆಕ್ಟ್ ನಾಗರಿಕರ ಸಮಸ್ಯೆಗಳನ್ನು ಪರಿಹರಿಸಲು ಪಾಲಿಕೆಯೊಂದಿಗೆ ಸಂಪರ್ಕಿಸುವ ಡಿಜಿಟಲ್ ವೇದಿಕೆಯಾಗಿದೆ.',
      'sign_out': 'ಸೈನ್ ಔಟ್',
      'confirm_sign_out': 'ಸೈನ್ ಔಟ್ ಖಚಿತಪಡಿಸಿ',
      'confirm_sign_out_msg': 'ನಿಮ್ಮ ಪ್ರಸ್ತುತ ಸೆಶನ್ ಅನ್ನು ಕೊನೆಗೊಳಿಸಲು ನೀವು ಬಯಸುವಿರಾ?',

      // Residential & Location Profile
      'residential_profile': 'ವಸತಿ & ಸ್ಥಳ ಪ್ರೊಫೈಲ್',
      'street_residential_address': 'ರಸ್ತೆ / ವಸತಿ ವಿಳಾಸ',
      'municipal_ward': 'ಪಾಲಿಕೆ ವಾರ್ಡ್ / ಪ್ರದೇಶ',
      'postal_pincode': 'ಪಿನ್‌ಕೋಡ್',
      'gps_coordinates': 'ಜಿಪಿಎಸ್ ನಿರ್ದೇಶಾಂಕಗಳು',
      'not_configured': 'ಇನ್ನೂ ಕಾನ್ಫಿಗರ್ ಮಾಡಲಾಗಿಲ್ಲ',
      'update': 'ಅಪ್‌ಡೇಟ್ ಮಾಡಿ',

      // Language Screen
      'choose_language': 'ನಿಮ್ಮ ಆದ್ಯತೆಯ ಪ್ರಾದೇಶಿಕ ಭಾಷೆಯನ್ನು ಆಯ್ಕೆಮಾಡಿ',
      'save_language_btn': 'ಭಾಷಾ ಆದ್ಯತೆಯನ್ನು ಉಳಿಸಿ',
      'language_updated_to': 'ಭಾಷೆಯನ್ನು ಇದಕ್ಕೆ ಬದಲಾಯಿಸಲಾಗಿದೆ:',

      // Offline
      'offline_banner': 'ಆಫ್‌ಲೈನ್ — ದೂರು ಸಲ್ಲಿಸಲು ಇಂಟರ್ನೆಟ್‌ಗೆ ಸಂಪರ್ಕಪಡಿಸಿ',
      'retry': 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ',

      // Nearby Facilities Screen
      'facilities_search_hint': 'ವಾರ್ಡ್ ಕಚೇರಿ, ಆಸ್ಪತ್ರೆ, ಜಲ ಮಂಡಳಿ ಹುಡುಕಿ...',
      'facilities_all': 'ಎಲ್ಲಾ',
      'facilities_quick_helplines': 'ತ್ವರಿತ ಸಹಾಯವಾಣಿ:',
      'facilities_nearest_badge': 'ನಿಮಗೆ ಅತ್ಯಂತ ಹತ್ತಿರ',
      'facilities_verified_map': 'ಪರಿಶೀಲಿಸಿದ ನಕ್ಷೆ ಸ್ಥಳ',
      'facilities_directions': 'ದಿಕ್ಕುಗಳು',
      'facilities_clear_filters': 'ಫಿಲ್ಟರ್ ತೆರವುಗೊಳಿಸಿ',
      'facilities_empty_title': 'ಹೊಂದಾಣಿಕೆಯಾಗುವ ನಗರಸಭೆ ಕಚೇರಿಗಳು ಕಂಡುಬಂದಿಲ್ಲ',
      'facilities_empty_desc': 'ಹುಡುಕಾಟವನ್ನು ತೆರವುಗೊಳಿಸಿ ಅಥವಾ ಬೇರೆ ವರ್ಗವನ್ನು ಆಯ್ಕೆಮಾಡಿ.',
      'facilities_show_all': 'ಹತ್ತಿರದ ಎಲ್ಲಾ ಕಚೇರಿಗಳನ್ನು ತೋರಿಸಿ',
      'facilities_available_services': 'ಲಭ್ಯವಿರುವ ಸೇವೆಗಳು',
      'facilities_copy_coordinates': 'ನಿರ್ದೇಶಾಂಕಗಳನ್ನು ನಕಲಿಸಿ',
    },

    // -------------------------------------------------------------
    // MARATHI (मराठी)
    // -------------------------------------------------------------
    'mr': {
      // Navigation
      'nav_home': 'मुख्यपृष्ठ',
      'nav_report': 'तक्रार नोंदवा',
      'nav_my_reports': 'माझ्या तक्रारी',
      'nav_profile': 'प्रोफाइल',

      // Greetings & App Bar
      'app_name': 'सिव्हिककनेक्ट',
      'good_morning': 'शुभ प्रभात',
      'good_afternoon': 'शुभ दुपार',
      'good_evening': 'शुभ संध्याकाळ',
      'citizen': 'नागरिक',
      'services_online': 'सेवा ऑनलाइन',
      'active_zone': 'वॉर्ड १४२ • सक्रिय महानगरपालिका क्षेत्र',
      'emergency_control': 'आपत्कालीन नियंत्रण कक्ष',
      'citizen_helpline': 'नागरिक हेल्पलाइन',
      'control_room_numbers': 'आपत्ती नियंत्रण कक्ष: 112 / 1913',
      'toll_free_number': 'नागरिक हेल्पलाइन: 1913 (टोल फ्री)',

      // Hero Banner
      'geotagged_reporting': 'जिओटॅग केलेली तक्रार',
      'hero_title': 'आपण काय तक्रार नोंदवू इच्छिता?',
      'hero_subtitle':
          'जीपीएस स्थान आणि फोटोंसह थेट महानगरपालिका अधिकाऱ्यांकडे आपल्या तक्रारी नोंदवा.',
      'report_problem_btn': 'समस्येची तक्रार करा',

      // Smart Tools
      'smart_tools': 'स्मार्ट नागरी साधने',
      'ai_assistant_title': 'एआय नागरी सहाय्यक',
      'ai_assistant_desc': 'स्वयंचलित वर्गीकरण आणि चॅट सल्लागार',
      'facilities_title': 'जवळपासच्या सुविधा',
      'facilities_desc': 'वॉर्ड कार्यालये, दवाखाने आणि डेपो',

      // Categories
      'explore_categories': 'श्रेण्या पहा',
      'view_all': 'सर्व पहा',
      'cat_roads': 'रस्ता / खड्डा',
      'cat_water': 'पाणीपुरवठा',
      'cat_garbage': 'कचरा / स्वच्छता',
      'cat_lighting': 'पथदिवा',
      'cat_drainage': 'गटार / सांडपाणी',
      'cat_electricity': 'वीज पुरवठा',
      'cat_health': 'सार्वजनिक आरोग्य',
      'cat_other': 'इतर नागरी समस्या',

      // Filters & Tracking
      'filter_all': 'सर्व तक्रारी',
      'filter_active': 'सक्रिय',
      'filter_resolved': 'निराकरण झालेले',
      'no_complaints_record': 'नोंदीत कोणतीही तक्रार नाही',
      'no_complaints_record_desc':
          'आपल्या तक्रारींचा मागोवा घेण्यासाठी किंवा नवीन तक्रार नोंदवण्यासाठी साइन इन करा.',

      // Reports & Empty State
      'recent_reports': 'अलीकडील तक्रारी',
      'recent_reports_sub': 'आपल्या नोंदवलेल्या तक्रारींचा मागोवा घ्या.',
      'no_reports_yet': 'अद्याप कोणतीही तक्रार नाही',
      'no_reports_desc':
          'आपण अद्याप कोणतीही तक्रार नोंदवलेली नाही. तक्रार नोंदवल्यानंतर स्थिती येथे दिसेल.',
      'report_issue_now': 'आता तक्रार नोंदवा',

      // Draft recovery
      'draft_title': 'अपूर्ण तक्रार मसुदा',
      'draft_local_badge': 'लोकल मसुदा',
      'draft_saved_msg': 'आपला अपूर्ण तक्रार मसुदा डिव्हाइसवर जतन केला आहे.',
      'draft_discard': 'हटवा',
      'draft_resume': 'पुढे चालू ठेवा',
      'discard_dialog_title': 'मसुदा हटवायचा का?',
      'discard_dialog_msg':
          'आपणास खात्री आहे की हा मसुदा हटवायचा आहे? सर्व माहिती नष्ट होईल.',
      'cancel': 'रद्द करा',

      // Profile Screen
      'citizen_profile': 'नागरिक प्रोफाइल',
      'email_verified': 'ईमेल सत्यापित',
      'email_unverified': 'ईमेल असत्यापित',
      'verify_email_msg':
          'ईमेल सत्यापित केल्याने आपणास महत्त्वाचे पालिका अपडेट्स वेळेवर मिळतील.',
      'send_verification_email': 'सत्यापन ईमेल पाठवा',
      'check_status': 'स्थिती तपासा',
      'account_details': 'खाते तपशील',
      'citizen_uid': 'नागरिक यूजर आयडी (UID)',
      'registered_email': 'नोंदणीकृत ईमेल',
      'registered_mobile': 'नोंदणीकृत मोबाइल',
      'not_linked': 'जोडलेले नाही',
      'link_otp': 'जोडा (OTP)',
      'member_since': 'नोंदणी तारीख',
      'preferences_support': 'प्राधान्ये आणि सहाय्य',
      'language_settings': 'भाषा सेटिंग्ज',
      'about_civicconnect': 'सिव्हिककनेक्ट बद्दल',
      'about_civicconnect_desc':
          'सिव्हिककनेक्ट नागरिकांना प्रशासनाशी जोडून समस्या सोडवणारे डिजिटल व्यासपीठ आहे.',
      'sign_out': 'साइन आउट',
      'confirm_sign_out': 'साइन आउट पुष्टी करा',
      'confirm_sign_out_msg': 'आपण चालू सत्र संपवू इच्छिता?',

      // Residential & Location Profile
      'residential_profile': 'निवासी आणि स्थान प्रोफाइल',
      'street_residential_address': 'गल्ली / घराचा पत्ता',
      'municipal_ward': 'महानगरपालिका वॉर्ड / परिसर',
      'postal_pincode': 'पिनकोड',
      'gps_coordinates': 'जीपीएस निर्देशक',
      'not_configured': 'अद्याप नोंदवलेले नाही',
      'update': 'अपडेट करा',

      // Language Screen
      'choose_language': 'आपली पसंतीची प्रादेशिक भाषा निवडा',
      'save_language_btn': 'भाषा प्राधान्य जतन करा',
      'language_updated_to': 'भाषा बदलली गेली आहे:',

      // Offline
      'offline_banner': 'ऑफलाइन — तक्रार नोंदवण्यासाठी इंटरनेटशी जोडा',
      'retry': 'पुन्हा प्रयत्न करा',

      // Nearby Facilities Screen
      'facilities_search_hint': 'प्रभाग कार्यालय, रुग्णालय, पाणी पुरवठा शोधा...',
      'facilities_all': 'सर्व',
      'facilities_quick_helplines': 'त्वरित हेल्पलाइन:',
      'facilities_nearest_badge': 'तुमच्या सर्वात जवळ',
      'facilities_verified_map': 'पडताळलेले नकाशा स्थान',
      'facilities_directions': 'दिशानिर्देश',
      'facilities_clear_filters': 'फिल्टर साफ करा',
      'facilities_empty_title': 'जुळणारी महानगरपालिका कार्यालये सापडली नाहीत',
      'facilities_empty_desc': 'शोध साफ करा किंवा वेगळी श्रेणी निवडा.',
      'facilities_show_all': 'जवळची सर्व कार्यालये दाखवा',
      'facilities_available_services': 'उपलब्ध सेवा',
      'facilities_copy_coordinates': 'निर्देशांक कॉपी करा',
    },

    // -------------------------------------------------------------
    // BENGALI (বাংলা)
    // -------------------------------------------------------------
    'bn': {
      // Navigation
      'nav_home': 'হোম',
      'nav_report': 'অভিযোগ করুন',
      'nav_my_reports': 'আমার অভিযোগ',
      'nav_profile': 'প্রোফাইল',

      // Greetings & App Bar
      'app_name': 'সিভিককানেক্ট',
      'good_morning': 'সুপ্রভাত',
      'good_afternoon': 'শুভ অপরাহ্ন',
      'good_evening': 'শুভ সন্ধ্যা',
      'citizen': 'নাগরিক',
      'services_online': 'পরিষেবা অনলাইন',
      'active_zone': 'ওয়ার্ড ১৪২ • সক্রিয় পৌর এলাকা',
      'emergency_control': 'জরুরী নিয়ন্ত্রণ কক্ষ',
      'citizen_helpline': 'নাগরিক হেল্পলাইন',
      'control_room_numbers': 'পৌর দুর্যোগ নিয়ন্ত্রণ কক্ষ: 112 / 1913',
      'toll_free_number': 'নাগরিক হেল্পলাইন: 1913 (টোল ফ্রি)',

      // Hero Banner
      'geotagged_reporting': 'জিওট্যাগযুক্ত অভিযোগ',
      'hero_title': 'আপনি কোন বিষয়ে অভিযোগ জানাতে চান?',
      'hero_subtitle':
          'জিপিএস অবস্থান এবং ছবি সহ সরাসরি পৌর কর্তৃপক্ষের কাছে নাগরিক অভিযোগ জমা দিন।',
      'report_problem_btn': 'সমস্যার রিপোর্ট করুন',

      // Smart Tools
      'smart_tools': 'স্মার্ট নাগরিক সরঞ্জাম',
      'ai_assistant_title': 'এআই নাগরিক সহকারী',
      'ai_assistant_desc': 'স্বয়ংক্রিয় সহায়তা এবং চ্যাট উপদেষ্টা',
      'facilities_title': 'নিকটবর্তী পরিষেবা',
      'facilities_desc': 'ওয়ার্ড অফিস, ক্লিনিক ও ডিপো',

      // Categories
      'explore_categories': 'বিভাগগুলি দেখুন',
      'view_all': 'সব দেখুন',
      'cat_roads': 'রাস্তা / গর্ত',
      'cat_water': 'জল সরবরাহ',
      'cat_garbage': 'আবর্জনা / নিষ্কাশন',
      'cat_lighting': 'পথবাতি',
      'cat_drainage': 'নর্দমা / পয়ঃপ্রণালী',
      'cat_electricity': 'বিদ্যুৎ সরবরাহ',
      'cat_health': 'জনস্বাস্থ্য',
      'cat_other': 'অন্যান্য নাগরিক সমস্যা',

      // Filters & Tracking
      'filter_all': 'সমস্ত অভিযোগ',
      'filter_active': 'সক্রিয়',
      'filter_resolved': 'সমাধানকৃত',
      'no_complaints_record': 'রেকর্ডে কোনো অভিযোগ নেই',
      'no_complaints_record_desc':
          'আপনার অভিযোগ ট্র্যাক করতে বা একটি নতুন নাগরিক সমস্যার রিপোর্ট করতে সাইন ইন করুন।',

      // Reports & Empty State
      'recent_reports': 'সাম্প্রতিক অভিযোগ',
      'recent_reports_sub': 'আপনার দায়ের করা অভিযোগ ট্র্যাক করুন।',
      'no_reports_yet': 'এখনও কোনো অভিযোগ নেই',
      'no_reports_desc':
          'আপনি এখনও কোনো অভিযোগ জমা দেননি। অভিযোগ দায়ের করার পর এখানে স্থিতি দেখা যাবে।',
      'report_issue_now': 'এখনই রিপোর্ট করুন',

      // Draft recovery
      'draft_title': 'অসম্পূর্ণ অভিযোগের খসড়া',
      'draft_local_badge': 'স্থানীয় খসড়া',
      'draft_saved_msg': 'আপনার অসম্পূর্ণ অভিযোগের খসড়া ডিভাইসে সংরক্ষিত আছে।',
      'draft_discard': 'মুছে ফেলুন',
      'draft_resume': 'চালিয়ে যান',
      'discard_dialog_title': 'খসড়া মুছে ফেলতে চান?',
      'discard_dialog_msg':
          'আপনি কি নিশ্চিত যে এই খসড়াটি মুছে ফেলতে চান? সমস্ত তথ্য মুছে যাবে।',
      'cancel': 'বাতিল',

      // Profile Screen
      'citizen_profile': 'নাগরিক প্রোফাইল',
      'email_verified': 'ইমেল যাচাইকৃত',
      'email_unverified': 'ইমেল যাচাই করা হয়নি',
      'verify_email_msg':
          'ইমেল যাচাই করার মাধ্যমে আপনি গুরুত্বপূর্ণ পৌর নোটিফিকেশন পাবেন।',
      'send_verification_email': 'যাচাইকরণ ইমেল পাঠান',
      'check_status': 'স্থিতি পরীক্ষা করুন',
      'account_details': 'অ্যাকাউন্ট বিবরণ',
      'citizen_uid': 'নাগরিক আইডি (UID)',
      'registered_email': 'নিবন্ধিত ইমেল',
      'registered_mobile': 'নিবন্ধিত মোবাইল',
      'not_linked': 'যুক্ত নেই',
      'link_otp': 'যুক্ত করুন (OTP)',
      'member_since': 'সদস্যতার তারিখ',
      'preferences_support': 'পছন্দ এবং সহায়তা',
      'language_settings': 'ভাষা সেটিংস',
      'about_civicconnect': 'সিভিককানেক্ট সম্পর্কে',
      'about_civicconnect_desc':
          'সিভিককানেক্ট নাগরিকদের পৌর প্রশাসনের সাথে সংযুক্ত করার একটি ডিজিটাল প্ল্যাটফর্ম।',
      'sign_out': 'সাইন আউট',
      'confirm_sign_out': 'সাইন আউট নিশ্চিত করুন',
      'confirm_sign_out_msg': 'আপনি কি বর্তমান সেশন শেষ করতে চান?',

      // Residential & Location Profile
      'residential_profile': 'আবাসিক ও অবস্থান প্রোফাইল',
      'street_residential_address': 'রাস্তা / বাড়ির ঠিকানা',
      'municipal_ward': 'পৌর ওয়ার্ড / এলাকা',
      'postal_pincode': 'পিনকোড',
      'gps_coordinates': 'জিপিএস স্থানাঙ্ক',
      'not_configured': 'এখনও যুক্ত করা হয়নি',
      'update': 'আপডেট করুন',

      // Language Screen
      'choose_language': 'আপনার পছন্দের আঞ্চলিক ভাষা নির্বাচন করুন',
      'save_language_btn': 'ভাষার পছন্দ সংরক্ষণ করুন',
      'language_updated_to': 'ভাষা পরিবর্তন করে করা হয়েছে:',

      // Offline
      'offline_banner': 'অফলাইন — অভিযোগ জমা দিতে ইন্টারনেটে সংযোগ করুন',
      'retry': 'আবার চেষ্টা করুন',

      // Nearby Facilities Screen
      'facilities_search_hint': 'ওয়ার্ড অফিস, হাসপাতাল, জল বোর্ড খুঁজুন...',
      'facilities_all': 'সব',
      'facilities_quick_helplines': 'দ্রুত হেল্পলাইন:',
      'facilities_nearest_badge': 'সবচেয়ে কাছে',
      'facilities_verified_map': 'যাচাইকৃত মানচিত্র অবস্থান',
      'facilities_directions': 'দিকনির্দেশ',
      'facilities_clear_filters': 'ফিল্টার মুছুন',
      'facilities_empty_title': 'কোনো পৌর অফিস পাওয়া যায়নি',
      'facilities_empty_desc': 'অনুসন্ধান মুছে দিন বা অন্য বিভাগ নির্বাচন করুন।',
      'facilities_show_all': 'কাছাকাছি সব অফিস দেখুন',
      'facilities_available_services': 'উপলব্ধ পরিষেবা',
      'facilities_copy_coordinates': 'স্থানাঙ্ক কপি করুন',
    },

    // -------------------------------------------------------------
    // MALAYALAM (മലയാളം)
    // -------------------------------------------------------------
    'ml': {
      'nav_home': 'ഹോം',
      'nav_report': 'പരാതി',
      'nav_my_reports': 'എന്റെ പരാതികൾ',
      'nav_profile': 'പ്രൊഫൈൽ',
      'app_name': 'സിവിക്‌കണക്റ്റ്',
      'good_morning': 'സുപ്രഭാതം',
      'good_afternoon': 'ശുഭ മധ്യാഹ്നം',
      'good_evening': 'ശുഭ സായാഹ്നം',
      'citizen': 'പൗരൻ',
      'services_online': 'സേവനങ്ങൾ ഓൺലൈൻ',
      'active_zone': 'വാർഡ് 142 • സജീവ മുനിസിപ്പൽ മേഖല',
      'emergency_control': 'അടിയന്തര കൺട്രോൾ റൂം',
      'citizen_helpline': 'പൗര ഹെൽപ്പ്‌ലൈൻ',
      'control_room_numbers': 'മുനിസിപ്പൽ ദുരന്ത നിയന്ത്രണ മുറി: 112 / 1913',
      'toll_free_number': 'പൗര ഹെൽപ്പ്‌ലൈൻ: 1913 (ടോൾ ഫ്രീ)',
      'geotagged_reporting': 'ജിയോടാഗ് റിപ്പോർട്ടിംഗ്',
      'hero_title': 'എന്താണ് പരാതിപ്പെടാൻ ആഗ്രഹിക്കുന്നത്?',
      'hero_subtitle':
          'കൃത്യമായ ജിപിഎസ് ലൊക്കേഷനും ഫോട്ടോകളും സഹിതം മുനിസിപ്പൽ അധികാരികൾക്ക് നേരിട്ട് പരാതികൾ സമർപ്പിക്കുക.',
      'report_problem_btn': 'പ്രശ്നം റിപ്പോർട്ട് ചെയ്യുക',
      'smart_tools': 'സ്മാർട്ട് പൗര ഉപകരണങ്ങൾ',
      'ai_assistant_title': 'എഐ പൗര സഹായി',
      'ai_assistant_desc': 'ഓട്ടോ-ട്രയാജ് & ചാറ്റ് ഉപദേശകൻ',
      'facilities_title': 'സമീപത്തുള്ള സൗകര്യങ്ങൾ',
      'facilities_desc': 'വാർഡ് ഓഫീസുകൾ, ക്ലിനിക്കുകൾ & ഡിപ്പോകൾ',
      'explore_categories': 'വിഭാഗങ്ങൾ കാണുക',
      'view_all': 'എല്ലാം കാണുക',
      'cat_roads': 'റോഡ് / കുഴി',
      'cat_water': 'ജലവിതരണം',
      'cat_garbage': 'മാലിന്യം',
      'cat_lighting': 'തെരുവ് വിളക്ക്',
      'cat_drainage': 'ഓട / മലിനജലം',
      'cat_electricity': 'വൈദ്യുതി',
      'cat_health': 'പൊതുജനാരോഗ്യം',
      'cat_other': 'മറ്റ് പൗര പ്രശ്നങ്ങൾ',
      'filter_all': 'എല്ലാ പരാതികളും',
      'filter_active': 'സജീവം',
      'filter_resolved': 'പരിഹരിച്ചത്',
      'no_complaints_record': 'പരാതികൾ രേഖപ്പെടുത്തിയിട്ടില്ല',
      'no_complaints_record_desc':
          'നിങ്ങളുടെ പരാതികൾ ട്രാക്ക് ചെയ്യാനോ പുതിയ പരാതി നൽകാനോ സൈൻ ഇൻ ചെയ്യുക.',
      'recent_reports': 'സമീപകാല പരാതികൾ',
      'recent_reports_sub': 'സമർപ്പിച്ച പരാതികളും മുനിസിപ്പൽ അപ്‌ഡേറ്റുകളും ട്രാക്ക് ചെയ്യുക.',
      'no_reports_yet': 'ഇതുവരെ പരാതികൾ നൽകിയിട്ടില്ല',
      'no_reports_desc':
          'നിങ്ങൾ ഇതുവരെ പരാതികൾ നൽകിയിട്ടില്ല. സമർപ്പിച്ച ശേഷം ഇവിടെ സ്റ്റാറ്റസ് കാണാം.',
      'report_issue_now': 'പ്രശ്നം റിപ്പോർട്ട് ചെയ്യുക',
      'draft_title': 'പൂർത്തിയാകാത്ത പരാതി ഡ്രാഫ്റ്റ്',
      'draft_local_badge': 'ലോക്കൽ ഡ്രാഫ്റ്റ്',
      'draft_saved_msg': 'പൂർത്തിയാകാത്ത പരാതി ഡ്രാഫ്റ്റ് ഉപകരണത്തിൽ സേവ് ചെയ്തിട്ടുണ്ട്.',
      'draft_discard': 'കളയുക',
      'draft_resume': 'തുടരുക',
      'discard_dialog_title': 'ഡ്രാഫ്റ്റ് കളയണോ?',
      'discard_dialog_msg':
          'ഈ പരാതി ഡ്രാഫ്റ്റ് കളയണമെന്ന് ഉറപ്പാണോ? എല്ലാ വിവരങ്ങളും നഷ്ടപ്പെടും.',
      'cancel': 'റദ്ദാക്കുക',
      'citizen_profile': 'പൗര പ്രൊഫൈൽ',
      'email_verified': 'ഇമെയിൽ സ്ഥിരീകരിച്ചു',
      'email_unverified': 'ഇമെയിൽ സ്ഥിരീകരിച്ചിട്ടില്ല',
      'verify_email_msg':
          'പ്രധാന മുനിസിപ്പൽ അപ്‌ഡേറ്റുകൾ ലഭിക്കാൻ നിങ്ങളുടെ ഇമെയിൽ സ്ഥിരീകരിക്കുക.',
      'send_verification_email': 'സ്ഥിരീകരണ ഇമെയിൽ അയക്കുക',
      'check_status': 'സ്റ്റാറ്റസ് പരിശോധിക്കുക',
      'account_details': 'അക്കൗണ്ട് വിവരങ്ങൾ',
      'citizen_uid': 'പൗര യൂസർ ഐഡി (UID)',
      'registered_email': 'രജിസ്റ്റർ ചെയ്ത ഇമെയിൽ',
      'registered_mobile': 'രജിസ്റ്റർ ചെയ്ത മൊബൈൽ',
      'not_linked': 'ലിങ്ക് ചെയ്തിട്ടില്ല',
      'link_otp': 'ലിങ്ക് ചെയ്യുക (OTP)',
      'member_since': 'അംഗത്വ തീയതി',
      'preferences_support': 'മുൻഗണനകളും സഹായവും',
      'language_settings': 'ഭാഷാ ക്രമീകരണങ്ങൾ',
      'about_civicconnect': 'സിവിക്‌കണക്റ്റിനെക്കുറിച്ച്',
      'about_civicconnect_desc':
          'പൗരന്മാരെ മുനിസിപ്പൽ ഭരണകൂടവുമായി ബന്ധിപ്പിക്കുന്ന ഡിജിറ്റൽ പോർട്ടലാണ് സിവിക്‌കണക്റ്റ്.',
      'sign_out': 'സൈൻ ഔട്ട്',
      'confirm_sign_out': 'സൈൻ ഔട്ട് സ്ഥിരീകരിക്കുക',
      'confirm_sign_out_msg': 'നിലവിലെ സെഷൻ അവസാനിപ്പിക്കണമെന്ന് ഉറപ്പാണോ?',
      'residential_profile': 'താമസ, ലൊക്കേഷൻ പ്രൊഫൈൽ',
      'street_residential_address': 'തെരുവ് / വീട്ടുപേര്',
      'municipal_ward': 'മുനിസിപ്പൽ വാർഡ് / പ്രദേശം',
      'postal_pincode': 'പിൻകോഡ്',
      'gps_coordinates': 'ജിപിഎസ് നിർദ്ദേശാങ്കങ്ങൾ',
      'not_configured': 'സജ്ജീകരിച്ചിട്ടില്ല',
      'update': 'അപ്‌ഡേറ്റ് ചെയ്യുക',
      'choose_language': 'നിങ്ങളുടെ ഇഷ്ടപ്പെട്ട പ്രാദേശിക ഭാഷ തിരഞ്ഞെടുക്കുക',
      'save_language_btn': 'ഭാഷാ മുൻഗണന സേവ് ചെയ്യുക',
      'language_updated_to': 'ഭാഷ ഇതിലേക്ക് മാറ്റി:',
      'offline_banner': 'ഓഫ്‌ലൈൻ — പരാതികൾ അയക്കാൻ ഇന്റർനെറ്റുമായി ബന്ധിപ്പിക്കുക',
      'retry': 'വീണ്ടും ശ്രമിക്കുക',
      'facilities_search_hint': 'വാർഡ് ഓഫീസ്, ആശുപത്രി, വാട്ടർ ബോർഡ് തിരയുക...',
      'facilities_all': 'എല്ലാം',
      'facilities_quick_helplines': 'ദ്രുത ഹെൽപ്പ്‌ലൈനുകൾ:',
      'facilities_nearest_badge': 'ഏറ്റവും അടുത്തുള്ളത്',
      'facilities_verified_map': 'സ്ഥിരീകരിച്ച മാപ്പ് സ്ഥാനം',
      'facilities_directions': 'വഴി',
      'facilities_clear_filters': 'ഫിൽട്ടറുകൾ മായ്ക്കുക',
      'facilities_empty_title': 'അനുയോജ്യമായ മുനിസിപ്പൽ ഓഫീസുകൾ കണ്ടെത്തിയില്ല',
      'facilities_empty_desc': 'തിരയൽ മായ്ക്കുക അല്ലെങ്കിൽ മറ്റൊരു വിഭാഗം തിരഞ്ഞെടുക്കുക.',
      'facilities_show_all': 'സമീപത്തുള്ള എല്ലാ ഓഫീസുകളും കാണിക്കുക',
      'facilities_available_services': 'ലഭ്യമായ സേവനങ്ങൾ',
      'facilities_copy_coordinates': 'കോർഡിനേറ്റുകൾ പകർത്തുക',
    },

    // -------------------------------------------------------------
    // GUJARATI (ગુજરાતી)
    // -------------------------------------------------------------
    'gu': {
      'nav_home': 'હોમ',
      'nav_report': 'ફરિયાદ',
      'nav_my_reports': 'મારી ફરિયાદો',
      'nav_profile': 'પ્રોફાઇલ',
      'app_name': 'સિવિકકનેક્ટ',
      'good_morning': 'સુપ્રભાત',
      'good_afternoon': 'શુભ બપોર',
      'good_evening': 'શુભ સાંજ',
      'citizen': 'નાગરિક',
      'services_online': 'સેવાઓ ઓનલાઇન',
      'active_zone': 'વોર્ડ 142 • સક્રિય મ્યુનિસિપલ ઝોન',
      'emergency_control': 'ઇમરજન્સી કંટ્રોલ રૂમ',
      'citizen_helpline': 'નાગરિક હેલ્પલાઇન',
      'control_room_numbers': 'મ્યુનિસિપલ ડિઝાસ્ટર કંટ્રોલ રૂમ: 112 / 1913',
      'toll_free_number': 'નાગરિક હેલ્પલાઇન: 1913 (ટોલ ફ્રી)',
      'geotagged_reporting': 'જિયોટેગ રિપોર્ટિંગ',
      'hero_title': 'તમે શું ફરિયાદ કરવા માંગો છો?',
      'hero_subtitle':
          'ચોક્કસ GPS સ્થાન અને ફોટા સાથે સીધા મ્યુનિસિપલ અધિકારીઓને નાગરિક ફરિયાદો મોકલો.',
      'report_problem_btn': 'સમસ્યાની ફરિયાદ કરો',
      'smart_tools': 'સ્માર્ટ નાગરિક સાધનો',
      'ai_assistant_title': 'AI નાગરિક સહાયક',
      'ai_assistant_desc': 'ઓટો-ટ્રાયજ અને ચેટ સલાહકાર',
      'facilities_title': 'નજીકની સુવિધાઓ',
      'facilities_desc': 'વોર્ડ ઓફિસ, ક્લિનિક્સ અને ડેપો',
      'explore_categories': 'શ્રેણીઓ જુઓ',
      'view_all': 'બધું જુઓ',
      'cat_roads': 'રસ્તો / ખાડો',
      'cat_water': 'પાણી પુરવઠો',
      'cat_garbage': 'કચરો / સફાઈ',
      'cat_lighting': 'સ્ટ્રીટ લાઇટ',
      'cat_drainage': 'ગટર / ડ્રેનેજ',
      'cat_electricity': 'વીજળી પુરવઠો',
      'cat_health': 'જાહેર આરોગ્ય',
      'cat_other': 'અન્ય નાગરિક સમસ્યા',
      'filter_all': 'બધી ફરિયાદો',
      'filter_active': 'સક્રિય',
      'filter_resolved': 'ઉકેલાયેલ',
      'no_complaints_record': 'કોઈ ફરિયાદ નોંધાયેલ નથી',
      'no_complaints_record_desc':
          'તમારી ફરિયાદો ટ્રૅક કરવા અથવા નવી ફરિયાદ નોંધાવવા માટે સાઇન ઇન કરો.',
      'recent_reports': 'તાજેતરની ફરિયાદો',
      'recent_reports_sub': 'તમારી નોંધાયેલ ફરિયાદો અને મ્યુનિસિપલ અપડેટ્સ ટ્રૅક કરો.',
      'no_reports_yet': 'હજી સુધી કોઈ ફરિયાદ નથી',
      'no_reports_desc':
          'તમે હજી સુધી કોઈ ફરિયાદ નોંધાવી નથી. નોંધાવ્યા પછી અહીં સ્થિતિ દેખાશે.',
      'report_issue_now': 'સમસ્યાની જાણ કરો',
      'draft_title': 'અધૂરો ફરિયાદ ડ્રાફ્ટ',
      'draft_local_badge': 'લોકલ ડ્રાફ્ટ',
      'draft_saved_msg': 'તમારો અધૂરો ફરિયાદ ડ્રાફ્ટ ઉપકરણ પર સાચવેલ છે.',
      'draft_discard': 'કાઢી નાખો',
      'draft_resume': 'ચાલુ રાખો',
      'discard_dialog_title': 'ડ્રાફ્ટ કાઢી નાખવો છે?',
      'discard_dialog_msg':
          'શું તમે ખરેખર આ ફરિયાદ ડ્રાફ્ટ કાઢી નાખવા માંગો છો? બધી વિગતો દૂર થશે.',
      'cancel': 'રદ કરો',
      'citizen_profile': 'નાગરિક પ્રોફાઇલ',
      'email_verified': 'ઇમેઇલ ચકાસાયેલ',
      'email_unverified': 'ઇમેઇલ ચકાસાયેલ નથી',
      'verify_email_msg':
          'મહત્વપૂર્ણ મ્યુનિસિપલ અપડેટ્સ મેળવવા માટે તમારું ઇમેઇલ ચકાસો.',
      'send_verification_email': 'ચકાસણી ઇમેઇલ મોકલો',
      'check_status': 'સ્થિતિ તપાસો',
      'account_details': 'ખાતાની વિગતો',
      'citizen_uid': 'નાગરિક યુઝર આઈડી (UID)',
      'registered_email': 'નોંધાયેલ ઇમેઇલ',
      'registered_mobile': 'નોંધાયેલ મોબાઇલ',
      'not_linked': 'લિંક નથી',
      'link_otp': 'લિંક કરો (OTP)',
      'member_since': 'સભ્ય તારીખ',
      'preferences_support': 'પસંદગીઓ અને સહાય',
      'language_settings': 'ભાષા સેટિંગ્સ',
      'about_civicconnect': 'સિવિકકનેક્ટ વિશે',
      'about_civicconnect_desc':
          'સિવિકકનેક્ટ નાગરિકોને મ્યુનિસિપલ વહીવટ સાથે જોડતું ડિજિટલ પોર્ટલ છે.',
      'sign_out': 'સાઇન આઉટ',
      'confirm_sign_out': 'સાઇન આઉટની પુષ્ટિ કરો',
      'confirm_sign_out_msg': 'શું તમે તમારું વર્તમાન સત્ર સમાપ્ત કરવા માંગો છો?',
      'residential_profile': 'રહેઠાણ અને સ્થાન પ્રોફાઇલ',
      'street_residential_address': 'શેરી / ઘરનું સરનામું',
      'municipal_ward': 'મ્યુનિસિપલ વોર્ડ / વિસ્તાર',
      'postal_pincode': 'પિનકોડ',
      'gps_coordinates': 'GPS કોઓર્ડિનેટ્સ',
      'not_configured': 'હજી સેટ નથી',
      'update': 'અપડેટ કરો',
      'choose_language': 'તમારી પસંદગીની પ્રાદેશિક ભાષા પસંદ કરો',
      'save_language_btn': 'ભાષા પસંદગી સાચવો',
      'language_updated_to': 'ભાષા બદલીને કરવામાં આવી છે:',
      'offline_banner': 'ઓફલાઇન — ફરિયાદો મોકલવા માટે ઇન્ટરનેટથી કનેક્ટ કરો',
      'retry': 'ફરી પ્રયાસ કરો',
      'facilities_search_hint': 'વોર્ડ ઓફિસ, હોસ્પિટલ, વોટર બોર્ડ શોધો...',
      'facilities_all': 'બધા',
      'facilities_quick_helplines': 'ઝડપી હેલ્પલાઇન:',
      'facilities_nearest_badge': 'તમારી સૌથી નજીક',
      'facilities_verified_map': 'ચકાસાયેલ નકશા સ્થાન',
      'facilities_directions': 'દિશાઓ',
      'facilities_clear_filters': 'ફિલ્ટર્સ સાફ કરો',
      'facilities_empty_title': 'કોઈ મ્યુનિસિપલ ઓફિસ મળી નથી',
      'facilities_empty_desc': 'શોધ સાફ કરો અથવા બીજી શ્રેણી પસંદ કરો.',
      'facilities_show_all': 'નજીકની બધી ઓફિસો બતાવો',
      'facilities_available_services': 'ઉપલબ્ધ સેવાઓ',
      'facilities_copy_coordinates': 'કોઓર્ડિનેટ્સ કોપી કરો',
    },

    // -------------------------------------------------------------
    // PUNJABI (ਪੰਜਾਬੀ)
    // -------------------------------------------------------------
    'pa': {
      'nav_home': 'ਹੋਮ',
      'nav_report': 'ਸ਼ਿਕਾਇਤ',
      'nav_my_reports': 'ਮੇਰੀਆਂ ਸ਼ਿਕਾਇਤਾਂ',
      'nav_profile': 'ਪ੍ਰੋਫਾਈਲ',
      'app_name': 'ਸਿਵਿਕਕਨੈਕਟ',
      'good_morning': 'ਸ਼ੁਭ ਸਵੇਰ',
      'good_afternoon': 'ਸ਼ੁਭ ਦੁਪਹਿਰ',
      'good_evening': 'ਸ਼ੁਭ ਸ਼ਾਮ',
      'citizen': 'ਨਾਗਰਿਕ',
      'services_online': 'ਸੇਵਾਵਾਂ ਆਨਲਾਈਨ',
      'active_zone': 'ਵਾਰਡ 142 • ਸਰਗਰਮ ਨਗਰ ਨਿਗਮ ਜ਼ੋਨ',
      'emergency_control': 'ਐਮਰਜੈਂਸੀ ਕੰਟਰੋਲ ਰੂਮ',
      'citizen_helpline': 'ਨਾਗਰਿਕ ਹੈਲਪਲਾਈਨ',
      'control_room_numbers': 'ਨਗਰ ਨਿਗਮ ਆਫ਼ਤ ਕੰਟਰੋਲ ਰੂਮ: 112 / 1913',
      'toll_free_number': 'ਨਾਗਰਿਕ ਹੈਲਪਲਾਈਨ: 1913 (ਟੋਲ ਫ੍ਰੀ)',
      'geotagged_reporting': 'ਜੀਓਟੈਗ ਰਿਪੋਰਟਿੰਗ',
      'hero_title': 'ਤੁਸੀਂ ਕਿਸ ਬਾਰੇ ਸ਼ਿਕਾਇਤ ਕਰਨਾ ਚਾਹੁੰਦੇ ਹੋ?',
      'hero_subtitle':
          'ਸਹੀ GPS ਸਥਾਨ ਅਤੇ ਫੋਟੋਆਂ ਸਮੇਤ ਸਿੱਧੇ ਨਗਰ ਨਿਗਮ ਅਧਿਕਾਰੀਆਂ ਨੂੰ ਸ਼ਿਕਾਇਤਾਂ ਭੇਜੋ।',
      'report_problem_btn': 'ਸਮੱਸਿਆ ਦੀ ਰਿਪੋਰਟ ਕਰੋ',
      'smart_tools': 'ਸਮਾਰਟ ਨਾਗਰਿਕ ਟੂਲ',
      'ai_assistant_title': 'AI ਨਾਗਰਿਕ ਸਹਾਇਕ',
      'ai_assistant_desc': 'ਆਟੋ-ਟ੍ਰਾਏਜ ਅਤੇ ਚੈਟ ਸਲਾਹਕਾਰ',
      'facilities_title': 'ਨੇੜਲੀਆਂ ਸਹੂਲਤਾਂ',
      'facilities_desc': 'ਵਾਰਡ ਦਫ਼ਤਰ, ਕਲੀਨਿਕ ਅਤੇ ਡਿਪੋ',
      'explore_categories': 'ਸ਼੍ਰੇਣੀਆਂ ਦੇਖੋ',
      'view_all': 'ਸਭ ਦੇਖੋ',
      'cat_roads': 'ਸੜਕ / ਟੋਆ',
      'cat_water': 'ਪਾਣੀ ਸਪਲਾਈ',
      'cat_garbage': 'ਕੂੜਾ / ਸਫ਼ਾਈ',
      'cat_lighting': 'ਸਟ੍ਰੀਟ ਲਾਈਟ',
      'cat_drainage': 'ਨਾਲੀ / ਸੀਵਰੇਜ',
      'cat_electricity': 'ਬਿਜਲੀ ਸਪਲਾਈ',
      'cat_health': 'ਜਨਤਕ ਸਿਹਤ',
      'cat_other': 'ਹੋਰ ਨਾਗਰਿਕ ਸਮੱਸਿਆ',
      'filter_all': 'ਸਾਰੀਆਂ ਸ਼ਿਕਾਇਤਾਂ',
      'filter_active': 'ਸਰਗਰਮ',
      'filter_resolved': 'ਹੱਲ ਹੋਈਆਂ',
      'no_complaints_record': 'ਕੋਈ ਸ਼ਿਕਾਇਤ ਦਰਜ ਨਹੀਂ',
      'no_complaints_record_desc':
          'ਆਪਣੀਆਂ ਸ਼ਿਕਾਇਤਾਂ ਟ੍ਰੈਕ ਕਰਨ ਜਾਂ ਨਵੀਂ ਸ਼ਿਕਾਇਤ ਦਰਜ ਕਰਨ ਲਈ ਸਾਈਨ ਇਨ ਕਰੋ।',
      'recent_reports': 'ਤਾਜ਼ਾ ਸ਼ਿਕਾਇਤਾਂ',
      'recent_reports_sub': 'ਆਪਣੀਆਂ ਦਰਜ ਸ਼ਿਕਾਇਤਾਂ ਅਤੇ ਨਗਰ ਨਿਗਮ ਅੱਪਡੇਟ ਟ੍ਰੈਕ ਕਰੋ।',
      'no_reports_yet': 'ਅਜੇ ਕੋਈ ਸ਼ਿਕਾਇਤ ਦਰਜ ਨਹੀਂ',
      'no_reports_desc':
          'ਤੁਸੀਂ ਅਜੇ ਤੱਕ ਕੋਈ ਸ਼ਿਕਾਇਤ ਦਰਜ ਨਹੀਂ ਕੀਤੀ। ਦਰਜ ਕਰਨ ਤੋਂ ਬਾਅਦ ਸਥਿਤੀ ਇੱਥੇ ਦਿਖਾਈ ਦੇਵੇਗੀ।',
      'report_issue_now': 'ਹੁਣੇ ਰਿਪੋਰਟ ਕਰੋ',
      'draft_title': 'ਅਧੂਰਾ ਸ਼ਿਕਾਇਤ ਡਰਾਫਟ',
      'draft_local_badge': 'ਲੋਕਲ ਡਰਾਫਟ',
      'draft_saved_msg': 'ਤੁਹਾਡਾ ਅਧੂਰਾ ਸ਼ਿਕਾਇਤ ਡਰਾਫਟ ਡਿਵਾਈਸ ਤੇ ਸੇਵ ਹੈ।',
      'draft_discard': 'ਹਟਾਓ',
      'draft_resume': 'ਜਾਰੀ ਰੱਖੋ',
      'discard_dialog_title': 'ਡਰਾਫਟ ਹਟਾਉਣਾ ਹੈ?',
      'discard_dialog_msg':
          'ਕੀ ਤੁਸੀਂ ਯਕੀਨੀ ਤੌਰ ਤੇ ਇਹ ਸ਼ਿਕਾਇਤ ਡਰਾਫਟ ਹਟਾਉਣਾ ਚਾਹੁੰਦੇ ਹੋ? ਸਾਰਾ ਡਾਟਾ ਮਿਟ ਜਾਵੇਗਾ।',
      'cancel': 'ਰੱਦ ਕਰੋ',
      'citizen_profile': 'ਨਾਗਰਿਕ ਪ੍ਰੋਫਾਈਲ',
      'email_verified': 'ਈਮੇਲ ਤਸਦੀਕ ਹੈ',
      'email_unverified': 'ਈਮੇਲ ਤਸਦੀਕ ਨਹੀਂ',
      'verify_email_msg':
          'ਮਹੱਤਵਪੂਰਨ ਨਗਰ ਨਿਗਮ ਅੱਪਡੇਟ ਪ੍ਰਾਪਤ ਕਰਨ ਲਈ ਆਪਣੀ ਈਮੇਲ ਤਸਦੀਕ ਕਰੋ।',
      'send_verification_email': 'ਤਸਦੀਕ ਈਮੇਲ ਭੇਜੋ',
      'check_status': 'ਸਥਿਤੀ ਜਾਂਚੋ',
      'account_details': 'ਖਾਤਾ ਵੇਰਵੇ',
      'citizen_uid': 'ਨਾਗਰਿਕ ਯੂਜ਼ਰ ਆਈਡੀ (UID)',
      'registered_email': 'ਰਜਿਸਟਰਡ ਈਮੇਲ',
      'registered_mobile': 'ਰਜਿਸਟਰਡ ਮੋਬਾਈਲ',
      'not_linked': 'ਲਿੰਕ ਨਹੀਂ',
      'link_otp': 'ਲਿੰਕ ਕਰੋ (OTP)',
      'member_since': 'ਮੈਂਬਰ ਮਿਤੀ',
      'preferences_support': 'ਤਰਜੀਹਾਂ ਅਤੇ ਸਹਾਇਤਾ',
      'language_settings': 'ਭਾਸ਼ਾ ਸੈਟਿੰਗਾਂ',
      'about_civicconnect': 'ਸਿਵਿਕਕਨੈਕਟ ਬਾਰੇ',
      'about_civicconnect_desc':
          'ਸਿਵਿਕਕਨੈਕਟ ਨਾਗਰਿਕਾਂ ਨੂੰ ਨਗਰ ਨਿਗਮ ਪ੍ਰਸ਼ਾਸਨ ਨਾਲ ਜੋੜਨ ਵਾਲਾ ਡਿਜੀਟਲ ਪੋਰਟਲ ਹੈ।',
      'sign_out': 'ਸਾਈਨ ਆਊਟ',
      'confirm_sign_out': 'ਸਾਈਨ ਆਊਟ ਪੁਸ਼ਟੀ ਕਰੋ',
      'confirm_sign_out_msg': 'ਕੀ ਤੁਸੀਂ ਆਪਣਾ ਮੌਜੂਦਾ ਸੈਸ਼ਨ ਖਤਮ ਕਰਨਾ ਚਾਹੁੰਦੇ ਹੋ?',
      'residential_profile': 'ਰਿਹਾਇਸ਼ੀ ਅਤੇ ਸਥਾਨ ਪ੍ਰੋਫਾਈਲ',
      'street_residential_address': 'ਗਲੀ / ਘਰ ਦਾ ਪਤਾ',
      'municipal_ward': 'ਨਗਰ ਨਿਗਮ ਵਾਰਡ / ਇਲਾਕਾ',
      'postal_pincode': 'ਪਿੰਨਕੋਡ',
      'gps_coordinates': 'GPS ਨਿਰਦੇਸ਼ਾਂਕ',
      'not_configured': 'ਅਜੇ ਸੈੱਟ ਨਹੀਂ',
      'update': 'ਅੱਪਡੇਟ ਕਰੋ',
      'choose_language': 'ਆਪਣੀ ਪਸੰਦੀਦਾ ਖੇਤਰੀ ਭਾਸ਼ਾ ਚੁਣੋ',
      'save_language_btn': 'ਭਾਸ਼ਾ ਤਰਜੀਹ ਸੇਵ ਕਰੋ',
      'language_updated_to': 'ਭਾਸ਼ਾ ਬਦਲ ਕੇ ਕੀਤੀ ਗਈ ਹੈ:',
      'offline_banner': 'ਆਫ਼ਲਾਈਨ — ਸ਼ਿਕਾਇਤਾਂ ਭੇਜਣ ਲਈ ਇੰਟਰਨੈੱਟ ਨਾਲ ਜੁੜੋ',
      'retry': 'ਦੁਬਾਰਾ ਕੋਸ਼ਿਸ਼ ਕਰੋ',
      'facilities_search_hint': 'ਵਾਰਡ ਦਫ਼ਤਰ, ਹਸਪਤਾਲ, ਵਾਟਰ ਬੋਰਡ ਖੋਜੋ...',
      'facilities_all': 'ਸਭ',
      'facilities_quick_helplines': 'ਤੁਰੰਤ ਹੈਲਪਲਾਈਨਾਂ:',
      'facilities_nearest_badge': 'ਤੁਹਾਡੇ ਸਭ ਤੋਂ ਨੇੜੇ',
      'facilities_verified_map': 'ਤਸਦੀਕਸ਼ੁਦਾ ਨਕਸ਼ਾ ਸਥਾਨ',
      'facilities_directions': 'ਦਿਸ਼ਾਵਾਂ',
      'facilities_clear_filters': 'ਫਿਲਟਰ ਸਾਫ਼ ਕਰੋ',
      'facilities_empty_title': 'ਕੋਈ ਨਗਰ ਨਿਗਮ ਦਫ਼ਤਰ ਨਹੀਂ ਮਿਲਿਆ',
      'facilities_empty_desc': 'ਖੋਜ ਸਾਫ਼ ਕਰੋ ਜਾਂ ਕੋਈ ਹੋਰ ਸ਼੍ਰੇਣੀ ਚੁਣੋ।',
      'facilities_show_all': 'ਨੇੜਲੇ ਸਾਰੇ ਦਫ਼ਤਰ ਦਿਖਾਓ',
      'facilities_available_services': 'ਉਪਲਬਧ ਸੇਵਾਵਾਂ',
      'facilities_copy_coordinates': 'ਕੋਆਰਡੀਨੇਟਸ ਕਾਪੀ ਕਰੋ',
    },

    // -------------------------------------------------------------
    // ODIA (ଓଡ଼ିଆ)
    // -------------------------------------------------------------
    'or': {
      'nav_home': 'ହୋମ୍',
      'nav_report': 'ଅଭିଯୋଗ',
      'nav_my_reports': 'ମୋର ଅଭିଯୋଗ',
      'nav_profile': 'ପ୍ରୋଫାଇଲ୍',
      'app_name': 'ସିଭିକ୍‌କନେକ୍ଟ',
      'good_morning': 'ଶୁଭ ସକାଳ',
      'good_afternoon': 'ଶୁଭ ଅପରାହ୍ନ',
      'good_evening': 'ଶୁଭ ସନ୍ଧ୍ୟା',
      'citizen': 'ନାଗରିକ',
      'services_online': 'ସେବା ଅନ୍‌ଲାଇନ୍',
      'active_zone': 'ୱାର୍ଡ 142 • ସକ୍ରିୟ ପୌର ଅଞ୍ଚଳ',
      'emergency_control': 'ଜରୁରୀକାଳୀନ ନିୟନ୍ତ୍ରଣ କକ୍ଷ',
      'citizen_helpline': 'ନାଗରିକ ହେଲ୍ପଲାଇନ୍',
      'control_room_numbers': 'ପୌର ବିପର୍ଯ୍ୟୟ ନିୟନ୍ତ୍ରଣ କକ୍ଷ: 112 / 1913',
      'toll_free_number': 'ନାଗରିକ ହେଲ୍ପଲାଇନ୍: 1913 (ଟୋଲ୍ ଫ୍ରି)',
      'geotagged_reporting': 'ଜିଓଟ୍ୟାଗ୍ ରିପୋର୍ଟିଂ',
      'hero_title': 'ଆପଣ କ’ଣ ଅଭିଯୋଗ କରିବାକୁ ଚାହୁଁଛନ୍ତି?',
      'hero_subtitle':
          'ସଠିକ୍ GPS ଅବସ୍ଥାନ ଏବଂ ଫଟୋ ସହିତ ସିଧାସଳଖ ପୌର କର୍ତ୍ତୃପକ୍ଷଙ୍କୁ ଅଭିଯୋଗ ଦାଖଲ କରନ୍ତୁ।',
      'report_problem_btn': 'ସମସ୍ୟା ରିପୋର୍ଟ କରନ୍ତୁ',
      'smart_tools': 'ସ୍ମାର୍ଟ ନାଗରିକ ଉପକରଣ',
      'ai_assistant_title': 'AI ନାଗରିକ ସହାୟକ',
      'ai_assistant_desc': 'ଅଟୋ-ଟ୍ରାୟାଜ୍ ଏବଂ ଚାଟ୍ ପରାମର୍ଶଦାତା',
      'facilities_title': 'ନିକଟସ୍ଥ ସୁବିଧା',
      'facilities_desc': 'ୱାର୍ଡ ଅଫିସ୍, କ୍ଲିନିକ୍ ଏବଂ ଡିପୋ',
      'explore_categories': 'ବିଭାଗ ଦେଖନ୍ତୁ',
      'view_all': 'ସବୁ ଦେଖନ୍ତୁ',
      'cat_roads': 'ରାସ୍ତା / ଖାଲ',
      'cat_water': 'ଜଳ ଯୋଗାଣ',
      'cat_garbage': 'ଆବର୍ଜନା / ସଫେଇ',
      'cat_lighting': 'ଷ୍ଟ୍ରିଟ୍ ଲାଇଟ୍',
      'cat_drainage': 'ଡ୍ରେନ୍ / ନର୍ଦ୍ଦମା',
      'cat_electricity': 'ବିଦ୍ୟୁତ୍ ଯୋଗାଣ',
      'cat_health': 'ଜନସ୍ୱାସ୍ଥ୍ୟ',
      'cat_other': 'ଅନ୍ୟ ନାଗରିକ ସମସ୍ୟା',
      'filter_all': 'ସମସ୍ତ ଅଭିଯୋଗ',
      'filter_active': 'ସକ୍ରିୟ',
      'filter_resolved': 'ସମାଧାନ ହୋଇଛି',
      'no_complaints_record': 'କୌଣସି ଅଭିଯୋଗ ନାହିଁ',
      'no_complaints_record_desc':
          'ଆପଣଙ୍କ ଅଭିଯୋଗ ଟ୍ରାକ୍ କରିବାକୁ କିମ୍ବା ନୂଆ ଅଭିଯୋଗ କରିବାକୁ ସାଇନ୍ ଇନ୍ କରନ୍ତୁ।',
      'recent_reports': 'ସାମ୍ପ୍ରତିକ ଅଭିଯୋଗ',
      'recent_reports_sub': 'ଆପଣଙ୍କ ଦାଖଲ ଅଭିଯୋଗ ଏବଂ ପୌର ଅପଡେଟ୍ ଟ୍ରାକ୍ କରନ୍ତୁ।',
      'no_reports_yet': 'ଏପର୍ଯ୍ୟନ୍ତ କୌଣସି ଅଭିଯୋଗ ନାହିଁ',
      'no_reports_desc':
          'ଆପଣ ଏପର୍ଯ୍ୟନ୍ତ କୌଣସି ଅଭିଯୋଗ ଦାଖଲ କରିନାହାଁନ୍ତି। ଦାଖଲ ପରେ ସ୍ଥିତି ଏଠାରେ ଦେଖାଯିବ।',
      'report_issue_now': 'ଏବେ ରିପୋର୍ଟ କରନ୍ତୁ',
      'draft_title': 'ଅସମ୍ପୂର୍ଣ୍ଣ ଅଭିଯୋଗ ଡ୍ରାଫ୍ଟ',
      'draft_local_badge': 'ଲୋକାଲ୍ ଡ୍ରାଫ୍ଟ',
      'draft_saved_msg': 'ଆପଣଙ୍କ ଅସମ୍ପୂର୍ଣ୍ଣ ଅଭିଯୋଗ ଡ୍ରାଫ୍ଟ ଡିଭାଇସ୍‌ରେ ସେଭ୍ ଅଛି।',
      'draft_discard': 'ବାତିଲ୍ କରନ୍ତୁ',
      'draft_resume': 'ଜାରି ରଖନ୍ତୁ',
      'discard_dialog_title': 'ଡ୍ରାଫ୍ଟ ହଟାଇବେ କି?',
      'discard_dialog_msg':
          'ଆପଣ ନିଶ୍ଚିତ କି ଏହି ଅଭିଯୋଗ ଡ୍ରାଫ୍ଟ ହଟାଇବାକୁ ଚାହୁଁଛନ୍ତି? ସମସ୍ତ ତଥ୍ୟ ଲିଭିଯିବ।',
      'cancel': 'ରଦ୍ଦ କରନ୍ତୁ',
      'citizen_profile': 'ନାଗରିକ ପ୍ରୋଫାଇଲ୍',
      'email_verified': 'ଇମେଲ୍ ଯାଞ୍ଚ ହୋଇଛି',
      'email_unverified': 'ଇମେଲ୍ ଯାଞ୍ଚ ହୋଇନାହିଁ',
      'verify_email_msg':
          'ଗୁରୁତ୍ୱପୂର୍ଣ୍ଣ ପୌର ଅପଡେଟ୍ ପାଇବାକୁ ଆପଣଙ୍କ ଇମେଲ୍ ଯାଞ୍ଚ କରନ୍ତୁ।',
      'send_verification_email': 'ଯାଞ୍ଚ ଇମେଲ୍ ପଠାନ୍ତୁ',
      'check_status': 'ସ୍ଥିତି ଯାଞ୍ଚ କରନ୍ତୁ',
      'account_details': 'ଆକାଉଣ୍ଟ ବିବରଣୀ',
      'citizen_uid': 'ନାଗରିକ ୟୁଜର୍ ଆଇଡି (UID)',
      'registered_email': 'ପଞ୍ଜୀକୃତ ଇମେଲ୍',
      'registered_mobile': 'ପଞ୍ଜୀକୃତ ମୋବାଇଲ୍',
      'not_linked': 'ଲିଙ୍କ୍ ହୋଇନାହିଁ',
      'link_otp': 'ଲିଙ୍କ୍ କରନ୍ତୁ (OTP)',
      'member_since': 'ସଦସ୍ୟତା ତାରିଖ',
      'preferences_support': 'ପସନ୍ଦ ଏବଂ ସହାୟତା',
      'language_settings': 'ଭାଷା ସେଟିଂସ୍',
      'about_civicconnect': 'ସିଭିକ୍‌କନେକ୍ଟ ବିଷୟରେ',
      'about_civicconnect_desc':
          'ସିଭିକ୍‌କନେକ୍ଟ ନାଗରିକମାନଙ୍କୁ ପୌର ପ୍ରଶାସନ ସହିତ ଯୋଡ଼ୁଥିବା ଏକ ଡିଜିଟାଲ୍ ପୋର୍ଟାଲ୍।',
      'sign_out': 'ସାଇନ୍ ଆଉଟ୍',
      'confirm_sign_out': 'ସାଇନ୍ ଆଉଟ୍ ନିଶ୍ଚିତ କରନ୍ତୁ',
      'confirm_sign_out_msg': 'ଆପଣ ବର୍ତ୍ତମାନର ସେସନ୍ ସମାପ୍ତ କରିବାକୁ ଚାହୁଁଛନ୍ତି କି?',
      'residential_profile': 'ଆବାସିକ ଏବଂ ଅବସ୍ଥାନ ପ୍ରୋଫାଇଲ୍',
      'street_residential_address': 'ରାସ୍ତା / ଘର ଠିକଣା',
      'municipal_ward': 'ପୌର ୱାର୍ଡ / ଅଞ୍ଚଳ',
      'postal_pincode': 'ପିନକୋଡ୍',
      'gps_coordinates': 'GPS ସ୍ଥାନାଙ୍କ',
      'not_configured': 'ସେଟ୍ ହୋଇନାହିଁ',
      'update': 'ଅପଡେଟ୍ କରନ୍ତୁ',
      'choose_language': 'ଆପଣଙ୍କ ପସନ୍ଦର ଆଞ୍ଚଳିକ ଭାଷା ବାଛନ୍ତୁ',
      'save_language_btn': 'ଭାଷା ପସନ୍ଦ ସେଭ୍ କରନ୍ତୁ',
      'language_updated_to': 'ଭାଷା ପରିବର୍ତ୍ତନ କରାଯାଇଛି:',
      'offline_banner': 'ଅଫ୍‌ଲାଇନ୍ — ଅଭିଯୋଗ ପଠାଇବାକୁ ଇଣ୍ଟରନେଟ୍ ସହ ଯୋଡ଼ନ୍ତୁ',
      'retry': 'ପୁଣି ଚେଷ୍ଟା କରନ୍ତୁ',
      'facilities_search_hint': 'ୱାର୍ଡ ଅଫିସ୍, ହସ୍ପିଟାଲ୍, ଜଳ ବୋର୍ଡ ଖୋଜନ୍ତୁ...',
      'facilities_all': 'ସବୁ',
      'facilities_quick_helplines': 'ତ୍ୱରିତ ହେଲ୍ପଲାଇନ୍:',
      'facilities_nearest_badge': 'ଆପଣଙ୍କ ସବୁଠାରୁ ନିକଟରେ',
      'facilities_verified_map': 'ଯାଞ୍ଚ ହୋଇଥିବା ମାନଚିତ୍ର ସ୍ଥାନ',
      'facilities_directions': 'ଦିଗନିର୍ଦ୍ଦେଶ',
      'facilities_clear_filters': 'ଫିଲ୍ଟର୍ ସଫା କରନ୍ତୁ',
      'facilities_empty_title': 'କୌଣସି ପୌର କାର୍ଯ୍ୟାଳୟ ମିଳିଲା ନାହିଁ',
      'facilities_empty_desc': 'ଖୋଜ ସଫା କରନ୍ତୁ କିମ୍ବା ଅନ୍ୟ ବର୍ଗ ବାଛନ୍ତୁ।',
      'facilities_show_all': 'ନିକଟସ୍ଥ ସମସ୍ତ କାର୍ଯ୍ୟାଳୟ ଦେଖାନ୍ତୁ',
      'facilities_available_services': 'ଉପଲବ୍ଧ ସେବା',
      'facilities_copy_coordinates': 'ସ୍ଥାନାଙ୍କ କପି କରନ୍ତୁ',
    },
  };

  /// Translate key according to currently selected language or requested [languageCode].
  /// Defaults cleanly to English if key is missing in target language.
  static String tr(String key, {String? languageCode}) {
    final lang = languageCode ?? LanguageService.instance.currentLanguageCode;
    final map = _localizedValues[lang] ?? _localizedValues['en']!;
    if (map.containsKey(key)) {
      return map[key]!;
    }
    // Fallback to English
    return _localizedValues['en']?[key] ?? key;
  }
}

/// Extension on BuildContext for quick and clean translation access
extension TranslationExtension on String {
  String get tr => AppTranslations.tr(this);
}
