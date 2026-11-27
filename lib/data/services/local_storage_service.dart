import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/logging/app_logger.dart';
import '../../domain/models/job_listing.dart';
import '../../domain/models/user_profile.dart';

/// Profil, tema modu, kayıtlı ilanlar ve filtre alarmlarını cihazda kalıcı saklar.
class LocalStorageService {
  static const _profileKey = 'user_profile_v1';
  static const _savedJobsKey = 'saved_jobs_v1';
  static const _themeModeKey = 'theme_mode_v1';
  static const _alertsKey = 'filter_alerts_v1';

  Future<UserProfile> loadProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_profileKey);
      if (raw == null || raw.isEmpty) return const UserProfile();
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e, st) {
      AppLogger.error('LocalStorage', 'loadProfile', 'Profil okunamadı', e, st);
      return const UserProfile();
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
      AppLogger.success('LocalStorage', 'saveProfile', 'Profil kaydedildi');
    } catch (e, st) {
      AppLogger.error('LocalStorage', 'saveProfile', 'Profil kaydedilemedi', e, st);
      rethrow;
    }
  }

  Future<Map<String, SavedJobStatus>> loadSavedJobs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_savedJobsKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(
          k,
          SavedJobStatus.values.firstWhere(
            (s) => s.name == v,
            orElse: () => SavedJobStatus.saved,
          ),
        ),
      );
    } catch (e, st) {
      AppLogger.error('LocalStorage', 'loadSavedJobs', 'Kayıtlı ilanlar okunamadı', e, st);
      return {};
    }
  }

  Future<void> saveSavedJobs(Map<String, SavedJobStatus> map) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = map.map((k, v) => MapEntry(k, v.name));
      await prefs.setString(_savedJobsKey, jsonEncode(encoded));
    } catch (e, st) {
      AppLogger.error('LocalStorage', 'saveSavedJobs', 'Kayıtlı ilanlar yazılamadı', e, st);
    }
  }

  Future<String> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_themeModeKey) ?? 'system';
  }

  Future<void> saveThemeMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, mode);
  }

  Future<List<String>> loadFilterAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_alertsKey) ?? const [];
  }

  Future<void> saveFilterAlerts(List<String> alerts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_alertsKey, alerts);
  }
}
