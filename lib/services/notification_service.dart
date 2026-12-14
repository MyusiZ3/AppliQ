import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../utils/language_manager.dart';

class _NotifLocalization {
  static AppLanguage get _lang => LanguageManager.current;

  static String defaultStageName() {
    switch (_lang) {
      case AppLanguage.en:
        return 'Interview';
      case AppLanguage.ja:
        return '面接';
      case AppLanguage.ko:
        return '면접';
      case AppLanguage.id:
        return 'Wawancara';
    }
  }

  static String reminderLabel(int minutes) {
    final isHour = minutes >= 60;
    final val = isHour ? minutes ~/ 60 : minutes;
    switch (_lang) {
      case AppLanguage.en:
        return isHour
            ? '$val hour${val == 1 ? '' : 's'}'
            : '$val minute${val == 1 ? '' : 's'}';
      case AppLanguage.ja:
        return isHour ? '$val時間' : '$val分';
      case AppLanguage.ko:
        return isHour ? '$val시간' : '$val분';
      case AppLanguage.id:
        return isHour ? '$val jam' : '$val menit';
    }
  }

  static String interviewTitle(String stage, String company) {
    switch (_lang) {
      case AppLanguage.en:
        return '$stage Reminder • $company';
      case AppLanguage.ja:
        return '$stageリマインダー • $company';
      case AppLanguage.ko:
        return '$stage 알림 • $company';
      case AppLanguage.id:
        return 'Pengingat $stage • $company';
    }
  }

  static String interviewBody(String stage, String position, String timeLabel) {
    switch (_lang) {
      case AppLanguage.en:
        return 'Your $stage for $position starts in $timeLabel. Prepare your documents and give your best!';
      case AppLanguage.ja:
        return '$positionの$stageが$timeLabel後に始まります。書類を準備してベストを尽くしましょう！';
      case AppLanguage.ko:
        return '$position 포지션의 $stage 일정이 $timeLabel 후에 시작됩니다. 서류를 준비하고 최선을 다하세요!';
      case AppLanguage.id:
        return 'Agenda $stage untuk posisi $position akan dimulai dalam $timeLabel. Siapkan berkas dan performa terbaikmu!';
    }
  }

  static String followUpSingleTitle(String company) {
    switch (_lang) {
      case AppLanguage.en:
        return 'Follow-up Needed • $company';
      case AppLanguage.ja:
        return 'フォローアップ推奨 • $company';
      case AppLanguage.ko:
        return '팔로업 권장 • $company';
      case AppLanguage.id:
        return 'Perlu Follow-up • $company';
    }
  }

  static String followUpSingleBody(String position) {
    switch (_lang) {
      case AppLanguage.en:
        return 'Your application for $position has had no response for 7 days. Open AppliQ for ready-to-use HR templates!';
      case AppLanguage.ja:
        return '$positionへの応募から7日間返信がありません。AppliQで採用担当者向けテンプレートを確認しましょう！';
      case AppLanguage.ko:
        return '$position 지원 후 7일간 응답이 없습니다. AppliQ에서 인사팀 메시지 템플릿을 확인해 보세요!';
      case AppLanguage.id:
        return 'Lamaran untuk posisi $position sudah 7 hari tanpa kabar. Yuk buka AppliQ untuk template pesan HR!';
    }
  }

  static String followUpSummaryTitle(int count) {
    switch (_lang) {
      case AppLanguage.en:
        return 'Follow-up Needed ($count Application${count == 1 ? '' : 's'})';
      case AppLanguage.ja:
        return 'フォローアップ推奨 ($count件の応募)';
      case AppLanguage.ko:
        return '팔로업 권장 ($count건의 지원)';
      case AppLanguage.id:
        return 'Perlu Follow-up ($count Lamaran)';
    }
  }

  static String followUpSummaryBody(int count, String company) {
    switch (_lang) {
      case AppLanguage.en:
        return count == 1
            ? 'Your application at $company has had no response for > 7 days. Send a follow-up message to HR!'
            : '$count applications including $company have had no response for > 7 days. Open AppliQ for HR templates!';
      case AppLanguage.ja:
        return count == 1
            ? '$companyへの応募が7日以上返信待ちです。採用担当者にフォローアップを送りましょう！'
            : '$companyを含む$count件の応募が7日以上返信待ちです。AppliQでテンプレートを確認しましょう！';
      case AppLanguage.ko:
        return count == 1
            ? '$company 지원이 7일 이상 응답 대기 중입니다. 인사팀에 팔로업 메시지를 보내보세요!'
            : '$company 포함 $count건의 지원이 7일 이상 응답 대기 중입니다. AppliQ에서 메시지 템플릿을 확인하세요!';
      case AppLanguage.id:
        return count == 1
            ? 'Lamaran di $company sudah > 7 hari tanpa kabar. Yuk kirim pesan follow-up ke HR!'
            : '$count lamaran termasuk di $company sudah > 7 hari tanpa kabar. Buka AppliQ untuk template pesan!';
    }
  }
}

class NotificationService {
  NotificationService._internal();
  static final NotificationService instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String _scheduleChannelId = 'appliq_schedules_v2';
  static const String _scheduleChannelName = 'Pengingat Jadwal & Interview';
  static const String _scheduleChannelDescription =
      'Notifikasi pengingat jadwal wawancara, tes kerja, dan agenda lamaran.';

  static const String _followUpChannelId = 'appliq_followup_v2';
  static const String _followUpChannelName = 'Pengingat Follow-up Lamaran';
  static const String _followUpChannelDescription =
      'Notifikasi pengingat follow-up lamaran (> 7 hari) dengan nada dering khusus.';

  static const String _soundResourceName = 'followup_alert';
  static const String _iconResourceName = 'ic_notification';
  static const String _readFollowUpIdsKey = 'dismissed_followup_app_ids';

  bool _isInitialized = false;
  bool? _cachedIsEnabled;
  tz.Location? _cachedLocation;

  tz.Location _getLocation() {
    if (_cachedLocation != null) return _cachedLocation!;
    try {
      _cachedLocation = tz.local;
    } catch (_) {
      try {
        _cachedLocation = tz.getLocation('Asia/Jakarta');
      } catch (_) {
        _cachedLocation = tz.UTC;
      }
    }
    return _cachedLocation!;
  }

  /// Inisialisasi zona waktu perangkat (seperti MyDuitGweh) agar alarm background tepat waktu
  Future<void> _initLocalTimezone() async {
    tz.initializeTimeZones();
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      if (timeZoneName.isNotEmpty) {
        final loc = tz.getLocation(timeZoneName);
        tz.setLocalLocation(loc);
        _cachedLocation = loc;
        debugPrint('NotificationService: Timezone initialized to $timeZoneName');
        return;
      }
    } catch (e) {
      debugPrint('NotificationService: Timezone init error: $e');
    }

    // Fallback ke Asia/Jakarta jika gagal deteksi otomatis
    try {
      final loc = tz.getLocation('Asia/Jakarta');
      tz.setLocalLocation(loc);
      _cachedLocation = loc;
      debugPrint('NotificationService: Fallback timezone to Asia/Jakarta');
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
      _cachedLocation = tz.UTC;
      debugPrint('NotificationService: Final fallback timezone to UTC');
    }
  }

  /// Cek izin exact alarm di Android 12+ agar zonedSchedule tidak gagal diam-diam
  Future<AndroidScheduleMode> _resolveScheduleMode() async {
    if (!Platform.isAndroid) return AndroidScheduleMode.exactAllowWhileIdle;
    try {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      final bool? canScheduleExact =
          await androidPlugin?.canScheduleExactNotifications();
      if (canScheduleExact == false) {
        return AndroidScheduleMode.inexactAllowWhileIdle;
      }
    } catch (e) {
      debugPrint('NotificationService: canScheduleExact check failed: $e');
    }
    return AndroidScheduleMode.exactAllowWhileIdle;
  }

  /// Invalidate cache status pengingat saat user mengubah di profil
  void invalidateEnabledCache() {
    _cachedIsEnabled = null;
  }

  /// Cek apakah notifikasi diizinkan oleh user di pengaturan profil
  Future<bool> isEnabled() async {
    if (_cachedIsEnabled != null) return _cachedIsEnabled!;
    try {
      final prefs = await SharedPreferences.getInstance();
      final isPaused = prefs.getBool('pause_notifications') ?? false;
      _cachedIsEnabled = !isPaused;
      return _cachedIsEnabled!;
    } catch (_) {
      return true;
    }
  }

  // ===========================================================================
  // MARK AS READ — PERSISTENT FOLLOW-UP / UNRESPONSIVE APPLICATION ALERTS
  // ===========================================================================

  /// Ambil daftar ID lamaran yang notifikasi follow-up / unrespon-nya sudah ditandai dibaca
  Future<Set<String>> getReadFollowUpIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getStringList(_readFollowUpIdsKey) ?? const <String>[])
          .toSet();
    } catch (_) {
      return <String>{};
    }
  }

  /// Tandai satu lamaran unrespon sebagai sudah dibaca agar tidak muncul terus
  Future<void> markFollowUpAsRead(String applicationId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids =
          (prefs.getStringList(_readFollowUpIdsKey) ?? const <String>[])
              .toSet();
      ids.add(applicationId);
      await prefs.setStringList(_readFollowUpIdsKey, ids.toList());

      // Batalkan juga alarm follow-up terjadwal untuk lamaran ini
      await cancelNotification(('followup_$applicationId').hashCode);
    } catch (e) {
      debugPrint('NotificationService: Error marking follow-up as read: $e');
    }
  }

  /// Tandai beberapa/semua lamaran unrespon sebagai sudah dibaca sekaligus
  Future<void> markAllFollowUpsAsRead(Iterable<String> applicationIds) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids =
          (prefs.getStringList(_readFollowUpIdsKey) ?? const <String>[])
              .toSet();
      for (final appId in applicationIds) {
        ids.add(appId);
        await cancelNotification(('followup_$appId').hashCode);
      }
      await prefs.setStringList(_readFollowUpIdsKey, ids.toList());
      // Tutup juga rangkuman notifikasi follow-up jika sedang aktif di tray
      await cancelNotification(8888);
    } catch (e) {
      debugPrint('NotificationService: Error marking all follow-ups read: $e');
    }
  }

  /// Hapus status dibaca untuk satu lamaran (misal jika user ingin mengaktifkan kembali)
  Future<void> unmarkFollowUpAsRead(String applicationId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids =
          (prefs.getStringList(_readFollowUpIdsKey) ?? const <String>[])
              .toSet();
      if (ids.remove(applicationId)) {
        await prefs.setStringList(_readFollowUpIdsKey, ids.toList());
      }
    } catch (e) {
      debugPrint('NotificationService: Error unmarking follow-up: $e');
    }
  }

  /// Inisialisasi Service Notifikasi
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      // Inisialisasi Database & Lokasi Zona Waktu Perangkat
      await _initLocalTimezone();

      const androidSettings = AndroidInitializationSettings(_iconResourceName);
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse details) {
          debugPrint('Notification clicked with payload: ${details.payload}');
        },
      );

      // Buat Notifikasi Channel Khusus Android dengan Prioritas Tertinggi & Suara
      if (Platform.isAndroid) {
        final androidImplementation = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();

        if (androidImplementation != null) {
          // Bersihkan channel lama jika ada
          try {
            await androidImplementation
                .deleteNotificationChannel('appliq_reminders');
          } catch (_) {}

          // Channel 1: Pengingat Jadwal Wawancara & Tes Kerja
          const scheduleChannel = AndroidNotificationChannel(
            _scheduleChannelId,
            _scheduleChannelName,
            description: _scheduleChannelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            showBadge: true,
            audioAttributesUsage: AudioAttributesUsage.notification,
          );
          await androidImplementation
              .createNotificationChannel(scheduleChannel);

          // Channel 2: Pengingat Khusus Follow-up dengan Suara Nada Khusus
          const followUpChannel = AndroidNotificationChannel(
            _followUpChannelId,
            _followUpChannelName,
            description: _followUpChannelDescription,
            importance: Importance.max,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(_soundResourceName),
            enableVibration: true,
            showBadge: true,
            audioAttributesUsage: AudioAttributesUsage.notification,
          );
          await androidImplementation
              .createNotificationChannel(followUpChannel);
        }
      }

      _isInitialized = true;
    } catch (e) {
      debugPrint('Error initializing NotificationService: $e');
    }
  }

  /// Meminta Izin Notifikasi (Android 13+ & iOS)
  Future<bool> requestPermissions() async {
    try {
      if (Platform.isAndroid) {
        final androidImplementation = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        if (androidImplementation != null) {
          final granted =
              await androidImplementation.requestNotificationsPermission();
          return granted ?? false;
        }
      } else if (Platform.isIOS) {
        final iosImplementation = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
        if (iosImplementation != null) {
          final granted = await iosImplementation.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );
          return granted ?? false;
        }
      }
    } catch (e) {
      debugPrint('Error requesting notification permissions: $e');
    }
    return false;
  }

  /// Cek apakah izin notifikasi saat ini aktif di tingkat sistem operasi (OS level)
  Future<bool> hasPermission() async {
    try {
      if (Platform.isAndroid) {
        final androidImplementation = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        if (androidImplementation != null) {
          final granted = await androidImplementation.areNotificationsEnabled();
          return granted ?? false;
        }
      } else if (Platform.isIOS) {
        final iosImplementation = _notificationsPlugin
            .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>();
        if (iosImplementation != null) {
          final settings = await iosImplementation.checkPermissions();
          return settings?.isEnabled ?? false;
        }
      }
    } catch (e) {
      debugPrint('Error checking notification permission: $e');
    }
    return false;
  }

  /// Detail notifikasi khusus Follow-up dengan suara dan getaran unik
  NotificationDetails _getFollowUpNotificationDetails() {
    const androidDetails = AndroidNotificationDetails(
      _followUpChannelId,
      _followUpChannelName,
      channelDescription: _followUpChannelDescription,
      importance: Importance.max,
      priority: Priority.high,
      icon: _iconResourceName,
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      color: Color(0xFF18181B),
      enableVibration: true,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(_soundResourceName),
      audioAttributesUsage: AudioAttributesUsage.notification,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      styleInformation: BigTextStyleInformation(''),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: '$_soundResourceName.wav',
    );

    return const NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
  }

  /// Tampilkan notifikasi instan / uji coba popup
  Future<void> showInstantNotification({
    int id = 1001,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_isInitialized) await init();
    if (!_isInitialized) return;
    if (!await isEnabled()) return;
    try {
      const androidDetails = AndroidNotificationDetails(
        _scheduleChannelId,
        _scheduleChannelName,
        channelDescription: _scheduleChannelDescription,
        importance: Importance.max,
        priority: Priority.high,
        icon: _iconResourceName,
        largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
        color: Color(0xFF18181B),
        enableVibration: true,
        playSound: true,
        visibility: NotificationVisibility.public,
        audioAttributesUsage: AudioAttributesUsage.notification,
        styleInformation: BigTextStyleInformation(''),
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notificationsPlugin.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error showing instant notification: $e');
    }
  }

  /// Tampilkan notifikasi follow-up langsung dengan suara khusus
  Future<void> showFollowUpNotification({
    int id = 8888,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_isInitialized) await init();
    if (!_isInitialized) return;
    if (!await isEnabled()) return;
    try {
      final notificationDetails = _getFollowUpNotificationDetails();

      await _notificationsPlugin.show(
        id,
        title,
        body,
        notificationDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error showing follow-up notification with sound: $e');
    }
  }

  /// Jadwalkan Notifikasi Pengingat Interview / Tes Kerja
  Future<void> scheduleInterviewReminder({
    required int id,
    required String company,
    required String position,
    String? stageName,
    required DateTime scheduledAt,
    int remindMinutesBefore = 60,
  }) async {
    if (!_isInitialized) await init();
    if (!_isInitialized) return;
    if (!await isEnabled()) return;
    try {
      final reminderTime =
          scheduledAt.subtract(Duration(minutes: remindMinutesBefore));

      // Jika waktu reminder sudah lewat, tidak perlu dijadwalkan
      if (reminderTime.isBefore(DateTime.now())) return;

      final location = _getLocation();
      final tzReminderTime = tz.TZDateTime.from(reminderTime, location);
      final scheduleMode = await _resolveScheduleMode();

      const androidDetails = AndroidNotificationDetails(
        _scheduleChannelId,
        _scheduleChannelName,
        channelDescription: _scheduleChannelDescription,
        importance: Importance.max,
        priority: Priority.high,
        icon: _iconResourceName,
        largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
        color: Color(0xFF18181B),
        enableVibration: true,
        playSound: true,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
        audioAttributesUsage: AudioAttributesUsage.notification,
        styleInformation: BigTextStyleInformation(''),
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      final reminderLabel = _NotifLocalization.reminderLabel(remindMinutesBefore);

      final stage = (stageName != null && stageName.trim().isNotEmpty)
          ? stageName.trim()
          : _NotifLocalization.defaultStageName();

      final title = _NotifLocalization.interviewTitle(stage, company);
      final body = _NotifLocalization.interviewBody(stage, position, reminderLabel);

      await _notificationsPlugin.zonedSchedule(
        id.abs(),
        title,
        body,
        tzReminderTime,
        notificationDetails,
        androidScheduleMode: scheduleMode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Error scheduling interview reminder: $e');
    }
  }

  /// Jadwalkan Notifikasi Pengingat Follow-up Lamaran (H+7 setelah melamar) dengan Suara Khusus
  Future<void> scheduleFollowUpReminder({
    required int id,
    required String company,
    required String position,
    required DateTime targetDate,
    String? applicationId,
  }) async {
    if (!_isInitialized) await init();
    if (!_isInitialized) return;
    if (!await isEnabled()) return;
    try {
      if (applicationId != null) {
        final readIds = await getReadFollowUpIds();
        if (readIds.contains(applicationId)) return;
      }

      if (targetDate.isBefore(DateTime.now())) return;

      final location = _getLocation();
      final tzTargetTime = tz.TZDateTime.from(targetDate, location);
      final scheduleMode = await _resolveScheduleMode();

      final notificationDetails = _getFollowUpNotificationDetails();

      final title = _NotifLocalization.followUpSingleTitle(company);
      final body = _NotifLocalization.followUpSingleBody(position);

      await _notificationsPlugin.zonedSchedule(
        id.abs(),
        title,
        body,
        tzTargetTime,
        notificationDetails,
        androidScheduleMode: scheduleMode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Error scheduling follow-up reminder with sound: $e');
    }
  }

  /// Tampilkan notifikasi berkala otomatis jika ada lamaran yang sudah butuh follow-up (> 7 hari)
  /// dan BELUM ditandai dibaca (Mark as Read).
  Future<void> checkAndShowFollowUpNotification(List<dynamic> staleApps) async {
    if (staleApps.isEmpty) return;
    if (!_isInitialized) await init();
    if (!_isInitialized) return;
    if (!await isEnabled()) return;

    try {
      final readIds = await getReadFollowUpIds();
      final unreadStaleApps = staleApps.where((app) {
        final String? appId =
            (app is Map) ? app['id']?.toString() : app.id?.toString();
        if (appId == null || appId.isEmpty) return true;
        return !readIds.contains(appId);
      }).toList();

      if (unreadStaleApps.isEmpty) return;

      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final lastDate = prefs.getString('last_followup_notif_date');

      if (lastDate == todayStr) {
        return; // Maksimal 1 notifikasi rangkuman per hari agar tidak mengganggu
      }

      final count = unreadStaleApps.length;
      final dynamic firstApp = unreadStaleApps.first;
      final company = (firstApp is Map)
          ? (firstApp['company'] ?? (LanguageManager.isEnglish ? 'company' : 'perusahaan'))
          : firstApp.companyName;

      final title = _NotifLocalization.followUpSummaryTitle(count);
      final body = _NotifLocalization.followUpSummaryBody(count, company);

      await showFollowUpNotification(
        id: 8888,
        title: title,
        body: body,
      );

      await prefs.setString('last_followup_notif_date', todayStr);
    } catch (e) {
      debugPrint('Error triggering follow-up notification: $e');
    }
  }

  /// Batalkan notifikasi tertentu berdasarkan ID
  Future<void> cancelNotification(int id) async {
    if (!_isInitialized) return;
    try {
      await _notificationsPlugin.cancel(id.abs());
    } catch (e) {
      debugPrint('Error cancelling notification: $e');
    }
  }

  /// Batalkan seluruh notifikasi terjadwal
  Future<void> cancelAll() async {
    if (!_isInitialized) return;
    try {
      await _notificationsPlugin.cancelAll();
    } catch (e) {
      debugPrint('Error cancelling all notifications: $e');
    }
  }
}
