class ApiConstants {
  static const String baseUrl = 'http://10.0.2.2:3000'; // 10.0.2.2 pour l'émulateur Android
  
  // Auth endpoints
  static const String login = '/auth/login';
  
  // Projects endpoints
  static const String projects = '/projects';
  
  // Expenses endpoints
  static const String expenses = '/expenses';
  
  // Reports endpoints
  static const String impactReports = '/impact-reports';
}

class UploadConstants {
  // Cloudinary unsigned upload config
  // TODO: Replace with your real Cloudinary values.
  static const String cloudName = 'YOUR_CLOUD_NAME';
  static const String uploadPreset = 'YOUR_UNSIGNED_PRESET';
  static const String folder = 'ngo-app';
}
