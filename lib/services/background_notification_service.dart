import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/app_config.dart';
import '../data/models/application_log.dart';
import 'package:flutter/widgets.dart';
import 'package:workmanager/workmanager.dart';
import '../core/constants/app_enums.dart';
import '../data/models/job_application.dart';
import '../utils/language_manager.dart';
import 'local_cache_service.dart';
import 'notification_service.dart';

const String _kBackgroundNotifTaskName = 'appliqBackgroundNotifTask';
const String _repairTask = 'appliqReminderRepair';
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
  static const _sessionOwnerKey = 'appliq_reminder_session_owner';

  static Future<void> setSessionOwner(String? userId) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;

    var changed = false;
    _queue = _queue.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.reload();
        final owner = prefs.getString(_sessionOwnerKey);
        if (userId != null && owner == userId) return;
        await prefs.remove(_sessionOwnerKey);
        await cancelPeriodicCheck();
        await NotificationService.instance.cancelAll();
        if (userId != null) await prefs.setString(_sessionOwnerKey, userId);
        changed = true;
      } catch (_) {
        debugPrint('Could not update the reminder session owner');
      }
    });
    await _queue;
    if (changed && userId != null && await _readSessionOwner() == userId) {
      // Rebuild reminders without blocking startup on plugin work.
      unawaited(schedulePeriodicCheck());
      unawaited(sync(repair: true));
    }
  }

  // The background isolate reads the same persisted session as Supabase
  // without refreshing tokens or contacting the server. A token expiring
  // while the device is offline does not, by itself, switch the account.
  static Future<String?> _readSessionOwner() async {
    try {
      if (!AppConfig.isSupabaseConfigured) return null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final owner = prefs.getString(_sessionOwnerKey);
      final raw = prefs.getString(AppConfig.supabaseSessionKey);
      if (owner == null || raw == null) return null;
      final session = Session.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      return session?.user.id == owner ? owner : null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> _scheduleForOwner(
    String userId,
    int id,
    String payload,
    Future<bool> Function() schedule,
  ) async {
    if (await _readSessionOwner() != userId) return true;
    final scheduled = await schedule();
    if (scheduled && await _readSessionOwner() != userId) {
      final service = NotificationService.instance;
      if ((await service.pending()).any(
        (item) => item.id == id && item.payload == payload,
      )) {
        await service.cancelNotification(id);
      }
    }
    return scheduled;
  }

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
    if (!Platform.isAndroid || await _readSessionOwner() == null) return;
    try {
      if (!_isInitialized) await init();
      final effectiveMinutes = (intervalHours * 60).clamp(15, 1440);

      await Workmanager().registerPeriodicTask(
        _kBackgroundNotifTaskName,
        _kBackgroundNotifTaskName,
        tag: _kBackgroundNotifTaskTag,
        frequency: Duration(minutes: effectiveMinutes),
        initialDelay: const Duration(minutes: 15),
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

  // Serialize changes so that a slow sync cannot restore an older schedule.
  static Future<void> _queue = Future.value();

  static Future<void> sync({bool repair = false}) {
    if (!Platform.isAndroid && !Platform.isIOS) return Future.value();
    return _queue = _queue.then((_) async {
      try {
        await _reconcile(repair: repair && Platform.isAndroid);
      } catch (error) {
        debugPrint('Reminder sync: $error');
        if (!Platform.isAndroid || await _readSessionOwner() == null) return;
        // The user may close the app immediately after saving an agenda.
        try {
          if (!_isInitialized) await init();
          await Workmanager().registerOneOffTask(
            _repairTask,
            _kBackgroundNotifTaskName,
            tag: _kBackgroundNotifTaskTag,
            initialDelay: const Duration(minutes: 1),
            existingWorkPolicy: ExistingWorkPolicy.keep,
            backoffPolicy: BackoffPolicy.exponential,
            backoffPolicyDelay: const Duration(minutes: 1),
          );
        } catch (error) {
          debugPrint('Reminder retry registration: $error');
        }
      }
    });
  }

  static Future<void> stop() async {
    await _queue;
    await cancelPeriodicCheck();
    await NotificationService.instance.cancelAll();
  }

  static Future<void> runBackgroundCheck() async {
    await AppConfig.initialize();
    if (!AppConfig.isSupabaseConfigured) return;
    if (await _readSessionOwner() == null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      if (prefs.getString(AppConfig.supabaseSessionKey) == null) {
        await NotificationService.instance.init();
        // A different isolate may have signed in during plugin initialization.
        await prefs.reload();
        if (prefs.getString(AppConfig.supabaseSessionKey) == null) {
          await NotificationService.instance.cancelAll();
        }
      }
      return;
    }
    await LanguageManager.init();
    NotificationService.instance.invalidateEnabledCache();
    // On Android pendingNotificationRequests reads a plugin cache, not
    // AlarmManager. Re-register future alarms under the same IDs to repair
    // alarms lost by the OS without duplicating them.
    await _reconcile(repair: true);
  }

  static Future<void> _reconcile({required bool repair}) async {
    var failed = false;
    final service = NotificationService.instance;
    await service.init();
    if (!service.isInitialized) throw StateError('Notification setup failed');
    if (!await service.isEnabled() || !await service.hasPermission()) return;
    final user = await _readSessionOwner();
    if (user == null) return;
    final apps = await LocalCacheService.getApplications(user);
    if (apps == null) return;
    final logs = await LocalCacheService.getLogs(user);
    final now = DateTime.now();
    final read = await service.getReadFollowUpIds();
    final pending = {
      for (final item in await service.pending()) item.id: item.payload
    };
    final byId = {for (final app in apps) app.id: app};
    final stale = <JobApplication>[];
    for (final app in apps) {
      if (app.followUpRead || read.contains(app.id) || !needsFollowUp(app)) {
        continue;
      }
      final target = followUpTime(app.appliedDate);
      final id = 'followup_${app.id}'.hashCode;
      if (!target.isAfter(now)) {
        // Leave a due alarm in place while Android is still delivering it.
        if (now.difference(target) < const Duration(hours: 1)) {
          pending.remove(id);
        }
        stale.add(app);
        continue;
      }
      final payload = jsonEncode([
        'followup',
        user,
        app.id,
        target.millisecondsSinceEpoch,
        app.companyName,
        app.positionTitle,
        LanguageManager.current.name
      ]);
      if (pending.remove(id) == payload && !repair) continue;
      final scheduled = await _scheduleForOwner(
        user,
        id,
        payload,
        () => service.scheduleFollowUpReminder(
          id: id,
          company: app.companyName,
          position: app.positionTitle,
          targetDate: target,
          applicationId: app.id,
          payload: payload,
        ),
      );
      if (!scheduled) failed = true;
    }
    final digest = pending.remove(8888);
    if (stale.isNotEmpty) {
      final company = stale.first.companyName;
      final payload = jsonEncode([
        'digest',
        user,
        stale.length,
        company,
        LanguageManager.current.name
      ]);
      // Do not replace today's digest while an inexact alarm is due.
      if (digest == null || (now.hour != 9 && (digest != payload || repair))) {
        final first =
            DateTime(now.year, now.month, now.day + (now.hour >= 9 ? 1 : 0), 9);
        final scheduled = await _scheduleForOwner(
          user,
          8888,
          payload,
          () => service.scheduleDigest(first, stale.length, company, payload),
        );
        if (!scheduled) failed = true;
      }
    } else if (digest != null && await _readSessionOwner() == user) {
      await service.cancelNotification(8888);
    }
    if (logs != null) {
      for (final log in logs) {
        final app = byId[log.applicationId];
        if (app == null || !hasAgenda(app, log, now)) continue;
        final date = log.scheduledAt!;
        final id = log.id.hashCode;
        final payload = jsonEncode([
          'agenda',
          user,
          log.id,
          date.millisecondsSinceEpoch,
          app.companyName,
          app.positionTitle,
          log.stageName,
          LanguageManager.current.name
        ]);
        final sameAlarm = pending[id] == payload;
        if (sameAlarm) {
          pending.remove(id);
          if (!repair) continue;
        }
        final lead = reminderMinutes(date, now);
        if (lead == null) continue;
        // Remember the selected lead even after delivery to avoid a second
        // reminder on refresh when the event is less than an hour away.
        final prefs = await SharedPreferences.getInstance();
        final key = 'agenda_lead_$id';
        final stamp = date.millisecondsSinceEpoch;
        final saved = prefs.getStringList(key);
        final minutes =
            saved != null && saved.length == 2 && saved.first == '$stamp'
                ? int.tryParse(saved.last) ?? lead
                : lead;
        if (!date.subtract(Duration(minutes: minutes)).isAfter(now)) continue;
        pending.remove(id);
        final scheduled = await _scheduleForOwner(
          user,
          id,
          payload,
          () => service.scheduleInterviewReminder(
            id: id,
            company: app.companyName,
            position: app.positionTitle,
            stageName: log.stageName,
            scheduledAt: date,
            remindMinutesBefore: minutes,
            payload: payload,
          ),
        );
        if (scheduled) {
          await prefs.setStringList(key, ['$stamp', '$minutes']);
        } else {
          failed = true;
        }
      }
      // This plugin is used only for agendas and follow-ups, including
      // pre-upgrade alarms that did not yet have a payload.
      for (final id in pending.keys) {
        if (await _readSessionOwner() != user) break;
        await service.cancelNotification(id);
      }
    }
    // Finish the rest of the batch before asking WorkManager to retry.
    if (failed) throw StateError('Could not register all reminders');
  }

  static bool needsFollowUp(JobApplication app) =>
      app.status == ApplicationStatus.applied ||
      app.status == ApplicationStatus.noResponse;

  static DateTime followUpTime(DateTime applied) =>
      DateTime(applied.year, applied.month, applied.day + 7, 9);

  static bool hasAgenda(JobApplication app, ApplicationLog log, DateTime now) =>
      (app.status == ApplicationStatus.interview ||
          app.status == ApplicationStatus.applied ||
          app.status == ApplicationStatus.offering) &&
      log.scheduledAt?.isAfter(now) == true;

  static int? reminderMinutes(DateTime date, DateTime now) {
    for (final minutes in [60, 15, 5, 1]) {
      if (date.subtract(Duration(minutes: minutes)).isAfter(now)) {
        return minutes;
      }
    }
    return null;
  }
}
