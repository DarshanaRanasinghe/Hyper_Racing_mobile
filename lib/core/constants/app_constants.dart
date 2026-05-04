class AppConstants {
  // App info
  static const String appName = 'Hyper Racing';
  static const String appVersion = '1.0.0';

  // SharedPreferences keys
  static const String keyOnboardingSeen = 'onboarding_seen';
  static const String keyAccessToken = 'access_token';
  static const String keyRefreshToken = 'refresh_token';
  static const String keyUserId = 'user_id';

  // API — update this when you have a backend URL
  static const String baseUrl = 'https://your-api.com/api';

  // Coin limits
  static const int minBetCoins = 10;
  static const int maxBetCoins = 5000;

  // Pagination
  static const int pageSize = 20;
}
