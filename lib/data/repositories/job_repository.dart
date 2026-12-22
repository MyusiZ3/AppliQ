import '../models/job_application.dart';
import '../models/application_log.dart';
import '../models/user_profile.dart';
import '../models/user_resume.dart';

abstract class JobRepository {
  // Auth & Profile
  Future<UserProfile?> getCurrentUserProfile({bool forceRefresh = false});
  Future<UserProfile> updateUserProfile(UserProfile profile);
  Future<void> deleteAccount();
  Future<void> signInWithGoogle();
  Future<void> signOut();
  Stream<UserProfile?> get authStateChanges;

  // Applications
  Future<List<JobApplication>> getApplications({bool forceRefresh = false});
  Future<JobApplication> createApplication(JobApplication application);
  Future<JobApplication> updateApplication(
    JobApplication application, {
    required JobApplication original,
  });
  Future<void> renameCompany(List<JobApplication> roles,String name);
  Future<String?> getCompanyAbout(JobApplication application);
  Future<bool> setCompanyAboutIfEmpty(JobApplication application, String about);
  Future<void> editCompany(
    List<JobApplication> roles,
    String name, {
    required String? about,
    required bool updateAbout,
  });
  Future<void> deleteApplication(String id);
  Future<void> toggleFavorite(String id);
  Future<void> markFollowUpsAsRead(Iterable<String> ids);

  // Application Logs (Stages)
  Future<List<ApplicationLog>> getApplicationLogs(String applicationId, {bool forceRefresh = false});
  Future<List<ApplicationLog>> getAllApplicationLogs({bool forceRefresh = false});
  Future<ApplicationLog> createApplicationLog(ApplicationLog log);
  Future<ApplicationLog> updateApplicationLog(
    ApplicationLog log, {
    required ApplicationLog original,
  });
  Future<void> deleteApplicationLog(String id);

  // Stats / Dashboard
  Future<Map<String, dynamic>> getDashboardStats({bool forceRefresh = false});

  // User Resume / CV & Cover Letter Data
  Future<UserResume?> getUserResume({bool forceRefresh = false});
  Future<UserResume> saveUserResume(UserResume resume);

  // Reactive Data Stream
  Stream<void> get dataChanges;
  void notifyDataChanged();
}

/// Details from a rejected edit, without the row filters or raw form data.
class ApplicationWriteException implements Exception {
  const ApplicationWriteException({
    required this.table,
    this.operation,
    required this.code,
    required this.message,
    required this.details,
    required this.hint,
    required this.payload,
  });

  final String table;
  final String? operation;
  final String? code;
  final String message;
  final String? details;
  final String? hint;
  final String payload;
}
