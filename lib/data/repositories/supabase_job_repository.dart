import 'dart:convert';
import '../../services/background_notification_service.dart';
import '../../services/company_logo_service.dart' show companyKey;
import '../../services/notification_service.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/app_enums.dart';
import '../models/application_log.dart';
import '../models/job_application.dart';
import '../models/user_profile.dart';
import '../models/user_resume.dart';
import '../../core/utils/network_helper.dart';
import '../../services/local_cache_service.dart';
import 'application_patch.dart';
import 'job_repository.dart';

class SupabaseJobRepository implements JobRepository {
  final SupabaseClient _supabase = Supabase.instance.client;
  final _dataChangeController = StreamController<void>.broadcast();

  // In-Memory Cache
  List<JobApplication>? _cachedApplications;
  UserProfile? _cachedProfile;
  UserResume? _cachedResume;
  final Map<String, List<ApplicationLog>> _cachedLogs = {};
  List<ApplicationLog>? _cachedAllLogs;
  Map<String, dynamic>? _cachedStats;

  // In-Flight Request Deduplication (mencegah request HTTP ganda saat startup)
  Future<List<JobApplication>>? _inFlightApplications;
  Future<List<ApplicationLog>>? _inFlightAllLogs;
  Future<UserProfile?>? _inFlightProfile;

  @override
  Stream<void> get dataChanges => _dataChangeController.stream;

  @override
  void notifyDataChanged() {
    if (!_dataChangeController.isClosed) {
      _dataChangeController.add(null);
    }
  }

  @override
  Future<UserProfile?> getCurrentUserProfile({bool forceRefresh = false}) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    if (!forceRefresh && _cachedProfile != null) {
      return _cachedProfile;
    }

    // Ambil dari local disk cache terlebih dahulu jika cache memori belum ada (Instant 0ms)
    if (!forceRefresh && _cachedProfile == null) {
      final diskProfile = await LocalCacheService.getUserProfile(user.id);
      if (diskProfile != null) {
        _cachedProfile = diskProfile;
        _syncProfileSilently(user);
        return _cachedProfile;
      }
    }

    if (_inFlightProfile != null) {
      return _inFlightProfile!;
    }

    _inFlightProfile = _fetchProfileOnline(user);
    try {
      final profile = await _inFlightProfile!;
      return profile;
    } finally {
      _inFlightProfile = null;
    }
  }

  Future<UserProfile?> _fetchProfileOnline(User user) async {
    try {
      final data = await NetworkHelper.runWithRetry(
        () => _supabase
            .from('profiles')
            .select()
            .eq('id', user.id)
            .maybeSingle(),
      );

      if (data != null) {
        final profile = UserProfile.fromJson(data);
        final googleAvatar = user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'] ?? '';
        _cachedProfile = profile.copyWith(
          avatarUrl: profile.avatarUrl.isNotEmpty ? profile.avatarUrl : googleAvatar,
        );
        await LocalCacheService.saveUserProfile(user.id, _cachedProfile!);
        return _cachedProfile;
      }

      _cachedProfile = UserProfile(
        id: user.id,
        email: user.email ?? '',
        fullName: user.userMetadata?['full_name'] ?? user.userMetadata?['name'] ?? 'Pengguna AppliQ',
        avatarUrl: user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'] ?? '',
      );
      await LocalCacheService.saveUserProfile(user.id, _cachedProfile!);
      return _cachedProfile;
    } catch (_) {
      if (_cachedProfile != null) return _cachedProfile;
      _cachedProfile = UserProfile(
        id: user.id,
        email: user.email ?? '',
        fullName: user.userMetadata?['full_name'] ?? user.userMetadata?['name'] ?? 'Pengguna AppliQ',
        avatarUrl: user.userMetadata?['avatar_url'] ?? user.userMetadata?['picture'] ?? '',
      );
      return _cachedProfile;
    }
  }

  void _syncProfileSilently(User user) {
    if (_inFlightProfile != null) return;
    _inFlightProfile = _fetchProfileOnline(user);
    _inFlightProfile!.then((_) {
      _inFlightProfile = null;
      notifyDataChanged();
    }).catchError((_) {
      _inFlightProfile = null;
    });
  }

  @override
  Future<UserProfile> updateUserProfile(UserProfile profile) async {
    _cachedProfile = profile;
    final user = _supabase.auth.currentUser;
    if (user != null) {
      await LocalCacheService.saveUserProfile(user.id, profile);
    }
    try {
      await NetworkHelper.runWithRetry(
        () => _supabase.from('profiles').upsert(profile.toJson()),
      );
    } catch (_) {}
    notifyDataChanged();
    return profile;
  }

  @override
  Future<void> deleteAccount() async {
    final user = _supabase.auth.currentUser;
    if (user != null) {
      try {
        // Coba panggil RPC SECURITY DEFINER delete_current_user untuk menghapus user dari auth.users
        // yang secara otomatis cascade ke public.profiles dan data turunan lainnya
        await _supabase.rpc('delete_current_user');
      } catch (e) {
        debugPrint('delete_current_user RPC not available, using fallback deletion: $e');
        try {
          await _supabase.from('user_resumes').delete().eq('user_id', user.id);
          await _supabase.from('application_logs').delete().eq('user_id', user.id);
          await _supabase.from('job_applications').delete().eq('user_id', user.id);
          await _supabase.from('profiles').delete().eq('id', user.id);
        } catch (innerError) {
          debugPrint('Error during manual account deletion fallback: $innerError');
        }
      }
    }
    _cachedApplications = null;
    _cachedResume = null;
    _cachedLogs.clear();
    _cachedAllLogs = null;
    _cachedStats = null;
    _inFlightApplications = null;
    _inFlightAllLogs = null;
    _inFlightProfile = null;
    await signOut();
  }

  @override
  Future<void> signInWithGoogle() async {
    final webClientId = AppConfig.googleWebClientId;
    final googleSignIn = GoogleSignIn(
      serverClientId: webClientId.isNotEmpty ? webClientId : null,
      scopes: ['email', 'profile', 'openid'],
    );

    // Reset session GoogleSignIn lokal agar selalu menampilkan dialog pilih akun (Account Picker)
    try {
      await googleSignIn.signOut();
    } catch (_) {}

    final googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      // Pengguna membatalkan dialog login
      return;
    }

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    final accessToken = googleAuth.accessToken;

    if (idToken == null) {
      // Jika idToken null (karena webClientId belum dikonfigurasi), fallback ke OAuth web
      await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: AppConfig.isSupabaseConfigured
            ? '${AppConfig.supabaseUrl}/auth/v1/callback'
            : null,
      );
      return;
    }

    await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
  }

  @override
  Future<void> signOut() async {
    _cachedApplications = null;
    _cachedProfile = null;
    _cachedResume = null;
    _cachedLogs.clear();
    _cachedAllLogs = null;
    _cachedStats = null;
    try {
      final googleSignIn = GoogleSignIn();
      await googleSignIn.signOut();
      await googleSignIn.disconnect();
    } catch (_) {}
    final userId = _supabase.auth.currentUser?.id;
    if (userId != null) {
      await LocalCacheService.clearUserCache(userId);
    }
    await BackgroundNotificationService.stop();
    await _supabase.auth.signOut();
    notifyDataChanged();
  }

  @override
  Stream<UserProfile?> get authStateChanges {
    return _supabase.auth.onAuthStateChange.asyncMap((event) async {
      final user = event.session?.user;
      if (user == null) {
        _cachedProfile = null;
        _cachedApplications = null;
        _cachedStats = null;
        _cachedLogs.clear();
        _cachedAllLogs = null;
        _inFlightApplications = null;
        _inFlightAllLogs = null;
        _inFlightProfile = null;
        return null;
      }
      return getCurrentUserProfile(forceRefresh: true);
    });
  }

  @override
  Future<List<JobApplication>> getApplications({bool forceRefresh = false}) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return [];

    if (!forceRefresh && _cachedApplications != null) {
      return _cachedApplications!;
    }

    // Ambil dari disk cache lebih dulu bila memori masih kosong (Instant Display 0ms)
    if (!forceRefresh && _cachedApplications == null) {
      final diskApps = await LocalCacheService.getApplications(userId);
      if (diskApps != null && diskApps.isNotEmpty) {
        _cachedApplications = diskApps;
        // Lakukan sinkronisasi online di latar belakang agar data tetap mutakhir tanpa menunggu
        _syncApplicationsSilently(userId);
        return _cachedApplications!;
      }
    }

    if (_inFlightApplications != null) {
      return _inFlightApplications!;
    }

    _inFlightApplications = _fetchApplicationsOnline(userId);
    try {
      final apps = await _inFlightApplications!;
      return apps;
    } finally {
      _inFlightApplications = null;
    }
  }

  Future<List<JobApplication>> _fetchApplicationsOnline(String userId) async {
    try {
      final response = await NetworkHelper.runWithRetry(
        () => _supabase
            .from('job_applications')
            .select()
            .eq('user_id', userId)
            .order('applied_date', ascending: false),
      );

      if (_supabase.auth.currentUser?.id != userId) return [];
      final apps = response.map(JobApplication.fromJson).toList();
      final legacy = await NotificationService.instance.getReadFollowUpIds();
      final pending = apps
          .where((app) => !app.followUpRead && legacy.contains(app.id))
          .map((app) => app.id)
          .toSet();
      if (pending.isNotEmpty && _supabase.auth.currentUser?.id == userId) {
        try {
          await _writeFollowUpReads(userId, pending);
          _applyFollowUpReads(apps, pending);
        } catch (_) {
          // Existing devices keep using their local marks until sync succeeds.
        }
      }
      if (_supabase.auth.currentUser?.id != userId) return [];
      _cachedApplications = apps;
      await LocalCacheService.saveApplications(userId, apps);
      unawaited(BackgroundNotificationService.sync());
      return _cachedApplications!;
    } catch (e) {
      // Jika offline atau jaringan terputus, fallback ke data cache lokal yang sudah ada
      if (_cachedApplications != null && _cachedApplications!.isNotEmpty) {
        return _cachedApplications!;
      }
      rethrow;
    }
  }

  void _syncApplicationsSilently(String userId) {
    if (_inFlightApplications != null) return;
    _inFlightApplications = _fetchApplicationsOnline(userId);
    _inFlightApplications!.then((_) {
      _inFlightApplications = null;
      notifyDataChanged();
    }).catchError((_) {
      _inFlightApplications = null;
    });
  }

  @override
  Future<JobApplication> createApplication(JobApplication application) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Pengguna belum terautentikasi');

    final cleanStatus = application.status.name.toLowerCase();
    final initialStages = <String>{'applied', cleanStatus};

    final insertData = {
      'user_id': userId,
      'company_name': application.companyName,
      'position_title': application.positionTitle,
      'location': application.location,
      'employment_type': application.employmentType.label,
      'work_system': application.workSystem.label,
      'job_portal': application.jobPortal.label,
      'job_portal_custom': application.jobPortalCustom,
      'job_url': application.jobUrl,
      'status': application.status.label,
      'applied_date': application.appliedDate.toIso8601String().split('T')[0],
      'salary_expectation': application.salaryExpectation,
      'salary_offered': application.salaryOffered,
      'notes': application.notes,
      'cv_file_url': application.cvFileUrl,
      'cv_file_name': application.cvFileName,
      'is_favorite': application.isFavorite,
      'reached_stages': initialStages.toList(),
    };

    final response = await _writeApplication(application, insertData, (data) =>
      _supabase.from('job_applications').insert(data).select().single());

    final result = JobApplication.fromJson(response);
    
    // Update memory & disk cache directly
    if (_cachedApplications != null) {
      _cachedApplications!.removeWhere((a) => a.id == result.id);
      _cachedApplications!.insert(0, result);
    } else {
      _cachedApplications = [result];
    }
    await LocalCacheService.saveApplications(userId, _cachedApplications!);
    _cachedStats = null;
    await BackgroundNotificationService.sync();
    notifyDataChanged();
    return result;
  }

  @override
  Future<JobApplication> updateApplication(
    JobApplication application, {
    required JobApplication original,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Pengguna belum terautentikasi');

    final patch = application.changesFrom(original);
    if (patch.isEmpty) return original;
    final response = await _diagnosePatch(
      'job_applications',
      patch,
      () => _writeApplication(
        application,
        patch,
        (data) => _supabase
            .from('job_applications')
            .update(data)
            .eq('id', application.id)
            .eq('user_id', userId)
            .select()
            .single(),
        isUpdate: true,
      ),
    );
    final saved = JobApplication.fromJson(response);
    final result = response.containsKey('reached_stages')
        ? saved
        : saved.copyWith(reachedStages: {
            ...application.reachedStages,
            'applied',
            saved.status.name.toLowerCase(),
          }.toList());

    // Update local & disk cache directly
    if (_cachedApplications != null) {
      final index = _cachedApplications!.indexWhere((a) => a.id == result.id);
      if (index != -1) {
        _cachedApplications![index] = result;
      } else {
        _cachedApplications!.insert(0, result);
      }
      await LocalCacheService.saveApplications(userId, _cachedApplications!);
    }
    _cachedStats = null;
    await BackgroundNotificationService.sync();
    notifyDataChanged();
    return result;
  }

  @override
  Future<String?> getCompanyAbout(JobApplication application) async {
    final row = await _supabase
        .from('job_applications')
        .select('company_profiles!job_applications_company_profile_fkey(about)')
        .eq('id', application.id)
        .eq('user_id', application.userId)
        .single();
    final company = row['company_profiles'] as Map<String, dynamic>?;
    return company?['about'] as String?;
  }

  @override
  Future<bool> setCompanyAboutIfEmpty(JobApplication application, String about) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null || userId != application.userId) {
      throw StateError('Account changed');
    }
    final row = await _supabase
        .from('job_applications')
        .select('company_id')
        .eq('id', application.id)
        .eq('user_id', userId)
        .single();
    final companyId = row['company_id'] as String;
    final updated = await _supabase
        .from('company_profiles')
        .update({'about': about})
        .eq('id', companyId)
        .eq('user_id', userId)
        .isFilter('about', null)
        .select('id')
        .maybeSingle();
    if (updated != null) {
      notifyDataChanged();
      return true;
    }
    return await getCompanyAbout(application) == about;
  }

  @override
  Future<void> renameCompany(List<JobApplication> roles, String name) =>
      editCompany(roles, name, about: null, updateAbout: false);

  @override
  Future<void> editCompany(
    List<JobApplication> roles,
    String name, {
    required String? about,
    required bool updateAbout,
  }) async {
    final original = roles.first;
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null || userId != original.userId) {
      throw StateError('Account changed');
    }
    final args = <String, dynamic>{
      'old_name': original.companyName,
      'new_name': name,
      'new_about': about,
      'update_about': updateAbout,
    };
    await _diagnosePatch('company_profiles', args, () async {
      await _supabase.rpc('edit_company_profile', params: args);
    }, operation: 'RPC edit_company_profile');

    if (_supabase.auth.currentUser?.id != userId) return;
    final apps = _cachedApplications;
    if (apps != null && name != original.companyName) {
      final oldKey = companyKey(original.companyName);
      for (var i = 0; i < apps.length; i++) {
        if (companyKey(apps[i].companyName) == oldKey) {
          apps[i] = apps[i].copyWith(companyName: name);
        }
      }
      await LocalCacheService.saveApplications(userId, apps);
      await BackgroundNotificationService.sync();
    }
    _cachedStats = null;
    notifyDataChanged();
  }

  @override
  Future<void> deleteApplication(String id) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    await NetworkHelper.runWithRetry(
      () => _supabase
          .from('job_applications')
          .delete()
          .eq('id', id)
          .eq('user_id', userId),
    );

    _cachedApplications?.removeWhere((a) => a.id == id);
    if (_cachedApplications != null) {
      await LocalCacheService.saveApplications(userId, _cachedApplications!);
    }
    _cachedLogs.remove(id);
    _cachedStats = null;
    await _persistAgenda(userId, removedApplication: id);
    notifyDataChanged();
  }

  final Set<String> _inFlightFavoriteToggles = {};

  // The fallback writer updates this request-local map in place, so a
  // rejection describes exactly the columns in the final attempted PATCH.
  Future<T> _diagnosePatch<T>(
    String table,
    Map<String, dynamic> patch,
    Future<T> Function() write, {
    String? operation,
  }) async {
    try {
      return await write();
    } on PostgrestException catch (error) {
      const publicFields = {
        'status', 'updated_at', 'work_system', 'employment_type', 'job_portal',
      };
      final safePayload = <String, dynamic>{};
      final privateValues = <String>{};
      for (final entry in patch.entries) {
        final value = entry.value;
        if (value == null || publicFields.contains(entry.key)) {
          safePayload[entry.key] = value;
        } else if (value is List) {
          safePayload[entry.key] = '[list]';
        } else {
          safePayload[entry.key] = value is num
              ? '[number]'
              : value is bool ? '[boolean]' : '[text]';
          if (value is! bool && value.toString().isNotEmpty) {
            privateValues.add(value.toString());
            if (value is double && value.isFinite) {
              privateValues.add(value.truncate().toString());
            }
          }
        }
      }
      String? sanitize(String? text) {
        if (text == null) return null;
        if (RegExp(r'(failing|violating) row|row contains',
                caseSensitive: false)
            .hasMatch(text)) {
          return '[row data hidden]';
        }
        var clean = text
            .replaceAllMapped(
              RegExp(r'(Key \([^)]+\)=)\([^\n]*\)', caseSensitive: false),
              (match) => '${match[1]}([hidden])',
            )
            .replaceAll(
              RegExp(
                r'\b[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\b',
                caseSensitive: false,
              ),
              '[id hidden]',
            )
            .replaceAll(
              RegExp(r'\b[^\s@]+@[^\s@]+\.[^\s@]+\b'),
              '[email hidden]',
            );
        clean = clean.replaceAll(RegExp(r'https?://[^\s]+'), '[link hidden]');
        for (final value in privateValues) {
          // A short note like "a" should not corrupt every word in the report.
          if (value.length < 4) {
            final token = RegExp(
              r'(^|\W)' + RegExp.escape(value) + r'(?=\W|$)',
            );
            clean = clean.replaceAllMapped(token, (m) => '${m[1]}[hidden]');
          } else {
            clean = clean.replaceAll(value, '[hidden]');
          }
        }
        return clean;
      }

      throw ApplicationWriteException(
        table: table,
        operation: operation,
        code: error.code,
        message: sanitize(error.message)!,
        details: sanitize(error.details?.toString()),
        hint: sanitize(error.hint),
        payload: jsonEncode(safePayload),
      );
    }
  }

  // Retry only the field reported by PostgreSQL. Older deployments may
  // lack an optional column or use different spellings for enum values.
  Future<T> _writeApplication<T>(
    JobApplication application,
    Map<String, dynamic> data,
    Future<T> Function(Map<String, dynamic>) write, {
    bool isUpdate = false,
  }) async {
    final legacyStatuses = ['No response', 'no_response', 'noresponse'].iterator;
    while (true) {
      try {
        return await NetworkHelper.runWithRetry(() => write(data));
      } on PostgrestException catch (error) {
        final message = error.message.toLowerCase();
        if (error.code == 'PGRST204' || error.code == '42703') {
          final missing = ['employment_type', 'reached_stages']
              .where(
                (column) => data.containsKey(column) &&
                    (message.contains("'$column'") ||
                        message.contains('"$column"')),
              )
              .firstOrNull;
          // Never report success by dropping an explicitly edited field.
          if (missing != null &&
              (!isUpdate ||
                  (missing == 'reached_stages' && data.containsKey('status')))) {
            data.remove(missing);
            continue;
          }
        }
        if (error.code == '22P02') {
          if (data.containsKey('status') &&
              message.contains('application_status_type') &&
              application.status == ApplicationStatus.noResponse &&
              legacyStatuses.moveNext()) {
            data['status'] = legacyStatuses.current;
            continue;
          }
          if (message.contains('work_system_type') &&
              data.containsKey('work_system') &&
              data['work_system'] != application.workSystem.legacyDbLabel) {
            data['work_system'] = application.workSystem.legacyDbLabel;
            continue;
          }
          if (message.contains('job_portal_type') &&
              data.containsKey('job_portal') &&
              data['job_portal'] != application.jobPortal.legacyDbLabel) {
            data['job_portal'] = application.jobPortal.legacyDbLabel;
            data['job_portal_custom'] =
                application.jobPortal.encodeFallbackCustom(application.jobPortalCustom);
            continue;
          }
        }
        rethrow;
      }
    }
  }

  @override
  Future<void> markFollowUpsAsRead(Iterable<String> ids) async {
    final read = ids.toSet();
    if (read.isEmpty) return;
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw StateError('No signed-in user');
    await _inFlightApplications;
    if (_supabase.auth.currentUser?.id != userId) {
      throw StateError('Account changed');
    }
    await _writeFollowUpReads(userId, read);
    if (_supabase.auth.currentUser?.id != userId) return;

    final apps = _cachedApplications;
    if (apps != null) {
      _applyFollowUpReads(apps, read);
      await LocalCacheService.saveApplications(userId, apps);
    }
    await NotificationService.instance.markAllFollowUpsAsRead(read);
    await BackgroundNotificationService.sync();
    notifyDataChanged();
  }

  Future<void> _writeFollowUpReads(String userId, Set<String> ids) async {
    final patch = {'follow_up_read': true};
    await _diagnosePatch('job_applications', patch, () async {
      await NetworkHelper.runWithRetry(() => _supabase
          .from('job_applications')
          .update(patch)
          .eq('user_id', userId)
          .inFilter('id', ids.toList()));
    });
  }

  void _applyFollowUpReads(List<JobApplication> apps, Set<String> ids) {
    for (var i = 0; i < apps.length; i++) {
      final app = apps[i];
      if (ids.contains(app.id) && !app.followUpRead) {
        apps[i] = app.copyWith(followUpRead: true);
      }
    }
  }

  @override
  Future<void> toggleFavorite(String id) async {
    if (_inFlightFavoriteToggles.contains(id)) return;
    _inFlightFavoriteToggles.add(id);

    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      // 1. Fetch current status directly from Supabase with user_id filter (defense-in-depth)
      final currentRes = await _supabase
          .from('job_applications')
          .select('is_favorite')
          .eq('id', id)
          .eq('user_id', userId)
          .maybeSingle();

      final bool currentFav = currentRes?['is_favorite'] == true ||
          currentRes?['is_favorite'] == 'true' ||
          currentRes?['is_favorite'] == 1;
      final bool newFavorite = !currentFav;

      final patch = {
        'is_favorite': newFavorite,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      await _diagnosePatch(
        'job_applications',
        patch,
        () => _supabase
            .from('job_applications')
            .update(patch)
            .eq('id', id)
            .eq('user_id', userId)
            .select('id')
            .single(),
      );

      // Update memory cache if present
      if (_cachedApplications != null) {
        final freshIndex = _cachedApplications!.indexWhere((a) => a.id == id);
        if (freshIndex != -1) {
          final existing = _cachedApplications![freshIndex];
          _cachedApplications![freshIndex] = existing.copyWith(
            isFavorite: newFavorite,
            updatedAt: DateTime.now(),
          );
        }
        final userId = _supabase.auth.currentUser?.id;
        if (userId != null) {
          await LocalCacheService.saveApplications(userId, _cachedApplications!);
        }
      }
      notifyDataChanged();
    } finally {
      _inFlightFavoriteToggles.remove(id);
    }
  }

  @override
  Future<List<ApplicationLog>> getApplicationLogs(String applicationId, {bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedLogs.containsKey(applicationId)) {
      return _cachedLogs[applicationId]!;
    }

    try {
      final response = await NetworkHelper.runWithRetry(
        () => _supabase
            .from('application_logs')
            .select()
            .eq('application_id', applicationId)
            .order('created_at', ascending: true),
      );

      final list = (response as List).map((json) => ApplicationLog.fromJson(json)).toList();
      _cachedLogs[applicationId] = list;
      return list;
    } catch (e) {
      if (_cachedLogs.containsKey(applicationId)) {
        return _cachedLogs[applicationId]!;
      }
      rethrow;
    }
  }

  @override
  Future<List<ApplicationLog>> getAllApplicationLogs({bool forceRefresh = false}) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return [];

    if (!forceRefresh && _cachedAllLogs != null) {
      return _cachedAllLogs!;
    }

    // Ambil dari disk cache bila memori kosong (Instant Display 0ms)
    if (!forceRefresh && _cachedAllLogs == null) {
      final diskLogs = await LocalCacheService.getLogs(userId);
      if (diskLogs != null && diskLogs.isNotEmpty) {
        _cachedAllLogs = diskLogs;
        for (var log in diskLogs) {
          _cachedLogs.putIfAbsent(log.applicationId, () => []).add(log);
        }
        _syncLogsSilently(userId);
        return _cachedAllLogs!;
      }
    }

    if (_inFlightAllLogs != null) {
      return _inFlightAllLogs!;
    }

    _inFlightAllLogs = _fetchAllLogsOnline(userId);
    try {
      final logs = await _inFlightAllLogs!;
      return logs;
    } finally {
      _inFlightAllLogs = null;
    }
  }

  Future<List<ApplicationLog>> _fetchAllLogsOnline(String userId) async {
    try {
      final response = await NetworkHelper.runWithRetry(
        () => _supabase
            .from('application_logs')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: true),
      );

      final list = (response as List).map((json) => ApplicationLog.fromJson(json)).toList();
      if (_supabase.auth.currentUser?.id != userId) return [];
      _cachedAllLogs = list;
      await LocalCacheService.saveLogs(userId, list);
      unawaited(BackgroundNotificationService.sync());

      // Populate individual application logs cache for instantaneous subsequent lookups
      _cachedLogs.clear();
      for (var log in list) {
        _cachedLogs.putIfAbsent(log.applicationId, () => []).add(log);
      }
      return list;
    } catch (_) {
      return _cachedAllLogs ?? [];
    }
  }

  void _syncLogsSilently(String userId) {
    if (_inFlightAllLogs != null) return;
    _inFlightAllLogs = _fetchAllLogsOnline(userId);
    _inFlightAllLogs!.then((_) {
      _inFlightAllLogs = null;
      notifyDataChanged();
    }).catchError((_) {
      _inFlightAllLogs = null;
    });
  }

  Future<void> _persistAgenda(
    String userId, {
    ApplicationLog? saved,
    String? removedLog,
    String? removedApplication,
  }) async {
    // A refresh started before this write can still return the previous agenda.
    // Apply the confirmed mutation last, before handing reminders to the OS.
    final refresh = _inFlightAllLogs;
    if (refresh != null) await refresh;
    if (_cachedAllLogs == null) {
      await getAllApplicationLogs(forceRefresh: true);
    }
    if (_supabase.auth.currentUser?.id != userId) return;
    final logs = _cachedAllLogs ?? await LocalCacheService.getLogs(userId) ?? <ApplicationLog>[];
    if (saved != null) {
      final index = logs.indexWhere((log) => log.id == saved.id);
      if (index < 0) {
        logs.add(saved);
      } else {
        logs[index] = saved;
      }
      _cachedLogs[saved.applicationId] =
          logs.where((log) => log.applicationId == saved.applicationId).toList();
    } else if (removedLog != null) {
      logs.removeWhere((log) => log.id == removedLog);
      for (final list in _cachedLogs.values) {
        list.removeWhere((log) => log.id == removedLog);
      }
    } else if (removedApplication != null) {
      logs.removeWhere((log) => log.applicationId == removedApplication);
      _cachedLogs.remove(removedApplication);
    }
    if (_supabase.auth.currentUser?.id != userId) return;
    await LocalCacheService.saveLogs(userId, logs);
    await BackgroundNotificationService.sync();
  }

  @override
  Future<ApplicationLog> createApplicationLog(ApplicationLog log) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Pengguna belum terautentikasi');

    final json = log.toJson()..['user_id'] = userId;
    json.remove('id');

    final response = await _supabase
        .from('application_logs')
        .insert(json)
        .select()
        .maybeSingle();

    final result = response != null ? ApplicationLog.fromJson(response) : log;
    _cachedStats = null;
    await _persistAgenda(userId, saved: result);
    notifyDataChanged();
    return result;
  }

  @override
  Future<ApplicationLog> updateApplicationLog(
    ApplicationLog log, {
    required ApplicationLog original,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) throw Exception('Pengguna belum terautentikasi');

    final patch = log.changesFrom(original);
    if (patch.isEmpty) return original;
    final response = await _diagnosePatch(
      'application_logs',
      patch,
      () => _supabase
          .from('application_logs')
          .update(patch)
          .eq('id', log.id)
          .eq('user_id', userId)
          .select()
          .single(),
    );
    final result = ApplicationLog.fromJson(response);
    await _persistAgenda(userId, saved: result);
    notifyDataChanged();
    return result;
  }

  @override
  Future<void> deleteApplicationLog(String id) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    await _supabase
        .from('application_logs')
        .delete()
        .eq('id', id)
        .eq('user_id', userId);

    await _persistAgenda(userId, removedLog: id);
    notifyDataChanged();
  }

  @override
  Future<Map<String, dynamic>> getDashboardStats({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedStats != null) {
      return _cachedStats!;
    }

    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return {};

    final apps = await getApplications(forceRefresh: forceRefresh);

    final total = apps.length;
    final applied = apps.where((a) => a.status == ApplicationStatus.applied).length;
    final interview = apps.where((a) => a.status == ApplicationStatus.interview).length;
    final offering = apps.where((a) => a.status == ApplicationStatus.offering).length;
    final accepted = apps.where((a) => a.status == ApplicationStatus.accepted).length;
    final rejected = apps.where((a) => a.status == ApplicationStatus.rejected).length;
    final noResponse = apps.where((a) => a.status == ApplicationStatus.noResponse).length;

    // Histori tahap yang pernah dicapai (Disimpan online di Supabase reached_stages)
    final totalInterview = apps.where((a) =>
        a.reachedStages.contains('interview') ||
        a.status == ApplicationStatus.interview).length;

    final totalOffering = apps.where((a) =>
        a.reachedStages.contains('offering') ||
        a.status == ApplicationStatus.offering).length;

    final totalAccepted = apps.where((a) =>
        a.reachedStages.contains('accepted') ||
        a.status == ApplicationStatus.accepted).length;

    final byWorkSystem = <String, int>{};
    for (var app in apps) {
      byWorkSystem[app.workSystem.label] = (byWorkSystem[app.workSystem.label] ?? 0) + 1;
    }

    final byPortal = <String, int>{};
    for (var app in apps) {
      final portalName = app.jobPortal.label == 'Lainnya' && app.jobPortalCustom != null
          ? app.jobPortalCustom!
          : app.jobPortal.label;
      byPortal[portalName] = (byPortal[portalName] ?? 0) + 1;
    }

    _cachedStats = {
      'total_applications': total,
      'applied_count': applied,
      'interview_count': interview,
      'offering_count': offering,
      'accepted_count': accepted,
      'rejected_count': rejected,
      'no_response_count': noResponse,
      'total_interview_count': totalInterview,
      'total_offering_count': totalOffering,
      'total_accepted_count': totalAccepted,
      'interview_funnel_count': totalInterview,
      'offering_funnel_count': totalOffering,
      'by_work_system': byWorkSystem,
      'by_portal': byPortal,
    };

    return _cachedStats!;
  }

  @override
  Future<UserResume?> getUserResume({bool forceRefresh = false}) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    if (!forceRefresh && _cachedResume != null) {
      return _cachedResume;
    }

    try {
      final data = await _supabase
          .from('user_resumes')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (data != null) {
        _cachedResume = UserResume.fromJson(data);
        return _cachedResume;
      }

      // If no resume in Supabase yet, populate initial template with user's profile info
      final profile = await getCurrentUserProfile();
      _cachedResume = UserResume.empty(
        user.id,
        fullName: profile?.fullName ?? user.userMetadata?['full_name'] ?? user.userMetadata?['name'] ?? '',
        email: user.email ?? profile?.email ?? '',
        phone: profile?.phoneNumber ?? '',
      );
      return _cachedResume;
    } catch (_) {
      // Fallback
      final profile = await getCurrentUserProfile();
      _cachedResume = UserResume.empty(
        user.id,
        fullName: profile?.fullName ?? '',
        email: user.email ?? '',
        phone: profile?.phoneNumber ?? '',
      );
      return _cachedResume;
    }
  }

  @override
  Future<UserResume> saveUserResume(UserResume resume) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('Pengguna belum terautentikasi');

    final json = resume.toJson();
    json['user_id'] = user.id;
    if (json['id'] == null || (json['id'] as String).isEmpty) {
      json.remove('id');
    }

    try {
      final response = await _supabase
          .from('user_resumes')
          .upsert(json, onConflict: 'user_id')
          .select()
          .single();

      _cachedResume = UserResume.fromJson(response);
    } catch (e) {
      // Offline fallback: keep in memory so input isn't lost during session
      _cachedResume = resume.copyWith(userId: user.id);
      debugPrint('Error saving resume to Supabase: $e');
      rethrow;
    }

    notifyDataChanged();
    return _cachedResume!;
  }
}
