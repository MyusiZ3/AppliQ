class AppConfig {
  static const String appVersion = '2.1.3';
  static const int buildNumber = 9;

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

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
