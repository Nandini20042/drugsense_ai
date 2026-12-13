class AppConstants {
  static const String appName = 'DrugSense AI';
  static const String apiEndpointKey = 'api_endpoint_url';
  static const String useMockModeKey = 'use_mock_mode';
  static const String isFirstRunKey = 'is_first_run';
  static const String currentUserIdKey = 'current_user_id';
  static const String aiApiKey = 'ai_api_key';
  static const String aiProviderKey = 'ai_api_provider';
  static const String aiModelKey = 'ai_model_name';
  static const String jwtTokenKey = 'jwt_auth_token';
  static const String backendBaseUrlKey = 'backend_base_url';

  // Production Backend API Base URL
  static const String productionBackendUrl =
      'https://drugsense-ai-production.up.railway.app';

  // Local Development Backend API Base URLs (used only when explicitly enabled)
  static const String webBackendUrl = 'http://localhost:3000';
  static const String androidEmulatorBackendUrl = 'http://10.0.2.2:3000';

  // Fallback default API URL for DTI predictions
  static const String defaultApiUrl = 'https://api.drugsense.ai/v1/predict';

  // Hive Box names (local cache for predictions, drugs, proteins)
  static const String predictionsBox = 'predictions_box';
  static const String userBox = 'user_box';
  static const String drugsBox = 'drugs_box';
  static const String proteinsBox = 'proteins_box';
}
