import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  static const String _onboardingKey = 'onboarding_completed';
  static const String _calibrationKey = 'calibration_data';
  static const String _userPreferencesKey = 'user_preferences';
  
  static SharedPreferences? _prefs;
  
  static Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
  }
  
  // Onboarding
  static bool hasCompletedOnboarding() {
    return _prefs?.getBool(_onboardingKey) ?? false;
  }
  
  static Future<void> setOnboardingCompleted() async {
    await _prefs?.setBool(_onboardingKey, true);
  }
  
  // Calibration data
  static Map<String, dynamic>? getCalibrationData() {
    final data = _prefs?.getString(_calibrationKey);
    if (data != null) {
      // Parse JSON string to Map
      // Implementation depends on your JSON parsing preference
      return {};
    }
    return null;
  }
  
  static Future<void> setCalibrationData(Map<String, dynamic> data) async {
    // Convert Map to JSON string
    // Implementation depends on your JSON serialization preference
    await _prefs?.setString(_calibrationKey, '{}');
  }
  
  // User preferences
  static Map<String, dynamic> getUserPreferences() {
    final data = _prefs?.getString(_userPreferencesKey);
    if (data != null) {
      // Parse JSON string to Map
      return {};
    }
    return {
      'feedback_aggressiveness': 'conservative',
      'audio_enabled': true,
      'vibration_enabled': true,
      'cloud_analysis_consent': false,
    };
  }
  
  static Future<void> setUserPreferences(Map<String, dynamic> preferences) async {
    // Convert Map to JSON string
    await _prefs?.setString(_userPreferencesKey, '{}');
  }
}