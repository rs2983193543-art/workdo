class AppConstants {
  static const String appName = 'WorkDo';
  static const String appTagline = 'Click Karo, WorkDo Karo!';
  static const String defaultCity = 'Gwalior, Madhya Pradesh';
  static const String defaultZone = '5 km Hyperlocal Zone - Active';

  // Popular Gwalior Service Hubs & Landmarks
  static const List<String> gwaliorHubs = [
    'MITS College, Gwalior',
    'City Center, Gwalior',
    'Lashkar, Gwalior',
    'Morar, Gwalior',
    'Maharaj Bada, Gwalior',
    'Thatipur, Gwalior',
    'Phoolbagh, Gwalior',
    'Hazira, Gwalior',
    'Pinto Park, Gwalior',
    'Deen Dayal Nagar, Gwalior',
  ];

  // Coordinates for Gwalior Hubs
  static const double mitsLat = 26.2319;
  static const double mitsLng = 78.2255;
  static const double cityCenterLat = 26.2105;
  static const double cityCenterLng = 78.1925;
  static const double lashkarLat = 26.2045;
  static const double lashkarLng = 78.1625;

  // Zero-Commission Pass Pricing for Workers
  static const int workerDailyPassPrice = 15;
  static const int workerMonthlyPassPrice = 299;

  // Trial Fee for Daily Services
  static const int dailyTrialFee = 199;

  // Promotional Discount Coupons
  static const Map<String, Map<String, dynamic>> promoCoupons = {
    'WORKDO20': {
      'code': 'WORKDO20',
      'discountPercent': 20,
      'maxDiscount': 150,
      'description': '20% OFF on all home services up to ₹150',
    },
    'FIRST50': {
      'code': 'FIRST50',
      'flatDiscount': 50,
      'description': 'Flat ₹50 OFF for first-time Gwalior users',
    },
    'GWALIOR15': {
      'code': 'GWALIOR15',
      'discountPercent': 15,
      'maxDiscount': 100,
      'description': '15% Festive discount across Gwalior',
    },
  };

  // Support Contacts
  static const String supportHelpline = '+91 751 2400000';
  static const String supportEmail = 'support@workdo.in';
}
