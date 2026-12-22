class AppConfig {
  static const String appVersion = '2.1.4';
  static const int buildNumber = 10;

  static String supabaseUrl = '';
  static String supabaseAnonKey = '';
  static String googleWebClientId = '';
  static bool useMockData = true;
  static Future<void> initialize() async {
    supabaseUrl = const String.fromEnvironment('SUPABASE_URL');
    supabaseAnonKey = const String.fromEnvironment('SUPABASE_ANON_KEY');
    googleWebClientId = const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
    const mockConfig = String.fromEnvironment('USE_MOCK_DATA');
    useMockData = mockConfig.toLowerCase() == 'true' || !isSupabaseConfigured;
  }

  // Keep the SDK's existing storage key so upgrades retain the local session.
  static String get supabaseSessionKey =>
      'sb-${Uri.parse(supabaseUrl).host.split(".").first}-auth-token';

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
