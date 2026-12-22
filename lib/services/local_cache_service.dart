import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/application_log.dart';
import '../data/models/job_application.dart';
import '../data/models/user_profile.dart';

/// Service penyimpanan cache lokal di perangkat (Offline-First persistence).
/// Menggunakan SharedPreferences untuk menyimpan snapshot data terakhir agar
/// aplikasi tetap dapat dibuka instan dan menampilkan data saat tanpa koneksi internet.
class LocalCacheService {
  static const String _prefixApps = 'appliq_cache_apps_';
  static const String _prefixProfile = 'appliq_cache_profile_';
  static const String _prefixLogs = 'appliq_cache_logs_';
  static const String _prefixStats = 'appliq_cache_stats_';
  static const String _keyDraftForm = 'appliq_draft_application_form';
  static const String _keyLastActiveUserId = 'appliq_last_active_user_id';

  static Future<void> saveLastActiveUserId(String userId) async {
    try {
      if (userId.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyLastActiveUserId, userId);
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.saveLastActiveUserId error: $e');
    }
  }

  static Future<String?> getLastActiveUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_keyLastActiveUserId);
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.getLastActiveUserId error: $e');
      return null;
    }
  }

  // --- JOB APPLICATIONS CACHE ---
  static Future<void> saveApplications(String userId, List<JobApplication> apps) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = apps.map((app) => app.toJson()).toList();
      await prefs.setString('$_prefixApps$userId', jsonEncode(jsonList));
      await prefs.setString(_keyLastActiveUserId, userId);
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.saveApplications error: $e');
    }
  }

  static Future<List<JobApplication>?> getApplications(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefixApps$userId');
      if (raw == null || raw.isEmpty) return null;

      final dynamic decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((item) => JobApplication.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.getApplications error: $e');
    }
    return null;
  }

  // --- USER PROFILE CACHE ---
  static Future<void> saveUserProfile(String userId, UserProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefixProfile$userId', jsonEncode(profile.toJson()));
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.saveUserProfile error: $e');
    }
  }

  static Future<UserProfile?> getUserProfile(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefixProfile$userId');
      if (raw == null || raw.isEmpty) return null;

      final dynamic decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UserProfile.fromJson(decoded);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.getUserProfile error: $e');
    }
    return null;
  }

  // --- APPLICATION LOGS CACHE ---
  static Future<void> saveLogs(String userId, List<ApplicationLog> logs) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = logs.map((log) => log.toJson()).toList();
      await prefs.setString('$_prefixLogs$userId', jsonEncode(jsonList));
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.saveLogs error: $e');
    }
  }

  static Future<List<ApplicationLog>?> getLogs(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefixLogs$userId');
      if (raw == null || raw.isEmpty) return null;

      final dynamic decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((item) => ApplicationLog.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.getLogs error: $e');
    }
    return null;
  }

  // --- DASHBOARD STATS CACHE ---
  static Future<void> saveStats(String userId, Map<String, dynamic> stats) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefixStats$userId', jsonEncode(stats));
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.saveStats error: $e');
    }
  }

  static Future<Map<String, dynamic>?> getStats(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefixStats$userId');
      if (raw == null || raw.isEmpty) return null;

      final dynamic decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.getStats error: $e');
    }
    return null;
  }

  // --- FORM DRAFT (Proteksi ketikan formulir) ---
  static String _draftKey(String userId) => '${_keyDraftForm}_$userId';

  static Future<void> saveFormDraft(
    Map<String, dynamic> data, {
    required String userId,
  }) async {
    if (userId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyDraftForm);
      await prefs.setString(_draftKey(userId), jsonEncode(data));
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.saveFormDraft error: $e');
    }
  }

  static Future<Map<String, dynamic>?> getFormDraft({
    required String userId,
  }) async {
    if (userId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      // Old drafts have no verified owner and cannot be restored safely.
      await prefs.remove(_keyDraftForm);
      final raw = prefs.getString(_draftKey(userId));
      if (raw == null) return null;

      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.getFormDraft error: $e');
      return null;
    }
  }

  static Future<void> clearFormDraft({required String userId}) async {
    if (userId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey(userId));
      await prefs.remove(_keyDraftForm);
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.clearFormDraft error: $e');
    }
  }

  // --- CLEAR USER CACHE (Saat Logout) ---
  static Future<void> clearUserCache(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getString(_keyLastActiveUserId) == userId) await prefs.remove(_keyLastActiveUserId);
      await prefs.remove('$_prefixApps$userId');
      await prefs.remove('$_prefixProfile$userId');
      await prefs.remove('$_prefixLogs$userId');
      await prefs.remove('$_prefixStats$userId');
      await prefs.remove('appliq_cache_milestones_$userId');
      await prefs.remove('${_keyDraftForm}_$userId');
      await prefs.remove(_keyDraftForm);
    } catch (e) {
      if (kDebugMode) debugPrint('LocalCacheService.clearUserCache error: $e');
    }
  }
}
