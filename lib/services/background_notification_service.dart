import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';
import '../core/constants/app_enums.dart';
import '../data/models/job_application.dart';
import '../utils/language_manager.dart';
import 'local_cache_service.dart';
import 'notification_service.dart';

const String _kBackgroundNotifTaskName = 'appliqBackgroundNotifTask';
const String _kBackgroundNotifTaskTag = 'appliq_bg_notif';

/// Top-level callback Workmanager (wajib di luar class & diberi pragma vm:entry-point)
/// Berjalan di background isolate Android bahkan ketika aplikasi belum dibuka / sudah ditutup.
@pragma('vm:entry-point')
void appliqBackgroundDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == _kBackgroundNotifTaskName) {
      try {
        WidgetsFlutterBinding.ensureInitialized();
        await BackgroundNotificationService.runBackgroundCheck();
        return Future.value(true);
      } catch (e) {
        debugPrint('AppliQ BackgroundDispatcher error: $e');
        return Future.value(false);
      }
    }
    return Future.value(true);
  });
}

/// Service penjadwalan pengecekan notifikasi di background menggunakan Workmanager
/// (mengadaptasi arsitektur background task dari MyDuitGweh).
class BackgroundNotificationService {
  static bool _isInitialized = false;

  /// Inisialisasi Workmanager sekali saat startup aplikasi
  static Future<void> init() async {
    if (_isInitialized) return;
    if (!Platform.isAndroid) return;
    try {
      await Workmanager().initialize(
        appliqBackgroundDispatcher,
        isInDebugMode: false,
      );
      _isInitialized = true;
      debugPrint('BackgroundNotificationService: Workmanager initialized');
    } catch (e) {
      debugPrint('BackgroundNotificationService init error: $e');
    }
  }

  /// Daftarkan periodic task background setiap 6 jam (Android minimum 15 menit)
  /// agar pengingat follow-up & jadwal tetap berjalan tanpa perlu membuka app terlebih dahulu.
  static Future<void> schedulePeriodicCheck({int intervalHours = 6}) async {
    if (!Platform.isAndroid) return;
    try {
      if (!_isInitialized) await init();
      final effectiveMinutes = (intervalHours * 60).clamp(15, 1440);

      await Workmanager().registerPeriodicTask(
        _kBackgroundNotifTaskName,
        _kBackgroundNotifTaskName,
        tag: _kBackgroundNotifTaskTag,
        frequency: Duration(minutes: effectiveMinutes),
        existingWorkPolicy: ExistingWorkPolicy.keep,
        backoffPolicy: BackoffPolicy.exponential,
        backoffPolicyDelay: const Duration(minutes: 15),
      );
      debugPrint(
        'BackgroundNotificationService: Scheduled periodic check every $effectiveMinutes minutes',
      );
    } catch (e) {
      debugPrint('BackgroundNotificationService schedule error: $e');
    }
  }

  /// Batalkan background task (misalnya saat user menonaktifkan notifikasi / logout)
  static Future<void> cancelPeriodicCheck() async {
    if (!Platform.isAndroid) return;
    try {
      await Workmanager().cancelByTag(_kBackgroundNotifTaskTag);
      debugPrint('BackgroundNotificationService: Cancelled');
    } catch (e) {
      debugPrint('BackgroundNotificationService cancel error: $e');
    }
  }

  /// Logika utama yang dieksekusi di background isolate:
  /// 1. Baca snapshot lamaran & jadwal dari LocalCacheService (tanpa butuh jaringan/login ulang).
  /// 2. Cek lamaran tanpa respon >= 7 hari yang belum di-mark as read, tampilkan notifikasi di jam wajar (08:00-21:00).
  /// 3. Pastikan jadwal wawancara mendatang tetap terjadwal di AlarmManager.
  static Future<void> runBackgroundCheck() async {
    await LanguageManager.init();
    await NotificationService.instance.init();
    if (!await NotificationService.instance.isEnabled()) return;

    final userId = await LocalCacheService.getLastActiveUserId();
    if (userId == null || userId.isEmpty) return;

    final apps = await LocalCacheService.getApplications(userId) ?? [];
    final logs = await LocalCacheService.getLogs(userId) ?? [];
    if (apps.isEmpty) return;

    final now = DateTime.now();
    final readFollowUpIds =
        await NotificationService.instance.getReadFollowUpIds();

    // 1. Cek lamaran tanpa respon >= 7 hari yang belum ditandai dibaca
    final staleApps = apps.where((app) {
      if (readFollowUpIds.contains(app.id)) return false;
      if (app.status != ApplicationStatus.applied &&
          app.status != ApplicationStatus.noResponse) {
        return false;
      }
      return now.difference(app.appliedDate).inDays >= 7;
    }).toList();

    // Tampilkan notifikasi follow-up di jam aktif (08:00 - 21:00) agar tidak mengganggu tengah malam
    if (staleApps.isNotEmpty && now.hour >= 8 && now.hour <= 21) {
      await NotificationService.instance
          .checkAndShowFollowUpNotification(staleApps);
    }

    // 2. Pastikan jadwal wawancara mendatang tetap terjadwal
    final appMap = <String, JobApplication>{for (final a in apps) a.id: a};
    for (final log in logs) {
      if (log.scheduledAt != null && log.scheduledAt!.isAfter(now)) {
        final app = appMap[log.applicationId];
        if (app != null &&
            (app.status == ApplicationStatus.interview ||
                app.status == ApplicationStatus.applied)) {
          await NotificationService.instance.scheduleInterviewReminder(
            id: log.id.hashCode,
            company: app.companyName,
            position: app.positionTitle,
            stageName: log.stageName,
            scheduledAt: log.scheduledAt!,
            remindMinutesBefore: 60,
          );
        }
      }
    }
  }
}
