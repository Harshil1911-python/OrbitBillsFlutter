class AppConstants {
  static const String appName = 'TechSerenia';
  static const String brandTagline = 'OrbitBills';
  static const String currency = '₹';
  static const int brandColorValue = 0xFF0B3D91;

  /// Preset local accounts (same as web/Capacitor app)
  static const List<Map<String, String>> defaultUsers = [
    {
      'name': 'OrbitBills',
      'email': 'orbitbills@techserenia.com',
      'password': 'TechSerenia@2026',
      'role': 'admin',
    },
    {
      'name': 'Admin',
      'email': 'admin@techserenia.com',
      'password': 'TechSerenia@2026',
      'role': 'admin',
    },
    {
      'name': 'Billing',
      'email': 'billing@techserenia.com',
      'password': 'TechSerenia@2026',
      'role': 'billing',
    },
    {
      'name': 'Accountant',
      'email': 'accountant@techserenia.com',
      'password': 'TechSerenia@2026',
      'role': 'accountant',
    },
  ];

  static const String masterEmail = 'orbitbills@techserenia.com';
}
