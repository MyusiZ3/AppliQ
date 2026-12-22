import '../../widgets/expandable_notes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/utils/status_helper.dart';
import '../../../data/models/application_log.dart';
import '../../../data/models/job_application.dart';
import '../../../data/models/user_resume.dart';
import '../../../data/repositories/job_repository.dart';
import '../../../utils/language_manager.dart';
import '../../../utils/theme_manager.dart';
import '../../../utils/ui_helper.dart';
import '../../widgets/notched_pill_card.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/appliq_loading.dart';
import '../../widgets/app_error_state_widget.dart';
import '../../../core/utils/calendar_helper.dart';
import '../../../core/utils/network_helper.dart';
import '../profile/document_preview_screen.dart';
import 'application_form_screen.dart';
import 'cv_attachment.dart';

class ApplicationDetailScreen extends StatefulWidget {
  final String applicationId;
  final JobRepository repository;

  const ApplicationDetailScreen({
    super.key,
    required this.applicationId,
    required this.repository,
  });

  @override
  State<ApplicationDetailScreen> createState() => _ApplicationDetailScreenState();
}

class _ApplicationDetailScreenState extends State<ApplicationDetailScreen> {
  JobApplication? _application;
  List<ApplicationLog> _logs = [];
  bool _isLoading = true;
  dynamic _loadError;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final apps = await widget.repository.getApplications();
      final app = apps.firstWhere((a) => a.id == widget.applicationId);
      final logs = await widget.repository.getApplicationLogs(widget.applicationId);
      if (mounted) {
        setState(() {
          _application = app;
          _logs = logs;
          _isLoading = false;
          _loadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = e;
        });
        if (_application == null) {
          UIHelper.handleError(context, e);
        }
      }
    }
  }


  Future<bool?> _promptInterviewConfirmationOnOffering() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMono = ThemeManager.isMonochrome;
    final isEn = LanguageManager.isEnglish;

    return await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final cardBg = AppColors.getSurface(isDark: isDark, isMonochrome: isMono);
        final borderColor = AppColors.getBorder(isDark: isDark, isMonochrome: isMono);
        final primaryColor = isMono
            ? (isDark ? Colors.white : const Color(0xFF18181B))
            : AppColors.pastelLime;
        final primaryFg = isMono
            ? (isDark ? const Color(0xFF18181B) : Colors.white)
            : AppColors.textOnPastel;

        return Container(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(ctx).padding.bottom),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border.all(color: borderColor, width: 0.8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF3F3F46) : const Color(0xFFD4D4D8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isMono
                        ? (isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5))
                        : AppColors.pastelLavender.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      CupertinoIcons.mic_fill,
                      size: 24,
                      color: isMono
                          ? (isDark ? Colors.white : const Color(0xFF18181B))
                          : AppColors.pastelLavender,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isEn ? 'Passed Interview Stage?' : 'Melewati Tahap Interview?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isEn
                    ? 'Did you go through an interview before receiving this offering? This ensures your Career Analytics stays accurate.'
                    : 'Apakah kamu melewati tahap interview terlebih dahulu sebelum penawaran ini? Ini agar statistik Analitik Karir kamu tetap akurat.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(ctx).pop(true),
                icon: const Icon(CupertinoIcons.checkmark, size: 16),
                label: Text(
                  isEn ? 'Yes, Through Interview' : 'Ya, Lewat Interview',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: primaryFg,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(ctx).pop(false),
                icon: const Icon(CupertinoIcons.gift_fill, size: 16),
                label: Text(
                  isEn ? 'No, Direct Offering' : 'Tidak, Langsung Offering',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: borderColor, width: 0.8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: Text(
                  isEn ? 'Cancel' : 'Batal',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showEditReachedStagesSheet() async {
    if (_application == null) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMono = ThemeManager.isMonochrome;
    final isEn = LanguageManager.isEnglish;

    final selected = Set<String>.from(_application!.reachedStages);
    selected.add('applied');

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final useDarkSheet = isDark || (!isDark && !isMono);
            final cardBg = AppColors.getSurface(isDark: isDark, isMonochrome: isMono);
            final borderColor = AppColors.getBorder(isDark: isDark, isMonochrome: isMono);
            final sheetBg = useDarkSheet ? const Color(0xFF18181B) : cardBg;
            final sheetBorder = useDarkSheet ? const Color(0xFF27272A) : borderColor;
            final handleColor = useDarkSheet ? const Color(0xFF3F3F46) : const Color(0xFFD4D4D8);
            final titleColor = useDarkSheet ? AppColors.textPrimaryDark : AppColors.textPrimary;
            final primaryColor = isMono
                ? (isDark ? Colors.white : const Color(0xFF18181B))
                : AppColors.pastelLime;
            final primaryFg = isMono
                ? (isDark ? const Color(0xFF18181B) : Colors.white)
                : AppColors.textOnPastel;

            Widget buildStageToggle({
              required String key,
              required String title,
              required String subtitle,
              required IconData icon,
              required Color accentColor,
              bool isLocked = false,
            }) {
              final isChecked = selected.contains(key);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: useDarkSheet
                      ? (isMono ? const Color(0xFF27272A) : const Color(0xFF202024))
                      : (isMono ? const Color(0xFFF4F4F5) : AppColors.lightSurfaceVariantPastel),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isChecked
                        ? (isMono ? Colors.transparent : accentColor.withValues(alpha: 0.5))
                        : (useDarkSheet ? const Color(0xFF2E2E33) : borderColor),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isMono
                            ? (useDarkSheet ? const Color(0xFF3F3F46) : const Color(0xFFE4E4E7))
                            : accentColor.withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          icon,
                          size: 18,
                          color: isMono
                              ? (useDarkSheet ? Colors.white : const Color(0xFF18181B))
                              : accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: useDarkSheet ? AppColors.textPrimaryDark : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: useDarkSheet ? AppColors.textSecondaryDark : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isLocked)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(
                          CupertinoIcons.lock_fill,
                          size: 16,
                          color: useDarkSheet ? AppColors.textSecondaryDark : AppColors.textSecondary,
                        ),
                      )
                    else
                      CupertinoSwitch(
                        value: isChecked,
                        activeTrackColor: isMono ? (useDarkSheet ? Colors.white : const Color(0xFF18181B)) : accentColor,
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          setModalState(() {
                            if (val) {
                              selected.add(key);
                            } else {
                              selected.remove(key);
                            }
                          });
                        },
                      ),
                  ],
                ),
              );
            }

            return Container(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(ctx).padding.bottom),
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                border: Border.all(color: sheetBorder, width: 0.8),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: handleColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isEn ? 'Correct Stage History' : 'Koreksi Riwayat Tahap',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 16),

                  buildStageToggle(
                    key: 'applied',
                    title: isEn ? 'Applied' : 'Dilamar (Applied)',
                    subtitle: isEn ? 'Initial application submitted' : 'Lamaran resmi diajukan',
                    icon: CupertinoIcons.doc_text_fill,
                    accentColor: AppColors.pastelLime,
                    isLocked: true,
                  ),
                  buildStageToggle(
                    key: 'interview',
                    title: isEn ? 'Interview Stage' : 'Interview',
                    subtitle: isEn ? 'HR, User, or Technical Interview' : 'Pernah mengikuti wawancara / tes',
                    icon: CupertinoIcons.mic_fill,
                    accentColor: AppColors.pastelLavender,
                  ),
                  buildStageToggle(
                    key: 'offering',
                    title: isEn ? 'Offering' : 'Offering',
                    subtitle: isEn ? 'Received job / salary offer' : 'Menerima surat penawaran kerja',
                    icon: CupertinoIcons.gift_fill,
                    accentColor: AppColors.pastelSky,
                  ),
                  buildStageToggle(
                    key: 'accepted',
                    title: isEn ? 'Hired / Accepted' : 'Diterima Kerja',
                    subtitle: isEn ? 'Accepted offer and officially hired' : 'Resmi diterima dan bekerja',
                    icon: CupertinoIcons.checkmark_seal_fill,
                    accentColor: AppColors.pastelMint,
                  ),

                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      HapticFeedback.mediumImpact();
                      Navigator.of(ctx).pop();

                      var currentStatus = _application!.status;
                      if (currentStatus == ApplicationStatus.accepted && !selected.contains('accepted')) {
                        if (selected.contains('offering')) {
                          currentStatus = ApplicationStatus.offering;
                        } else if (selected.contains('interview')) {
                          currentStatus = ApplicationStatus.interview;
                        } else {
                          currentStatus = ApplicationStatus.applied;
                        }
                      } else if (currentStatus == ApplicationStatus.offering && !selected.contains('offering')) {
                        if (selected.contains('interview')) {
                          currentStatus = ApplicationStatus.interview;
                        } else {
                          currentStatus = ApplicationStatus.applied;
                        }
                      } else if (currentStatus == ApplicationStatus.interview && !selected.contains('interview')) {
                        currentStatus = ApplicationStatus.applied;
                      }

                      final original = _application!;
                      final updated = original.copyWith(
                        reachedStages: selected.toList(),
                        status: currentStatus,
                      );

                      try {
                        final saved = await widget.repository
                            .updateApplication(updated, original: original);
                        if (mounted) {
                          setState(() => _application = saved);
                          UIHelper.showSuccessSnackBar(
                            context,
                            isEn ? 'Stage history updated' : 'Riwayat tahap berhasil diperbarui',
                          );
                        }
                      } catch (e) {
                        if (mounted) await UIHelper.showApplicationWriteError(context, e);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: primaryFg,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      isEn ? 'Save History' : 'Simpan Riwayat',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _updateStatus(ApplicationStatus newStatus) async {
    if (_application == null || _application!.status == newStatus) return;

    // Dialog pintar jika melompat langsung ke Offering tanpa pernah tercatat interview
    bool? includeInterview;
    if (newStatus == ApplicationStatus.offering &&
        !_application!.reachedStages.contains('interview') &&
        _application!.status != ApplicationStatus.interview) {
      includeInterview = await _promptInterviewConfirmationOnOffering();
      if (includeInterview == null) {
        // Pengguna membatalkan
        return;
      }
    }

    HapticFeedback.selectionClick();
    final prevApp = _application!;
    final stages = Set<String>.from(prevApp.reachedStages);
    stages.add('applied');
    if (includeInterview == true) {
      stages.add('interview');
    }
    stages.add(newStatus.name.toLowerCase());

    final updated = prevApp.copyWith(
      status: newStatus,
      reachedStages: stages.toList(),
    );

    setState(() {
      _application = updated;
    });

    try {
      final saved = await widget.repository.updateApplication(
        updated,
        original: prevApp,
      );
      if (mounted) {
        setState(() {
          _application = saved;
        });
        UIHelper.showSuccessSnackBar(
          context,
          LanguageManager.isEnglish
              ? 'Status updated to ${AppStrings.localizedStatus(newStatus)}'
              : 'Status diubah ke ${newStatus.label}',
        );
        if (newStatus == ApplicationStatus.accepted) {
          _promptAddToCurrentlyWorking(saved);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _application = prevApp);
        await UIHelper.showApplicationWriteError(context, e);
      }
    }
  }

  Future<void> _promptAddToCurrentlyWorking(JobApplication app) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMono = ThemeManager.isMonochrome;
    DateTime startDate = DateTime.now();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final cardBg = AppColors.getSurface(isDark: isDark, isMonochrome: isMono);
            final borderColor = AppColors.getBorder(isDark: isDark, isMonochrome: isMono);
            final primaryColor = isMono
                ? (isDark ? Colors.white : const Color(0xFF18181B))
                : AppColors.pastelLime;

            return Container(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(modalCtx).padding.bottom),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                border: Border.all(color: borderColor, width: 0.8),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF3F3F46) : const Color(0xFFD4D4D8),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppStrings.acceptedPromptTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppStrings.acceptedPromptMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Job details chip
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: borderColor, width: 0.8),
                    ),
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.building_2_fill, size: 18, color: isDark ? AppColors.pastelLime : const Color(0xFF18181B)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.positionTitle,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${app.companyName} • ${app.employmentType.label}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Start Date Picker Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppStrings.startDateLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                        ),
                      ),
                      GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: startDate,
                            firstDate: DateTime(1990),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setModalState(() => startDate = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: borderColor, width: 0.8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(CupertinoIcons.calendar, size: 14, color: isDark ? AppColors.textHintDark : AppColors.textHint),
                              const SizedBox(width: 6),
                              Text(
                                DateFormat('dd MMM yyyy').format(startDate),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Action Buttons
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(modalCtx);
                      try {
                        final resume = await widget.repository.getUserResume();
                        final formattedP = '${DateFormat('MMM yyyy').format(startDate)} - ${AppStrings.presentLabel}';
                        final newExp = ExperienceItem(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          companyOrProject: app.companyName,
                          position: app.positionTitle,
                          cityCountry: app.location ?? '',
                          period: formattedP,
                          startDate: startDate,
                          isCurrentlyWorking: true,
                          employmentType: app.employmentType.label,
                          monthlySalary: app.salaryExpectation,
                          notes: app.notes,
                        );

                        var exps = List<ExperienceItem>.from(resume?.experiences ?? []);
                        exps = exps.map((e) => e.copyWith(isCurrentlyWorking: false)).toList();
                        exps.insert(0, newExp);

                        final updatedResume = (resume ??
                                UserResume(
                                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                                  userId: 'current_user',
                                  fullName: '',
                                  email: '',
                                  phoneNumber: '',
                                  cityCountry: '',
                                ))
                            .copyWith(experiences: exps);

                        await widget.repository.saveUserResume(updatedResume);
                        widget.repository.notifyDataChanged();

                        if (mounted) {
                          UIHelper.showSuccessSnackBar(
                            context,
                            LanguageManager.isEnglish
                                ? 'Added as Currently Working in Career!'
                                : 'Ditambahkan ke Pekerjaan Aktif di Karir!',
                          );
                        }
                      } catch (e) {
                        if (mounted) UIHelper.handleError(context, e);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: isMono
                          ? (isDark ? const Color(0xFF18181B) : Colors.white)
                          : AppColors.textOnPastel,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      AppStrings.acceptedPromptConfirm,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(modalCtx),
                    child: Text(
                      AppStrings.acceptedPromptLater,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textHintDark : AppColors.textHint,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _deleteApplication() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(AppStrings.deleteApplicationConfirmTitle),
        content: Text(AppStrings.deleteApplicationConfirmMessage),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppStrings.cancel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppStrings.delete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await widget.repository.deleteApplication(widget.applicationId);
        if (mounted) {
          UIHelper.showSuccessSnackBar(context, AppStrings.successDeleted);
          Navigator.of(context).pop(true);
        }
      } catch (e) {
        if (mounted) UIHelper.handleError(context, e);
      }
    }
  }

  Future<void> _updateLogResult(ApplicationLog log, String newResult) async {
    final prevLogs = List<ApplicationLog>.from(_logs);
    final updated = log.copyWith(result: newResult);
    setState(() {
      final index = _logs.indexWhere((l) => l.id == log.id);
      if (index != -1) {
        _logs[index] = updated;
      }
    });

    try {
      await widget.repository.updateApplicationLog(updated, original: log);
      if (mounted) {
        UIHelper.showSuccessSnackBar(
          context,
          LanguageManager.isEnglish
              ? 'Stage "${log.stageName}" status set to ${AppStrings.localizedResult(newResult)}'
              : 'Status tahap "${log.stageName}" diubah ke $newResult',
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _logs = prevLogs);
        UIHelper.handleError(context, e);
      }
    }
  }

  Future<void> _showUpdateStageResultSheet(ApplicationLog log) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    HapticFeedback.lightImpact();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final sheetBg = isDark ? AppColors.surfaceDark : Colors.white;

        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(
              20, 12, 20, 20 + MediaQuery.of(ctx).padding.bottom),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.22)
                          : Colors.black.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppStrings.updateStageStatusTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${log.stageName} • ${_application?.companyName ?? ''}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),

                _buildStageOptionTile(
                  title: AppStrings.stageOptionPassed,
                  icon: CupertinoIcons.checkmark_circle_fill,
                  color: const Color(0xFF10B981),
                  isDark: isDark,
                  isSelected: log.result == 'Lolos' || log.result == 'Selesai' || log.result == 'Passed',
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _updateLogResult(log, 'Lolos');
                  },
                ),
                const SizedBox(height: 8),

                _buildStageOptionTile(
                  title: AppStrings.stageOptionNext,
                  icon: CupertinoIcons.arrow_right_circle_fill,
                  color: const Color(0xFF3B82F6),
                  isDark: isDark,
                  isSelected: false,
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _updateLogResult(log, 'Lolos');
                    if (mounted) _showAddStageSheet();
                  },
                ),
                const SizedBox(height: 8),

                _buildStageOptionTile(
                  title: AppStrings.stageOptionOffering,
                  icon: CupertinoIcons.sparkles,
                  color: const Color(0xFFF59E0B),
                  isDark: isDark,
                  isSelected: log.result == 'Diterima' || log.result == 'Offering' || log.result == 'Accepted',
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _updateLogResult(log, 'Diterima');
                    await _updateStatus(ApplicationStatus.offering);
                  },
                ),
                const SizedBox(height: 8),

                _buildStageOptionTile(
                  title: AppStrings.stageOptionWaiting,
                  icon: CupertinoIcons.hourglass,
                  color: isDark
                      ? const Color(0xFFA1A1AA)
                      : const Color(0xFF71717A),
                  isDark: isDark,
                  isSelected: log.result == 'Waiting' ||
                      log.result == 'Menunggu',
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _updateLogResult(log, 'Waiting');
                  },
                ),
                const SizedBox(height: 8),

                _buildStageOptionTile(
                  title: AppStrings.stageOptionFailed,
                  icon: CupertinoIcons.xmark_circle_fill,
                  color: const Color(0xFFEF4444),
                  isDark: isDark,
                  isSelected: log.result == 'Gagal' ||
                      log.result == 'Ditolak' ||
                      log.result == 'Rejected' ||
                      log.result == 'Failed',
                  onTap: () async {
                    Navigator.pop(ctx);
                    await _updateLogResult(log, 'Gagal');
                    await _updateStatus(ApplicationStatus.rejected);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStageOptionTile({
    required String title,
    required IconData icon,
    required Color color,
    required bool isDark,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: isSelected ? 1.5 : 0.8,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimary,
                ),
              ),
            ),
            if (isSelected)
              Icon(CupertinoIcons.checkmark_alt, color: color, size: 18)
            else
              Icon(
                CupertinoIcons.chevron_forward,
                size: 14,
                color: isDark
                    ? AppColors.textHintDark
                    : AppColors.textHint,
              ),
          ],
        ),
      ),
    );
  }

  void _showAddStageSheet() => _showStageFormSheet();

  void _showEditStageSheet(ApplicationLog log) => _showStageFormSheet(logToEdit: log);

  Future<void> _showStageFormSheet({ApplicationLog? logToEdit}) async {
    final isEditing = logToEdit != null;
    final stageNameController =
        TextEditingController(text: logToEdit?.stageName ?? '');
    final interviewerController =
        TextEditingController(text: logToEdit?.interviewerName ?? '');
    final linkController =
        TextEditingController(text: logToEdit?.meetingLink ?? '');
    final notesController =
        TextEditingController(text: logToEdit?.notes ?? '');
    DateTime scheduledDate = logToEdit?.scheduledAt ??
        DateTime.now().add(const Duration(days: 1));
    bool hasSchedule = logToEdit == null || logToEdit.scheduledAt != null;
    String selectedResult = logToEdit?.result ?? 'Waiting';
    bool isSubmitting = false;

    final quickStages = [
      'HR Screening',
      'Technical Test',
      'User Interview',
      'Final Interview',
      'Offering Call',
    ];

    final resultsList = [
      'Waiting',
      'Lolos',
      'Selesai',
      'Diterima',
      'Gagal',
    ];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final sheetBg = isDark ? AppColors.surfaceDark : Colors.white;
            final insetBg =
                isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5);
            final borderColor =
                isDark ? AppColors.borderDark : AppColors.borderLight;
            final badgeBg = isDark
                ? const Color(0xFF3F3F46)
                : const Color(0xFFE4E4E7);

            return Container(
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 10),
                        // iOS Top Pill Indicator
                        Center(
                          child: Container(
                            width: 38,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.22)
                                  : Colors.black.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // iOS Nav Header: [Batal] [Judul] [Simpan]
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: SizedBox(
                            height: 44,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: isSubmitting
                                        ? null
                                        : () => Navigator.pop(context),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10, horizontal: 4),
                                      child: Text(
                                        AppStrings.cancel,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                          color: isDark
                                              ? AppColors.textSecondaryDark
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Text(
                                  isEditing
                                      ? (LanguageManager.isEnglish ? 'Edit Stage' : 'Edit Tahap')
                                      : (LanguageManager.isEnglish ? 'New Stage' : 'Tahap Baru'),
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.3,
                                    color: isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: (isSubmitting ||
                                            stageNameController.text
                                            .trim()
                                            .isEmpty)
                                    ? null
                                    : () async {
                                        if (stageNameController.text
                                            .trim()
                                            .isEmpty) {
                                          return;
                                        }

                                        setSheetState(
                                            () => isSubmitting = true);
                                        HapticFeedback.mediumImpact();

                                        try {
                                          if (isEditing) {
                                            final updatedLog = ApplicationLog(
                                              id: logToEdit.id,
                                              applicationId: logToEdit.applicationId,
                                              userId: logToEdit.userId,
                                              createdAt: logToEdit.createdAt,
                                              stageName: stageNameController
                                                  .text
                                                  .trim(),
                                              scheduledAt: hasSchedule ? scheduledDate : null,
                                              interviewerName:
                                                  interviewerController
                                                          .text
                                                          .trim()
                                                          .isEmpty
                                                      ? null
                                                      : interviewerController
                                                          .text
                                                          .trim(),
                                              meetingLink: linkController
                                                      .text
                                                      .trim()
                                                      .isEmpty
                                                  ? null
                                                  : linkController.text
                                                      .trim(),
                                              notes: notesController.text
                                                      .trim()
                                                      .isEmpty
                                                  ? null
                                                  : notesController.text
                                                      .trim(),
                                              result: selectedResult,
                                            );
                                            await widget.repository
                                                .updateApplicationLog(
                                                  updatedLog,
                                                  original: logToEdit,
                                                );
                                            if (context.mounted) {
                                              Navigator.of(context).pop();
                                              UIHelper.showSuccessSnackBar(
                                                  context,
                                                  LanguageManager.isEnglish
                                                      ? 'Recruitment stage updated successfully'
                                                      : 'Tahap rekrutmen berhasil diperbarui');
                                            }
                                          } else {
                                            final log = ApplicationLog(
                                              id: '',
                                              applicationId:
                                                  widget.applicationId,
                                              userId: '',
                                              stageName: stageNameController
                                                  .text
                                                  .trim(),
                                              scheduledAt: scheduledDate,
                                              interviewerName:
                                                  interviewerController
                                                          .text
                                                          .trim()
                                                          .isEmpty
                                                      ? null
                                                      : interviewerController
                                                          .text
                                                          .trim(),
                                              meetingLink: linkController
                                                      .text
                                                      .trim()
                                                      .isEmpty
                                                  ? null
                                                  : linkController.text
                                                      .trim(),
                                              notes: notesController.text
                                                      .trim()
                                                      .isEmpty
                                                  ? null
                                                  : notesController.text
                                                      .trim(),
                                              result: selectedResult,
                                            );
                                            await widget.repository
                                                .createApplicationLog(log);
                                            if (context.mounted) {
                                              Navigator.of(context).pop();
                                              UIHelper.showSuccessSnackBar(
                                                  context,
                                                  LanguageManager.isEnglish
                                                      ? 'Interview stage added successfully'
                                                      : 'Tahap wawancara berhasil ditambahkan');
                                            }
                                          }
                                          _loadData();
                                        } catch (e) {
                                          if (context.mounted) {
                                            setSheetState(
                                                () => isSubmitting = false);
                                            UIHelper.handleError(context, e);
                                          }
                                        }
                                      },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 10, horizontal: 4),
                                  child: isSubmitting
                                      ? SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: isDark
                                                ? Colors.white
                                                : const Color(0xFF18181B),
                                          ),
                                        )
                                      : Text(
                                          AppStrings.save,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: stageNameController
                                                    .text
                                                    .trim()
                                                    .isNotEmpty
                                                ? (isDark
                                                    ? Colors.white
                                                    : const Color(
                                                        0xFF18181B))
                                                : (isDark
                                                    ? AppColors.textHintDark
                                                    : AppColors.textHint),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Divider(
                      height: 1,
                      thickness: 0.8,
                      color: borderColor,
                    ),
                    const SizedBox(height: 18),

                        // Section 1: TIPE TAHAP
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            LanguageManager.isEnglish ? 'STAGE TYPE' : 'TIPE TAHAP',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: isDark
                                  ? AppColors.textHintDark
                                  : AppColors.textHint,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 20),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: insetBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: borderColor, width: 0.8),
                            ),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: quickStages.map((stage) {
                                  final isSelected =
                                      stageNameController.text.trim() ==
                                          stage;
                                  return GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setSheetState(() {
                                        stageNameController.text = stage;
                                      });
                                    },
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? (isDark
                                                ? const Color(0xFF3F3F46)
                                                : const Color(0xFF18181B))
                                            : Colors.transparent,
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        boxShadow: isSelected
                                            ? [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(
                                                          alpha: isDark
                                                              ? 0.3
                                                              : 0.12),
                                                  blurRadius: 6,
                                                  offset:
                                                      const Offset(0, 2),
                                                )
                                              ]
                                            : null,
                                      ),
                                      child: Text(
                                        stage,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          letterSpacing: -0.2,
                                          color: isSelected
                                              ? Colors.white
                                              : (isDark
                                                  ? AppColors
                                                      .textSecondaryDark
                                                  : AppColors.textSecondary),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Section 2: INFORMASI UTAMA
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            LanguageManager.isEnglish ? 'MAIN INFORMATION' : 'INFORMASI UTAMA',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: isDark
                                  ? AppColors.textHintDark
                                  : AppColors.textHint,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Inset Grouped Form Card
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 20),
                          child: Container(
                            decoration: BoxDecoration(
                              color: insetBg,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                  color: borderColor, width: 0.8),
                            ),
                            child: Column(
                              children: [
                                // Nama Tahap
                                _buildInsetRow(
                                  icon: CupertinoIcons.layers_fill,
                                  badgeBg: badgeBg,
                                  isDark: isDark,
                                  child: TextField(
                                    controller: stageNameController,
                                    onChanged: (_) =>
                                        setSheetState(() {}),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? AppColors.textPrimaryDark
                                          : AppColors.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: LanguageManager.isEnglish
                                          ? 'Stage name (e.g. HR Interview)'
                                          : 'Nama tahap (misal: HR Interview)',
                                      hintStyle: TextStyle(
                                        fontSize: 14,
                                        color: isDark
                                            ? AppColors.textHintDark
                                            : AppColors.textHint,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 12),
                                    ),
                                  ),
                                ),
                                Divider(
                                    height: 1,
                                    thickness: 0.8,
                                    indent: 52,
                                    color: borderColor),

                                // Pewawancara
                                _buildInsetRow(
                                  icon: CupertinoIcons.person_fill,
                                  badgeBg: badgeBg,
                                  isDark: isDark,
                                  child: TextField(
                                    controller: interviewerController,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? AppColors.textPrimaryDark
                                          : AppColors.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: LanguageManager.isEnglish
                                          ? 'Interviewer (e.g. Sarah)'
                                          : 'Pewawancara (misal: Ibu Sarah)',
                                      hintStyle: TextStyle(
                                        fontSize: 14,
                                        color: isDark
                                            ? AppColors.textHintDark
                                            : AppColors.textHint,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 12),
                                    ),
                                  ),
                                ),
                                Divider(
                                    height: 1,
                                    thickness: 0.8,
                                    indent: 52,
                                    color: borderColor),

                                // Jadwal & Waktu Tile
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () async {
                                    HapticFeedback.selectionClick();
                                    final firstDate = DateTime(1990);
                                    final lastDate = DateTime(2100);
                                    final initialDate = scheduledDate.isBefore(firstDate)
                                        ? firstDate
                                        : (scheduledDate.isAfter(lastDate) ? lastDate : scheduledDate);

                                    final pickedDate = await showDatePicker(
                                      context: context,
                                      initialDate: initialDate,
                                      firstDate: firstDate,
                                      lastDate: lastDate,
                                    );
                                    if (pickedDate != null &&
                                        context.mounted) {
                                      final pickedTime = await showTimePicker(
                                        context: context,
                                        initialTime: TimeOfDay.fromDateTime(
                                            scheduledDate),
                                      );
                                      if (pickedTime != null) {
                                        setSheetState(() {
                                          hasSchedule = true;
                                          scheduledDate = DateTime(
                                            pickedDate.year,
                                            pickedDate.month,
                                            pickedDate.day,
                                            pickedTime.hour,
                                            pickedTime.minute,
                                          );
                                        });
                                      }
                                    }
                                  },
                                  child: _buildInsetRow(
                                    icon: CupertinoIcons.calendar,
                                    badgeBg: badgeBg,
                                    isDark: isDark,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 10),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            hasSchedule
                                                ? DateFormat('dd MMM yyyy, HH:mm').format(scheduledDate)
                                                : (LanguageManager.isEnglish ? 'Unscheduled' : 'Belum dijadwalkan'),
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: isDark
                                                  ? AppColors
                                                      .textPrimaryDark
                                                  : AppColors.textPrimary,
                                            ),
                                          ),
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
                                ),
                                Divider(
                                    height: 1,
                                    thickness: 0.8,
                                    indent: 52,
                                    color: borderColor),

                                // Tautan Meeting / Lokasi
                                _buildInsetRow(
                                  icon: CupertinoIcons.videocam_fill,
                                  badgeBg: badgeBg,
                                  isDark: isDark,
                                  child: TextField(
                                    controller: linkController,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? AppColors.textPrimaryDark
                                          : AppColors.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: LanguageManager.isEnglish
                                          ? 'Meeting Link / Zoom / Office Location'
                                          : 'Tautan Google Meet / Zoom / Lokasi',
                                      hintStyle: TextStyle(
                                        fontSize: 14,
                                        color: isDark
                                            ? AppColors.textHintDark
                                            : AppColors.textHint,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 12),
                                    ),
                                  ),
                                ),
                                Divider(
                                    height: 1,
                                    thickness: 0.8,
                                    indent: 52,
                                    color: borderColor),

                                // Catatan / Kisi-kisi
                                _buildInsetRow(
                                  icon: CupertinoIcons.doc_text_fill,
                                  badgeBg: badgeBg,
                                  isDark: isDark,
                                  child: TextField(
                                    controller: notesController,
                                    maxLines: 2,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? AppColors.textPrimaryDark
                                          : AppColors.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: LanguageManager.isEnglish
                                          ? 'Prep notes / questions to ask...'
                                          : 'Catatan / kisi-kisi persiapan...',
                                      hintStyle: TextStyle(
                                        fontSize: 14,
                                        color: isDark
                                            ? AppColors.textHintDark
                                            : AppColors.textHint,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 12),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),

                        // Section 3: STATUS HASIL TAHAP
                        if (isEditing) ...[
                          const SizedBox(height: 20),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              LanguageManager.isEnglish ? 'STAGE RESULT STATUS' : 'STATUS HASIL TAHAP',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                color: isDark
                                    ? AppColors.textHintDark
                                    : AppColors.textHint,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: insetBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                    color: borderColor, width: 0.8),
                              ),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: resultsList.map((res) {
                                    final isSelected = selectedResult == res;
                                    final resColor = _getLogResultColor(res);
                                    return GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setSheetState(() => selectedResult = res);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? resColor.withValues(alpha: 0.18)
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: isSelected
                                                ? resColor
                                                : Colors.transparent,
                                            width: 1,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 7,
                                              height: 7,
                                              decoration: BoxDecoration(
                                                color: resColor,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              AppStrings.localizedResult(res),
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: isSelected
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: isSelected
                                                    ? (isDark
                                                        ? Colors.white
                                                        : const Color(
                                                            0xFF18181B))
                                                    : (isDark
                                                        ? AppColors
                                                            .textSecondaryDark
                                                        : AppColors
                                                            .textSecondary),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    stageNameController.dispose();
    interviewerController.dispose();
    linkController.dispose();
    notesController.dispose();
  }

  Widget _buildInsetRow({
    required IconData icon,
    required Color badgeBg,
    required bool isDark,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              icon,
              size: 16,
              color: isDark ? Colors.white70 : const Color(0xFF52525B),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: child),
        ],
      ),
    );
  }

  Future<void> _handleDeleteCvAttachment() async {
    final app = _application;
    if (app == null || (app.cvFileUrl == null && app.cvFileName == null)) return;

    HapticFeedback.lightImpact();

    final action = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(AppStrings.manageAttachment),
        message: Text(app.cvFileName ?? (LanguageManager.isEnglish ? 'Google Drive Document' : 'Berkas Google Drive')),
        actions: [
          if (app.cvFileUrl != null && app.cvFileUrl!.isNotEmpty)
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(ctx, 'delete_drive'),
              child: Text(AppStrings.deleteFromDrive),
            ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(ctx, 'detach_only'),
            child: Text(AppStrings.detachOnly),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx),
          child: Text(AppStrings.cancel),
        ),
      ),
    );

    if (action == null || !mounted) return;

    try {
      final saved = await widget.repository.updateApplication(
        app.copyWith(clearCvFile: true),
        original: app,
      );
      if (mounted) setState(() => _application = saved);
      if (action == 'delete_drive' && saved.cvFileUrl == null) {
        final profile = await widget.repository.getCurrentUserProfile();
        await deleteDetachedCv(
          app.cvFileUrl!,
          expectedEmail: profile?.id == app.userId ? profile!.email : '',
        );
      } else if (mounted) {
        UIHelper.showSuccessSnackBar(context, AppStrings.attachmentDetached);
      }
    } catch (e) {
      if (mounted) UIHelper.handleError(context, e);
    }
  }

  Future<void> _openCoverLetterGenerator() async {
    final app = _application;
    if (app == null) return;
    HapticFeedback.lightImpact();

    final resume = await widget.repository.getUserResume();
    if (!mounted) return;

    final baseResume = resume ??
        UserResume.empty(
          app.userId,
          fullName: 'Pelamar AppliQ',
        );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DocumentPreviewScreen(
          resume: baseResume,
          initialTab: 1, // Surat Lamaran
          initialCompanyName: app.companyName,
          initialPosition: app.positionTitle,
          initialCompanyAddress: app.location,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
        body: const Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: 60),
            child: AppliqLoading(),
          ),
        ),
      );
    }

    if (_application == null) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
        appBar: AppBar(
          backgroundColor: isDark ? AppColors.backgroundDark : AppColors.background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(CupertinoIcons.back),
            color: isDark ? Colors.white : const Color(0xFF18181B),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: AppErrorStateWidget(
          title: NetworkHelper.isNetworkError(_loadError)
              ? AppStrings.connectionIssueTitle
              : null,
          message: NetworkHelper.isNetworkError(_loadError)
              ? AppStrings.connectionIssueDesc
              : UIHelper.parseErrorMessage(_loadError),
          onRetry: _loadData,
        ),
      );
    }

    final app = _application!;
    final feedback = StatusHelper.getFeedbackText(app.status, app.appliedDate);

    return ValueListenableBuilder<AccentThemeMode>(
      valueListenable: ThemeManager.accentNotifier,
      builder: (context, accentMode, _) {
        final isMono = accentMode == AccentThemeMode.monochrome;
        final cardBg = AppColors.getSurface(isDark: isDark, isMonochrome: isMono);
        final cardBorder = AppColors.getBorder(isDark: isDark, isMonochrome: isMono);
        final scaffoldBg = AppColors.getBackground(isDark: isDark, isMonochrome: isMono);

        // Saat berada di light mode dan non-monochrome, background menu hitam AppliQ (0xFF18181B) agar icon pastel tetap terlihat jelas
        final useDarkMenu = isDark || (!isDark && !isMono);
        final menuBg = (!isDark && !isMono) ? const Color(0xFF18181B) : cardBg;
        final menuBorder = (!isDark && !isMono) ? const Color(0xFF27272A) : cardBorder;
        final menuTextColor = useDarkMenu ? AppColors.textPrimaryDark : AppColors.textPrimary;
        final menuIconColor = useDarkMenu ? Colors.white : const Color(0xFF18181B);

        return Scaffold(
          backgroundColor: scaffoldBg,
          appBar: AppBar(
            backgroundColor: scaffoldBg,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(CupertinoIcons.back),
              color: isDark ? Colors.white : const Color(0xFF18181B),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              AppStrings.applicationDetailTitle,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            actions: [
              Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: useDarkMenu ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
                ),
                child: PopupMenuButton<String>(
                  icon: Icon(
                    CupertinoIcons.ellipsis_vertical,
                    size: 20,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                  position: PopupMenuPosition.under,
                  offset: const Offset(0, 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: menuBorder,
                      width: 0.8,
                    ),
                  ),
                  color: menuBg,
                  elevation: 4,
                  onSelected: (value) async {
                    if (value == 'cover_letter') {
                      _openCoverLetterGenerator();
                    } else if (value == 'edit') {
                      final updated = await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ApplicationFormScreen(
                            repository: widget.repository,
                            applicationToEdit: app,
                          ),
                        ),
                      );
                      if (updated == true) _loadData();
                    } else if (value == 'stages') {
                      _showEditReachedStagesSheet();
                    } else if (value == 'delete') {
                      _deleteApplication();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem<String>(
                      value: 'cover_letter',
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.doc_plaintext,
                            size: 18,
                            color: isMono
                                ? menuIconColor
                                : AppColors.pastelLavender,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              LanguageManager.isEnglish ? 'Generate Cover Letter' : 'Buat Cover Letter',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: menuTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.pencil,
                            size: 18,
                            color: menuIconColor,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              AppStrings.edit,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: menuTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'stages',
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.slider_horizontal_3,
                            size: 18,
                            color: isMono
                                ? menuIconColor
                                : AppColors.pastelSky,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              LanguageManager.isEnglish ? 'Correct Stage History' : 'Koreksi Riwayat Tahap',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: menuTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(height: 1),
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            CupertinoIcons.trash,
                            size: 18,
                            color: AppColors.expense,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              AppStrings.delete,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.expense,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
                16, 12, 16, MediaQuery.of(context).padding.bottom + 90),
            children: [
              // Header Card with Notch Pill
              NotchedCard(
                padding: const EdgeInsets.all(20),
                borderRadius: 22,
                showTopNotch: true,
                showBottomNotch: false,
                backgroundColor: cardBg,
                borderColor: cardBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            app.positionTitle,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                            ),
                          ),
                        ),
                        StatusBadge(status: app.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      app.companyName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Status Dynamic Feedback Alert Banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: StatusHelper.getStatusColor(app.status).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: StatusHelper.getStatusColor(app.status).withValues(alpha: 0.25),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            CupertinoIcons.info_circle_fill,
                            size: 16,
                            color: isDark ? StatusHelper.getStatusColor(app.status) : AppColors.textPrimary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              feedback,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                                color: isDark ? StatusHelper.getStatusColor(app.status) : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Quick Status Update Selector
                    Text(
                      '${AppStrings.updateStatus}:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                        color: isDark ? AppColors.textHintDark : AppColors.textHint,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ApplicationStatus.values.map((st) {
                          final isSelected = app.status == st;
                          final activeBg = isMono
                              ? (isDark ? Colors.white : const Color(0xFF18181B))
                              : StatusHelper.getStatusColor(st);
                          final activeFg = isMono
                              ? (isDark ? const Color(0xFF18181B) : Colors.white)
                              : AppColors.textOnPastel;
                          final inactiveBg = isMono
                              ? (isDark ? AppColors.surfaceVariantDark : AppColors.surfaceVariant)
                              : (isDark ? AppColors.darkSurfaceVariantPastel : AppColors.lightSurfaceVariantPastel);
                          final inactiveBorder = isMono
                              ? (isDark ? AppColors.borderDark : AppColors.borderLight)
                              : (isDark ? AppColors.darkBorderPastel : AppColors.lightBorderPastel);

                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: InkWell(
                              onTap: () => _updateStatus(st),
                              borderRadius: BorderRadius.circular(100),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isSelected ? activeBg : inactiveBg,
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                    color: isSelected ? activeBg : inactiveBorder,
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  AppStrings.localizedStatus(st),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    letterSpacing: -0.2,
                                    color: isSelected
                                        ? activeFg
                                        : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),

          const SizedBox(height: 16),

          // Detail Attributes Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: cardBorder,
                width: 0.8,
              ),
            ),
            child: Column(
              children: [
                _buildInfoRow(AppStrings.appliedDateLabel, DateFormat('dd MMMM yyyy').format(app.appliedDate), CupertinoIcons.calendar, isDark),
                const Divider(height: 20),
                _buildInfoRow(AppStrings.workSystemLabel, AppStrings.localizedWorkSystem(app.workSystem), CupertinoIcons.briefcase, isDark),
                const Divider(height: 20),
                _buildInfoRow(AppStrings.jobSourceLabel, app.jobPortalCustom ?? AppStrings.localizedJobPortal(app.jobPortal), CupertinoIcons.globe, isDark),
                if (app.location != null && app.location!.trim().isNotEmpty) ...[
                  const Divider(height: 20),
                  Semantics(button:true, hint:'Google Maps',
                    child: InkWell(
                      borderRadius:BorderRadius.circular(12),
                      onTap:()=>UIHelper.openUrl(context,companyMapUrl(app.companyName,app.location!)),
                      child:_buildLocationBlock(app.location!, isDark))),
                ],
                if (app.salaryExpectation != null) ...[
                  const Divider(height: 20),
                  _buildInfoRow(AppStrings.salaryExpectation, 'Rp ${NumberFormat('#,###').format(app.salaryExpectation)}', CupertinoIcons.creditcard, isDark),
                ],
                if (app.salaryOffered != null) ...[
                  const Divider(height: 20),
                  _buildInfoRow(AppStrings.salaryOffered, 'Rp ${NumberFormat('#,###').format(app.salaryOffered)}', CupertinoIcons.creditcard_fill, isDark),
                ],
                if (app.jobUrl != null && app.jobUrl!.isNotEmpty) ...[
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(CupertinoIcons.link, size: 18, color: isDark ? AppColors.textHintDark : AppColors.textHint),
                          const SizedBox(width: 8),
                          Text(AppStrings.jobUrlLabel, style: TextStyle(color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary)),
                        ],
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: isDark
                              ? (isMono ? Colors.white : AppColors.pastelLime)
                              : const Color(0xFF18181B),
                        ),
                        icon: const Icon(CupertinoIcons.arrow_up_right_square, size: 14),
                        label: Text(
                          AppStrings.openUrl,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onPressed: () => UIHelper.openUrl(context, app.jobUrl),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          if (app.notes != null && app.notes!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: cardBorder,
                  width: 0.8,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.notesTitle,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ExpandableNotes(
                    app.notes!,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Google Drive Document Attachment Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: cardBorder,
                width: 0.8,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF27272A)
                                : const Color(0xFFF4F4F5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            CupertinoIcons.cloud_upload_fill,
                            size: 15,
                            color: isDark ? Colors.white70 : const Color(0xFF3F3F46),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          AppStrings.attachedDriveFiles,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if ((app.cvFileName?.isNotEmpty ?? false) ||
                    (app.cvFileUrl?.isNotEmpty ?? false)) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.3),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withValues(alpha: isDark ? 0.2 : 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(CupertinoIcons.doc_fill, size: 18, color: isDark ? const Color(0xFF10B981) : const Color(0xFF18181B)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (app.cvFileName?.isNotEmpty ?? false) ? app.cvFileName! : 'CV',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'AppliQ / ${app.companyName}_${app.positionTitle}'.replaceAll(' ', '_'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: isDark ? AppColors.textHintDark : AppColors.textHint,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (app.cvFileUrl != null && app.cvFileUrl!.isNotEmpty) ...[
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withValues(alpha: isDark ? 0.2 : 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: IconButton(
                              icon: Icon(CupertinoIcons.arrow_up_right_square, size: 15, color: isDark ? const Color(0xFF10B981) : const Color(0xFF18181B)),
                              tooltip: AppStrings.openInDrive,
                              padding: EdgeInsets.zero,
                              onPressed: () => UIHelper.openUrl(context, app.cvFileUrl),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withValues(alpha: isDark ? 0.2 : 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: IconButton(
                            icon: const Icon(CupertinoIcons.trash, size: 15, color: Color(0xFFEF4444)),
                            tooltip: AppStrings.delete,
                            padding: EdgeInsets.zero,
                            onPressed: _handleDeleteCvAttachment,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Row(
                    children: [
                      Icon(
                        CupertinoIcons.info_circle,
                        size: 14,
                        color: isDark ? AppColors.textHintDark : AppColors.textHint,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          AppStrings.noCvAttached,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? AppColors.textHintDark : AppColors.textHint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Recruitment Stage Timeline Section
          Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,
            children: [
              Text(
                AppStrings.recruitmentStages,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: isDark
                      ? (isMono ? Colors.white : AppColors.pastelLime)
                      : const Color(0xFF18181B),
                ),
                icon: const Icon(CupertinoIcons.plus_circle, size: 16),
                label: Text(
                  AppStrings.addStageBtn,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: _showAddStageSheet,
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (_logs.isEmpty)
            NotchedCard(
              padding: const EdgeInsets.all(24),
              borderRadius: 20,
              child: Center(
                child: Text(
                  AppStrings.noStagesMsg,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? AppColors.textHintDark : AppColors.textHint,
                  ),
                ),
              ),
            )
          else
            ..._logs.map((log) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: NotchedCard(
                  padding: const EdgeInsets.all(16),
                  borderRadius: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF27272A)
                                        : const Color(0xFFF4F4F5),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    CupertinoIcons.checkmark_seal_fill,
                                    size: 15,
                                    color: isDark ? Colors.white70 : const Color(0xFF3F3F46),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    log.stageName,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                      letterSpacing: -0.2,
                                      color: isDark
                                          ? AppColors.textPrimaryDark
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Clickable Stage Result Badge
                          GestureDetector(
                            onTap: () => _showUpdateStageResultSheet(log),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _getLogResultColor(log.result).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                  color: _getLogResultColor(log.result).withValues(alpha: 0.3),
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    AppStrings.localizedResult(log.result),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? _getLogResultColor(log.result) : AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    CupertinoIcons.chevron_down,
                                    size: 10,
                                    color: isDark ? _getLogResultColor(log.result) : AppColors.textPrimary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          PopupMenuButton<String>(
                            icon: Icon(
                              CupertinoIcons.ellipsis_vertical,
                              size: 16,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondary,
                            ),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight,
                                width: 0.8,
                              ),
                            ),
                            color: isDark
                                ? const Color(0xFF1E1E22)
                                : Colors.white,
                            elevation: 8,
                            onSelected: (value) async {
                              HapticFeedback.selectionClick();
                              if (value == 'edit') {
                                _showEditStageSheet(log);
                              } else if (value == 'delete') {
                                final confirm =
                                    await showCupertinoDialog<bool>(
                                  context: context,
                                  builder: (ctx) => CupertinoAlertDialog(
                                    title: Text(AppStrings.deleteStageConfirm),
                                    content: Text(
                                        AppStrings.deleteStageMsg(log.stageName)),
                                    actions: [
                                      CupertinoDialogAction(
                                        child: Text(AppStrings.cancel),
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                      ),
                                      CupertinoDialogAction(
                                        isDestructiveAction: true,
                                        child: Text(AppStrings.delete),
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true) {
                                  try {
                                    await widget.repository
                                        .deleteApplicationLog(log.id);
                                    UIHelper.showGlobalSuccessToast(
                                        AppStrings.stageDeletedSuccess);
                                    _loadData();
                                  } catch (e) {
                                    UIHelper.showGlobalErrorToast(
                                        UIHelper.parseErrorMessage(e));
                                  }
                                }
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'edit',
                                height: 38,
                                child: Row(
                                  children: [
                                    Icon(
                                      CupertinoIcons.pencil,
                                      size: 15,
                                      color: isDark
                                          ? AppColors.textPrimaryDark
                                          : AppColors.textPrimary,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      AppStrings.editStage,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? AppColors.textPrimaryDark
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const PopupMenuDivider(height: 1),
                              PopupMenuItem(
                                value: 'delete',
                                height: 38,
                                child: Row(
                                  children: [
                                    const Icon(
                                      CupertinoIcons.trash,
                                      size: 15,
                                      color: AppColors.expense,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      AppStrings.deleteStage,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.expense,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (log.scheduledAt != null) ...[
                        const SizedBox(height: 10),
                        Wrap(runSpacing:6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF27272A)
                                    : const Color(0xFFF4F4F5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    CupertinoIcons.calendar,
                                    size: 13,
                                    color: isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    DateFormat('dd MMM yyyy, HH:mm').format(log.scheduledAt!),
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
                            const SizedBox(width: 8),
                            if (_application != null)
                              GestureDetector(
                                onTap: () {
                                  CalendarHelper.syncScheduleToCalendar(
                                    context: context,
                                    companyName: _application!.companyName,
                                    positionTitle: _application!.positionTitle,
                                    stageName: log.stageName,
                                    scheduledAt: log.scheduledAt!,
                                    meetingLink: log.meetingLink,
                                    interviewer: log.interviewerName,
                                    notes: log.notes,
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF27272A)
                                        : const Color(0xFFF4F4F5),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isDark
                                          ? AppColors.borderDark
                                          : AppColors.borderLight,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        CupertinoIcons.calendar_badge_plus,
                                        size: 13,
                                        color: isDark
                                            ? const Color(0xFFE4E4E7)
                                            : const Color(0xFF18181B),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Sync',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? const Color(0xFFE4E4E7)
                                              : const Color(0xFF18181B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                      if (log.interviewerName != null && log.interviewerName!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.person,
                              size: 13,
                              color: isDark ? AppColors.textHintDark : AppColors.textHint,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${AppStrings.interviewerPrefix}${log.interviewerName}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (log.meetingLink != null && log.meetingLink!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.videocam,
                              size: 14,
                              color: isDark ? AppColors.textHintDark : AppColors.textHint,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                                child: GestureDetector(
                                  onTap: () => UIHelper.openUrl(context, log.meetingLink),
                                  child: Text(
                                  log.meetingLink!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? AppColors.primary : const Color(0xFF18181B),
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (log.notes != null && log.notes!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ExpandableNotes(
                          log.notes!, key:ValueKey(log.id),
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: isDark ? AppColors.textHintDark : AppColors.textHint,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
      },
    );
  }

  Color _getLogResultColor(String result) {
    switch (result.trim().toLowerCase()) {
      case 'lolos':
      case 'selesai':
      case 'passed':
      case 'done':
        return const Color(0xFF10B981);
      case 'diterima':
      case 'offering':
      case 'accepted':
        return const Color(0xFF059669);
      case 'gagal':
      case 'ditolak':
      case 'failed':
      case 'rejected':
      case 'tidak lolos':
        return const Color(0xFFEF4444);
      case 'waiting':
      case 'menunggu':
      default:
        return const Color(0xFFF59E0B);
    }
  }

  Widget _buildInfoRow(String title, String value, IconData icon, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 18,
                color: isDark ? AppColors.textHintDark : AppColors.textHint),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
              height: 1.35,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationBlock(String location, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              CupertinoIcons.location_solid,
              size: 17,
              color: isDark ? AppColors.textHintDark : AppColors.textHint,
            ),
            const SizedBox(width: 8),
            Text(
              AppStrings.locationLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondary,
              ),
            ),
            const Spacer(),
            Icon(CupertinoIcons.arrow_up_right_square, size:18,
              color:isDark ? AppColors.textSecondaryDark : AppColors.textPrimary),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
              width: 0.8,
            ),
          ),
          child: Text(
            location,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.4,
              letterSpacing: -0.2,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

String companyMapUrl(String company, String address) =>
    Uri.https('www.google.com', '/maps/search/', {
      'api':'1', 'query':'${company.trim()} ${address.trim()}'.trim()
    }).toString();
