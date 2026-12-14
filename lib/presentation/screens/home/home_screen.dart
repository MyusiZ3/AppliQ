import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/localization/app_strings.dart';
import '../../widgets/status_badge.dart';
import '../../../data/models/application_log.dart';
import '../../../data/models/job_application.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/repositories/job_repository.dart';
import '../../../utils/language_manager.dart';
import '../../../utils/ui_helper.dart';
import '../applications/application_detail_screen.dart';
import '../applications/application_form_screen.dart';
import '../profile/profile_screen.dart';
import '../profile/resume_builder_screen.dart';
import '../../widgets/hr_templates_sheet.dart';
import '../../widgets/export_sheet.dart';
import '../../widgets/notification_sheet.dart';
import '../../widgets/notched_pill_card.dart';
import '../../widgets/appliq_loading.dart';
import '../../widgets/app_avatar.dart';
import '../../../core/utils/calendar_helper.dart';
import '../../../core/utils/network_helper.dart';
import '../../../services/notification_service.dart';
import '../../../utils/theme_manager.dart';
import '../../widgets/app_error_state_widget.dart';

class HomeScreen extends StatefulWidget {
  final JobRepository repository;
  final Function(int)? onNavigateToTab;

  const HomeScreen({
    super.key,
    required this.repository,
    this.onNavigateToTab,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  UserProfile? _userProfile;
  List<JobApplication> _applications = [];
  List<Map<String, dynamic>> _upcomingSchedules = [];
  bool _isLoading = true;
  bool _isFollowUpDismissed = false;
  bool _hasReadNotifications = false;
  Set<String> _readFollowUpIds = {};
  dynamic _loadError;
  bool _isOfflineOrCached = false;
  StreamSubscription? _dataSub;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _checkInitialNotificationPermission();
    _dataSub = widget.repository.dataChanges.listen((_) {
      if (mounted) _loadDashboardData(isSilent: true);
    });
  }

  void _checkInitialNotificationPermission() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance();
      final hasAsked =
          prefs.getBool('has_requested_notification_permission') ?? false;

      if (!hasAsked) {
        await prefs.setBool('has_requested_notification_permission', true);
        final hasPerm = await NotificationService.instance.hasPermission();
        if (!hasPerm) {
          final granted =
              await NotificationService.instance.requestPermissions();
          if (granted) {
            await prefs.setBool('pause_notifications', false);
            NotificationService.instance.invalidateEnabledCache();
          } else {
            await prefs.setBool('pause_notifications', true);
            NotificationService.instance.invalidateEnabledCache();
          }
        }
      } else {
        final hasPerm = await NotificationService.instance.hasPermission();
        if (!hasPerm) {
          await prefs.setBool('pause_notifications', true);
          NotificationService.instance.invalidateEnabledCache();
        }
      }
    });
  }

  @override
  void dispose() {
    _dataSub?.cancel();
    super.dispose();
  }

  String _getDynamicGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 3 && hour < 11) {
      return AppStrings.greetingMorning;
    } else if (hour >= 11 && hour < 15) {
      return AppStrings.greetingAfternoon;
    } else if (hour >= 15 && hour < 18) {
      return AppStrings.greetingEvening;
    } else {
      return AppStrings.greetingNight;
    }
  }

  static final NumberFormat _salaryFormatter =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  Future<void> _loadDashboardData(
      {bool isSilent = false, bool forceRefresh = false}) async {
    final hasData = _applications.isNotEmpty || _userProfile != null;
    if (!isSilent && !hasData) setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        widget.repository.getCurrentUserProfile(forceRefresh: forceRefresh),
        widget.repository.getApplications(forceRefresh: forceRefresh),
        widget.repository.getAllApplicationLogs(forceRefresh: forceRefresh),
        SharedPreferences.getInstance(),
      ]);

      final apps = (results[1] as List<JobApplication>?) ?? [];
      final allLogs = (results[2] as List<ApplicationLog>?) ?? [];
      final prefs = results[3] as SharedPreferences;

      final upcoming = <Map<String, dynamic>>[];
      final now = DateTime.now();
      final appMap = {for (var a in apps) a.id: a};

      for (var log in allLogs) {
        if (log.scheduledAt != null &&
            log.scheduledAt!.isAfter(now.subtract(const Duration(hours: 3)))) {
          final app = appMap[log.applicationId];
          if (app != null &&
              (app.status == ApplicationStatus.interview ||
                  app.status == ApplicationStatus.applied)) {
            upcoming.add({
              'app': app,
              'log': log,
            });
          }
        }
      }

      upcoming.sort((a, b) {
        final dateA = (a['log'] as ApplicationLog).scheduledAt!;
        final dateB = (b['log'] as ApplicationLog).scheduledAt!;
        return dateA.compareTo(dateB);
      });

      final readFollowUpIds =
          await NotificationService.instance.getReadFollowUpIds();

      final staleApps = apps.where((app) {
        if (readFollowUpIds.contains(app.id)) return false;
        if (app.status != ApplicationStatus.applied &&
            app.status != ApplicationStatus.noResponse) {
          return false;
        }
        final days = DateTime.now().difference(app.appliedDate).inDays;
        return days >= 7;
      }).toList();

      final readIds = (prefs.getStringList('read_notification_ids') ?? []).toSet();
      final currentAlertIds = <String>{};
      for (var item in upcoming) {
        final log = item['log'] as ApplicationLog;
        currentAlertIds.add('schedule_${log.id}_${log.scheduledAt?.millisecondsSinceEpoch}');
      }
      for (var app in staleApps) {
        currentAlertIds.add('stale_${app.id}');
      }

      final hasUnreadAlert = currentAlertIds.any((id) => !readIds.contains(id));

      if (mounted) {
        setState(() {
          _userProfile = results[0] as UserProfile?;
          _applications = apps;
          _upcomingSchedules = upcoming;
          _readFollowUpIds = readFollowUpIds;
          _hasReadNotifications = !hasUnreadAlert;
          _isLoading = false;
          _loadError = null;
          _isOfflineOrCached = false;
        });

        // Jalankan penjadwalan alarm notifikasi di background agar UI langsung tampil instan
        _scheduleBackgroundReminders(apps, upcoming, staleApps);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = e;
          _isOfflineOrCached = _applications.isNotEmpty;
        });
        if (!isSilent && _applications.isEmpty) {
          UIHelper.handleError(context, e);
        }
      }
    }
  }

  void _scheduleBackgroundReminders(
    List<JobApplication> apps,
    List<Map<String, dynamic>> upcoming,
    List<JobApplication> staleApps,
  ) {
    Future.microtask(() async {
      try {
        if (!await NotificationService.instance.isEnabled()) return;

        // 1. Jadwalkan pengingat push notification agenda mendatang
        for (var item in upcoming) {
          final app = item['app'] as JobApplication;
          final log = item['log'] as ApplicationLog;
          if (log.scheduledAt != null && log.scheduledAt!.isAfter(DateTime.now())) {
            NotificationService.instance.scheduleInterviewReminder(
              id: log.id.hashCode,
              company: app.companyName,
              position: app.positionTitle,
              stageName: log.stageName,
              scheduledAt: log.scheduledAt!,
              remindMinutesBefore: 60,
            );
          }
        }

        // 2. Jadwalkan pengingat follow-up untuk lamaran yang masih aktif & belum di-mark as read
        for (var app in apps) {
          if (app.status == ApplicationStatus.applied &&
              !_readFollowUpIds.contains(app.id)) {
            final targetFollowUp = app.appliedDate.add(const Duration(days: 7, hours: 9));
            if (targetFollowUp.isAfter(DateTime.now())) {
              NotificationService.instance.scheduleFollowUpReminder(
                id: ('followup_${app.id}').hashCode,
                company: app.companyName,
                position: app.positionTitle,
                targetDate: targetFollowUp,
                applicationId: app.id,
              );
            }
          }
        }

        // 3. Notifikasi berkala harian jika ada lamaran butuh follow-up
        if (staleApps.isNotEmpty) {
          NotificationService.instance.checkAndShowFollowUpNotification(staleApps);
        }
      } catch (_) {}
    });
  }

  void _openProfile() {
    HapticFeedback.lightImpact();
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) => ProfileScreen(repository: widget.repository),
          ),
        )
        .then((_) => _loadDashboardData(isSilent: true));
  }

  final Set<String> _togglingIds = {};

  Future<void> _toggleFavorite(JobApplication app) async {
    if (_togglingIds.contains(app.id)) return;
    _togglingIds.add(app.id);

    HapticFeedback.selectionClick();
    final index = _applications.indexWhere((a) => a.id == app.id);
    final currentFav =
        index != -1 ? _applications[index].isFavorite : app.isFavorite;
    final newFav = !currentFav;

    setState(() {
      if (index != -1) {
        _applications[index] =
            _applications[index].copyWith(isFavorite: newFav);
      }
    });

    try {
      await widget.repository.toggleFavorite(app.id);
    } catch (e) {
      if (mounted) {
        setState(() {
          final freshIndex = _applications.indexWhere((a) => a.id == app.id);
          if (freshIndex != -1) {
            _applications[freshIndex] =
                _applications[freshIndex].copyWith(isFavorite: currentFav);
          }
        });
        UIHelper.handleError(context, e);
      }
    } finally {
      _togglingIds.remove(app.id);
    }
  }

  String _formatSalary(double? amount) {
    if (amount == null || amount == 0) return '-';
    return '${_salaryFormatter.format(amount)} ${AppStrings.perMonth}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final total = _applications.length;
    final interview = _applications
        .where((a) => a.status == ApplicationStatus.interview)
        .length;
    final offering = _applications
        .where((a) => a.status == ApplicationStatus.offering)
        .length;

    final staleApplications = _applications.where((app) {
      if (_readFollowUpIds.contains(app.id)) return false;
      if (app.status != ApplicationStatus.applied &&
          app.status != ApplicationStatus.noResponse) {
        return false;
      }
      final days = DateTime.now().difference(app.appliedDate).inDays;
      return days >= 7;
    }).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: _isLoading
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 60),
                  child: AppliqLoading(),
                ),
              )
            : ValueListenableBuilder<AccentThemeMode>(
                valueListenable: ThemeManager.accentNotifier,
                builder: (context, accentMode, _) {
                  final isMono = accentMode == AccentThemeMode.monochrome;

                  return Column(
                    children: [
                      // Sticky Top User Bar
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                        color: Theme.of(context).scaffoldBackgroundColor,
                        child: _buildHeader(isDark, staleApplications),
                      ),

                      if (_applications.isEmpty && _loadError != null)
                        Expanded(
                          child: AppErrorStateWidget(
                            title: NetworkHelper.isNetworkError(_loadError)
                                ? AppStrings.connectionIssueTitle
                                : null,
                            message: NetworkHelper.isNetworkError(_loadError)
                                ? AppStrings.connectionIssueDesc
                                : UIHelper.parseErrorMessage(_loadError),
                            onRetry: () =>
                                _loadDashboardData(forceRefresh: true),
                          ),
                        )
                      else ...[
                        if (_isOfflineOrCached)
                          OfflinePillIndicator(
                            onSync: () =>
                                _loadDashboardData(forceRefresh: true),
                          ),

                        // Scrollable Content
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: () =>
                                _loadDashboardData(forceRefresh: true),
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics()),
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 130),
                              children: [
                              // Hero Analytics Card (MyDuit Signature Style)
                              _buildHeroBanner(
                                  total, interview, offering, isDark, isMono),

                              const SizedBox(height: 22),

                              // Quick Action Shortcuts (4 Minimalist Quick Actions)
                              _buildQuickActions(isDark, isMono),

                              // Upcoming Schedule Widget (If any upcoming interview schedule)
                              if (_upcomingSchedules.isNotEmpty) ...[
                                const SizedBox(height: 22),
                                _buildUpcomingScheduleCard(
                                    _upcomingSchedules.first, isDark),
                              ],

                              // Smart Follow-Up Reminder Alert (If any stale applications)
                              if (!_isFollowUpDismissed &&
                                  staleApplications.isNotEmpty) ...[
                                const SizedBox(height: 18),
                                _buildFollowUpAlert(staleApplications, isDark),
                              ],

                              const SizedBox(height: 28),

                              // Section 1: Lamaran Terbaru (Horizontal Carousel)
                              _buildSectionHeader(
                                title: AppStrings.recentApplications,
                                actionLabel: AppStrings.viewAll,
                                onAction: () => widget.onNavigateToTab?.call(1),
                                isDark: isDark,
                              ),

                              const SizedBox(height: 14),

                              _buildRecentApplications(isDark),

                              const SizedBox(height: 28),

                              // Section 2: Perusahaan yang Dilamar
                              _buildSectionHeader(
                                title: AppStrings.appliedCompanies,
                                actionLabel: AppStrings.viewDetails,
                                onAction: () => widget.onNavigateToTab?.call(1),
                                isDark: isDark,
                              ),

                              const SizedBox(height: 14),

                              _buildCompaniesList(isDark),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                );
                },
              ),
      ),
    );
  }

  Widget _buildQuickActions(bool isDark, bool isMono) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E22) : const Color(0xFF18181B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? const Color(0xFF323238) : const Color(0x1F000000),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildQuickActionItem(
            icon: CupertinoIcons.plus,
            label: AppStrings.quickAddApplication,
            isPrimary: !isMono,
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.of(context)
                  .push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ApplicationFormScreen(repository: widget.repository),
                    ),
                  )
                  .then((_) => _loadDashboardData());
            },
            isDark: isDark,
          ),
          _buildQuickActionItem(
            icon: Icons.badge_outlined,
            label: AppStrings.quickResume,
            onTap: () {
              HapticFeedback.lightImpact();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ResumeBuilderScreen(
                    repository: widget.repository,
                  ),
                ),
              );
            },
            isDark: isDark,
          ),
          _buildQuickActionItem(
            icon: CupertinoIcons.doc_text,
            label: AppStrings.quickTemplate,
            onTap: () {
              HapticFeedback.lightImpact();
              HrTemplatesSheet.show(context);
            },
            isDark: isDark,
          ),
          _buildQuickActionItem(
            icon: CupertinoIcons.square_arrow_up,
            label: AppStrings.quickExport,
            onTap: () {
              HapticFeedback.lightImpact();
              ExportSheet.show(context, _applications);
            },
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool isDark,
    bool isPrimary = false,
  }) {
    final isMono = ThemeManager.isMonochrome;
    final circleBg = isPrimary
        ? (isMono
            ? (isDark ? Colors.white : const Color(0xFF18181B))
            : AppColors.pastelLime)
        : (isDark ? const Color(0xFF2C2C30) : const Color(0xFF27272A));

    final iconColor = isPrimary
        ? (isMono
            ? (isDark ? const Color(0xFF18181B) : Colors.white)
            : AppColors.textOnPastel)
        : Colors.white;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: circleBg,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                icon,
                color: iconColor,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.2,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUpcomingScheduleCard(Map<String, dynamic> item, bool isDark) {
    final isEn = LanguageManager.isEnglish;
    final app = item['app'] as JobApplication;
    final log = item['log'] as ApplicationLog;
    final date = log.scheduledAt!;
    final now = DateTime.now();
    final isToday =
        date.day == now.day && date.month == now.month && date.year == now.year;
    final isTomorrow = date.difference(now).inDays == 1 ||
        (date.day == now.day + 1 && date.month == now.month);
    final timeStr = DateFormat('HH:mm').format(date);

    String timeLabel;
    if (isToday) {
      timeLabel = isEn ? 'Today, $timeStr' : 'Hari ini, $timeStr WIB';
    } else if (isTomorrow) {
      timeLabel = isEn ? 'Tomorrow, $timeStr' : 'Besok, $timeStr WIB';
    } else {
      final days = isEn
          ? ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
          : ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
      final months = isEn
          ? [
              'Jan',
              'Feb',
              'Mar',
              'Apr',
              'May',
              'Jun',
              'Jul',
              'Aug',
              'Sep',
              'Oct',
              'Nov',
              'Dec'
            ]
          : [
              'Jan',
              'Feb',
              'Mar',
              'Apr',
              'Mei',
              'Jun',
              'Jul',
              'Agu',
              'Sep',
              'Okt',
              'Nov',
              'Des'
            ];
      final dayName = days[(date.weekday - 1).clamp(0, 6)];
      final monthName = months[(date.month - 1).clamp(0, 11)];
      timeLabel = '$dayName, ${date.day} $monthName • $timeStr';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF27272A) : const Color(0xFF18181B),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(CupertinoIcons.calendar,
                        color: Colors.white, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      AppStrings.nextSchedule,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                timeLabel,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            app.positionTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${app.companyName} • ${log.stageName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (log.meetingLink != null && log.meetingLink!.isNotEmpty) ...[
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        UIHelper.openUrl(context, log.meetingLink);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(CupertinoIcons.videocam_fill,
                                color: Color(0xFF18181B), size: 13),
                            const SizedBox(width: 5),
                            Text(
                              AppStrings.openMeetingLink,
                              style: const TextStyle(
                                color: Color(0xFF18181B),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (log.scheduledAt != null)
                    GestureDetector(
                      onTap: () {
                        CalendarHelper.syncScheduleToCalendar(
                          context: context,
                          companyName: app.companyName,
                          positionTitle: app.positionTitle,
                          stageName: log.stageName,
                          scheduledAt: log.scheduledAt!,
                          meetingLink: log.meetingLink,
                          interviewer: log.interviewerName,
                          notes: log.notes,
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 0.8,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(CupertinoIcons.calendar_badge_plus,
                                color: Colors.white, size: 13),
                            SizedBox(width: 4),
                            Text(
                              'Sync',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (_) => ApplicationDetailScreen(
                            applicationId: app.id,
                            repository: widget.repository,
                          ),
                        ),
                      )
                      .then((_) => _loadDashboardData(isSilent: true));
                },
                child: Row(
                  children: [
                    Text(
                      AppStrings.viewDetails,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(CupertinoIcons.chevron_right,
                        color: Colors.white.withValues(alpha: 0.9), size: 11),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFollowUpAlert(List<JobApplication> staleApps, bool isDark) {
    final count = staleApps.length;
    final firstName = staleApps.first.companyName;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 0.8,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white12
                  : Colors.black.withValues(alpha: 0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(
              CupertinoIcons.hourglass,
              size: 16,
              color: isDark ? Colors.white : const Color(0xFF18181B),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${AppStrings.followUpNeeded} ($count)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        final ids = staleApps.map((a) => a.id).toList();
                        await NotificationService.instance
                            .markAllFollowUpsAsRead(ids);
                        if (mounted) {
                          setState(() {
                            _readFollowUpIds = {..._readFollowUpIds, ...ids};
                            _isFollowUpDismissed = true;
                          });
                          UIHelper.showSuccessSnackBar(
                            context,
                            AppStrings.markedAllAsReadToast,
                          );
                        }
                      },
                      child: Icon(
                        CupertinoIcons.xmark,
                        size: 14,
                        color: isDark
                            ? AppColors.textHintDark
                            : AppColors.textHint,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  count == 1
                      ? AppStrings.staleAppSingle(firstName)
                      : AppStrings.staleAppMulti(count, firstName),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        HrTemplatesSheet.show(
                          context,
                          defaultCompanyName: staleApps.first.companyName,
                          defaultPosition: staleApps.first.positionTitle,
                        );
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            AppStrings.sendFollowUpEmail,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF18181B),
                              decoration: TextDecoration.underline,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            CupertinoIcons.arrow_up_right,
                            size: 11,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF18181B),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    GestureDetector(
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        final ids = staleApps.map((a) => a.id).toList();
                        await NotificationService.instance
                            .markAllFollowUpsAsRead(ids);
                        if (mounted) {
                          setState(() {
                            _readFollowUpIds = {..._readFollowUpIds, ...ids};
                            _isFollowUpDismissed = true;
                          });
                          UIHelper.showSuccessSnackBar(
                            context,
                            AppStrings.markedAllAsReadToast,
                          );
                        }
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.checkmark_alt_circle,
                            size: 13,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            AppStrings.markAsReadButton,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isDark, List<JobApplication> staleApplications) {
    final rawName = _userProfile?.fullName.isNotEmpty == true
        ? _userProfile!.fullName
        : (LanguageManager.isEnglish ? 'Job Seeker' : 'Pencari Karir');
    final displayName =
        rawName.length > 15 ? '${rawName.substring(0, 15)}...' : rawName;
    final greeting = _getDynamicGreeting();
    final hasAlerts = !_hasReadNotifications &&
        (_upcomingSchedules.isNotEmpty || staleApplications.isNotEmpty);

    return Row(
      children: [
        // Avatar with Tap to open Profile
        AppAvatar(
          url: _userProfile?.avatarUrl,
          radius: 23,
          isDark: isDark,
          fallbackName: _userProfile?.fullName,
          onTap: _openProfile,
        ),
        const SizedBox(width: 12),
        // Name & Dynamic Greeting
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openProfile,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.2,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      CupertinoIcons.chevron_right,
                      size: 13,
                      color:
                          isDark ? AppColors.textHintDark : AppColors.textHint,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        // Action Button with Notification Center & Badge
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              icon: const Icon(CupertinoIcons.bell, size: 22),
              color: isDark ? Colors.white : const Color(0xFF18181B),
              onPressed: () async {
                HapticFeedback.lightImpact();
                setState(() => _hasReadNotifications = true);

                final currentAlertIds = <String>{};
                for (var item in _upcomingSchedules) {
                  final log = item['log'] as ApplicationLog;
                  currentAlertIds.add(
                      'schedule_${log.id}_${log.scheduledAt?.millisecondsSinceEpoch}');
                }
                for (var app in staleApplications) {
                  currentAlertIds.add('stale_${app.id}');
                }

                final prefs = await SharedPreferences.getInstance();
                final readIds =
                    (prefs.getStringList('read_notification_ids') ?? [])
                        .toSet();
                readIds.addAll(currentAlertIds);
                await prefs.setStringList(
                    'read_notification_ids', readIds.toList());

                if (mounted) {
                  NotificationSheet.show(
                    context,
                    upcomingSchedules: _upcomingSchedules,
                    staleApplications: staleApplications,
                    onMarkAsRead: (appId) {
                      if (mounted) {
                        setState(() {
                          _readFollowUpIds = {..._readFollowUpIds, appId};
                        });
                      }
                    },
                    onMarkAllAsRead: (ids) {
                      if (mounted) {
                        setState(() {
                          _readFollowUpIds = {..._readFollowUpIds, ...ids};
                          _isFollowUpDismissed = true;
                        });
                      }
                    },
                  );
                }
              },
            ),
            if (hasAlerts)
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEF4444),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroBanner(
      int total, int interview, int offering, bool isDark, bool isMono) {
    final heroBg = isMono
        ? (isDark ? const Color(0xFF1E1E22) : const Color(0xFF18181B))
        : (isDark ? AppColors.darkSurfacePastel : const Color(0xFF17161B));
    final heroBorder = isMono
        ? (isDark ? const Color(0xFF323238) : const Color(0x1F000000))
        : (isDark ? AppColors.darkBorderPastel : const Color(0x22FFFFFF));

    return NotchedCard(
      showTopNotch: true,
      showBottomNotch: false,
      borderRadius: 26,
      padding: const EdgeInsets.all(22),
      backgroundColor: heroBg,
      borderColor: heroBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppStrings.applicationSummary,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
              GestureDetector(
                onTap: () => widget.onNavigateToTab?.call(3),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppStrings.statsButton,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(CupertinoIcons.chevron_right,
                          color: Colors.white, size: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              // Total Applications
              Expanded(
                child: _buildBannerStat(
                  icon: CupertinoIcons.briefcase_fill,
                  iconColor: isMono ? null : AppColors.pastelLime,
                  value: '$total',
                  label: AppStrings.appliedLabel,
                ),
              ),
              Container(
                height: 38,
                width: 1,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              // Interview Stage
              Expanded(
                child: _buildBannerStat(
                  icon: CupertinoIcons.videocam_fill,
                  iconColor: isMono ? null : AppColors.pastelLavender,
                  value: '$interview',
                  label: AppStrings.statInterview,
                ),
              ),
              Container(
                height: 38,
                width: 1,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              // Offering
              Expanded(
                child: _buildBannerStat(
                  icon: CupertinoIcons.gift_fill,
                  iconColor: isMono ? null : AppColors.pastelMint,
                  value: '$offering',
                  label: AppStrings.statOffering,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBannerStat({
    required IconData icon,
    required String value,
    required String label,
    Color? iconColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor ?? Colors.white.withValues(alpha: 0.85), size: 16),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
    required bool isDark,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
        GestureDetector(
          onTap: onAction,
          child: Text(
            actionLabel,
            style: TextStyle(
              color: isDark ? const Color(0xFFE4E4E7) : const Color(0xFF18181B),
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentApplications(bool isDark) {
    if (_applications.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 0.8,
          ),
        ),
        child: Column(
          children: [
            const AppliqLoading(
              size: 88,
            ),
            const SizedBox(height: 12),
            Text(
              AppStrings.emptyRecentApps,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color:
                    isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppStrings.emptyRecentAppsDesc,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context)
                    .push(
                      MaterialPageRoute(
                        builder: (_) => ApplicationFormScreen(
                            repository: widget.repository),
                      ),
                    )
                    .then((_) => _loadDashboardData());
              },
              label: Text(AppStrings.addFirstApp),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    isDark ? Colors.white : const Color(0xFF18181B),
                foregroundColor:
                    isDark ? const Color(0xFF18181B) : Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 156,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _applications.take(6).length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final app = _applications[index];
          return _buildApplicationCard(app, isDark);
        },
      ),
    );
  }

  Widget _buildApplicationCard(JobApplication app, bool isDark) {
    final companyInitial =
        app.companyName.isNotEmpty ? app.companyName[0].toUpperCase() : 'J';

    return RepaintBoundary(
      child: Container(
        width: 215,
        decoration: BoxDecoration(
          color: AppColors.getSurface(isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.getBorder(isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
            width: 0.8,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              Navigator.of(context)
                  .push(
                    MaterialPageRoute(
                      builder: (_) => ApplicationDetailScreen(
                        applicationId: app.id,
                        repository: widget.repository,
                      ),
                    ),
                  )
                  .then((_) => _loadDashboardData(isSilent: true));
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Top Row: Logo, Title & Favorite IconButton
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF27272A)
                              : const Color(0xFFF4F4F5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            companyInitial,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color:
                                  isDark ? Colors.white : const Color(0xFF18181B),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              app.positionTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              app.companyName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        iconSize: 20,
                        splashRadius: 20,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(minWidth: 36, minHeight: 36),
                        icon: Icon(
                          app.isFavorite
                              ? CupertinoIcons.bookmark_fill
                              : CupertinoIcons.bookmark,
                          size: 19,
                          color: app.isFavorite
                              ? (ThemeManager.isMonochrome
                                  ? AppColors.warning
                                  : AppColors.pastelAmber)
                              : (isDark
                                  ? AppColors.textHintDark
                                  : AppColors.textHint),
                        ),
                        onPressed: () => _toggleFavorite(app),
                      ),
                    ],
                  ),

                  // Chips / Tags (WorkSystem & Status)
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _buildTag(
                          AppStrings.localizedWorkSystem(app.workSystem), isDark),
                      _buildTag(
                          AppStrings.localizedJobPortal(app.jobPortal), isDark),
                      StatusBadge(status: app.status, isCompact: true),
                    ],
                  ),

                  // Bottom Row: Location & Salary
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        flex: 1,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CupertinoIcons.location_solid,
                              size: 12,
                              color: isDark
                                  ? AppColors.textHintDark
                                  : AppColors.textHint,
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                app.location?.isNotEmpty == true
                                    ? (app.location!.trim().length > 14
                                        ? '${app.location!.trim().substring(0, 14)}...'
                                        : app.location!.trim())
                                    : 'Indonesia',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.textHintDark
                                      : AppColors.textHint,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        flex: 1,
                        child: Text(
                          _formatSalary(app.salaryOffered ?? app.salaryExpectation),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String text, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
        ),
      ),
    );
  }


  Widget _buildCompaniesList(bool isDark) {
    final Map<String, List<JobApplication>> companyApps = {};
    for (var app in _applications) {
      companyApps.putIfAbsent(app.companyName, () => []).add(app);
    }

    if (companyApps.isEmpty) {
      return NotchedCard(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Center(
          child: Text(
            AppStrings.noAppliedCompanies,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.textHintDark : AppColors.textHint,
            ),
          ),
        ),
      );
    }

    final topCompanies = companyApps.entries.take(5).toList();

    return NotchedCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (int i = 0; i < topCompanies.length; i++) ...[
            _buildCompanyTile(
                topCompanies[i].key, topCompanies[i].value, isDark),
            if (i < topCompanies.length - 1)
              Divider(
                height: 1,
                indent: 70,
                endIndent: 16,
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompanyTile(
      String companyName, List<JobApplication> apps, bool isDark) {
    final companyInitial =
        companyName.isNotEmpty ? companyName[0].toUpperCase() : 'C';
    final latestRole = apps.first.positionTitle;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showCompanyJobsSheet(companyName, apps),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Company Avatar
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF27272A)
                      : const Color(0xFFF4F4F5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? const Color(0x26FFFFFF)
                        : const Color(0x14000000),
                    width: 0.8,
                  ),
                ),
                child: Center(
                  child: Text(
                    companyInitial,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF18181B),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Company Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      companyName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      latestRole.isNotEmpty
                          ? latestRole
                          : AppStrings.applicationsCount(apps.length),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Count Badge + Chevron
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF27272A)
                      : const Color(0xFFF4F4F5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  AppStrings.positionsCount(apps.length),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                CupertinoIcons.chevron_right,
                size: 14,
                color: isDark ? AppColors.textHintDark : AppColors.textHint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCompanyJobsSheet(String companyName, List<JobApplication> apps) {
    HapticFeedback.lightImpact();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMono = ThemeManager.isMonochrome;
    final isEn = LanguageManager.isEnglish;
    final companyInitial =
        companyName.isNotEmpty ? companyName[0].toUpperCase() : 'C';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final cardBg =
            AppColors.getSurface(isDark: isDark, isMonochrome: isMono);
        final borderColor =
            AppColors.getBorder(isDark: isDark, isMonochrome: isMono);

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          padding: EdgeInsets.fromLTRB(
              20, 16, 20, 20 + MediaQuery.of(ctx).padding.bottom),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: borderColor, width: 0.8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.1),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF3F3F46)
                        : const Color(0xFFD4D4D8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Company Header
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF27272A)
                          : const Color(0xFFF4F4F5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? const Color(0x26FFFFFF)
                            : const Color(0x14000000),
                        width: 0.8,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        companyInitial,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color:
                              isDark ? Colors.white : const Color(0xFF18181B),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          companyName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isEn
                              ? '${apps.length} ${apps.length == 1 ? 'position applied' : 'positions applied'}'
                              : '${apps.length} posisi / jobdesk dilamar',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(ctx).pop(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF27272A)
                            : const Color(0xFFF4F4F5),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          CupertinoIcons.xmark,
                          size: 14,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              Divider(
                height: 1,
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
              const SizedBox(height: 12),

              // Sub-header
              Text(
                isEn
                    ? 'Applied Jobdesk & Roles'
                    : 'Daftar Jobdesk / Posisi yang Dilamar',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: isDark ? AppColors.textHintDark : AppColors.textHint,
                ),
              ),
              const SizedBox(height: 10),

              // Scrollable List of Jobs
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: apps.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (itemCtx, index) {
                    final app = apps[index];
                    final dateFormatted =
                        DateFormat('dd MMM yyyy').format(app.appliedDate);

                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          Navigator.of(ctx).pop();
                          Navigator.of(context)
                              .push(
                                MaterialPageRoute(
                                  builder: (_) => ApplicationDetailScreen(
                                    applicationId: app.id,
                                    repository: widget.repository,
                                  ),
                                ),
                              )
                              .then((_) => _loadDashboardData(isSilent: true));
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark
                                ? (isMono
                                    ? const Color(0xFF27272A)
                                    : AppColors.darkSurfaceVariantPastel)
                                : (isMono
                                    ? const Color(0xFFF4F4F5)
                                    : AppColors.lightSurfaceVariantPastel),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark
                                  ? (isMono
                                      ? const Color(0xFF3F3F46)
                                      : AppColors.darkBorderPastel)
                                  : (isMono
                                      ? const Color(0xFFE4E4E7)
                                      : AppColors.lightBorderPastel),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            app.positionTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -0.2,
                                              color: isDark
                                                  ? AppColors.textPrimaryDark
                                                  : AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        StatusBadge(status: app.status),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Icon(
                                          CupertinoIcons.calendar,
                                          size: 12,
                                          color: isDark
                                              ? AppColors.textHintDark
                                              : AppColors.textHint,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          dateFormatted,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: isDark
                                                ? AppColors.textSecondaryDark
                                                : AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '•',
                                          style: TextStyle(
                                            color: isDark
                                                ? AppColors.textHintDark
                                                : AppColors.textHint,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${app.workSystem.label}${app.location != null && app.location!.isNotEmpty ? ' (${app.location})' : ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: isDark
                                                ? AppColors.textSecondaryDark
                                                : AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                CupertinoIcons.chevron_right,
                                size: 14,
                                color: isDark
                                    ? AppColors.textHintDark
                                    : AppColors.textHint,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 14),

              // Button to add another role at this company
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (_) => ApplicationFormScreen(
                            repository: widget.repository,
                            prefilledCompany: companyName,
                          ),
                        ),
                      )
                      .then((_) => _loadDashboardData());
                },
                icon: const Icon(CupertinoIcons.plus, size: 15),
                label: Text(
                  isEn
                      ? 'Add Another Role at $companyName'
                      : 'Tambah Posisi Lain di $companyName',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: borderColor, width: 0.8),
                  foregroundColor:
                      isDark ? Colors.white : const Color(0xFF18181B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(100),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
