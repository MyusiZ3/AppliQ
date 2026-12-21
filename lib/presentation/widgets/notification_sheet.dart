import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../core/localization/app_strings.dart';
import '../../data/models/job_application.dart';
import '../../data/models/application_log.dart';
import '../../services/notification_service.dart';
import '../../services/background_notification_service.dart';
import '../../utils/language_manager.dart';
import '../../utils/ui_helper.dart';
import 'company_editor.dart';
import 'hr_templates_sheet.dart';

class NotificationSheet extends StatefulWidget {
  final List<Map<String, dynamic>> upcomingSchedules;
  final List<JobApplication> staleApplications;
  final ValueChanged<JobApplication>? onOpen;
  final ValueChanged<String>? onMarkAsRead;
  final ValueChanged<List<String>>? onMarkAllAsRead;

  const NotificationSheet({
    super.key,
    required this.upcomingSchedules,
    required this.staleApplications,
    this.onOpen,
    this.onMarkAsRead,
    this.onMarkAllAsRead,
  });

  static void show(
    BuildContext context, {
    required List<Map<String, dynamic>> upcomingSchedules,
    required List<JobApplication> staleApplications,
    ValueChanged<JobApplication>? onOpen,
    ValueChanged<String>? onMarkAsRead,
    ValueChanged<List<String>>? onMarkAllAsRead,
  }) {
    Navigator.of(context)
        .push<JobApplication>(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => NotificationSheet(
          upcomingSchedules: upcomingSchedules,
          staleApplications: staleApplications,
          onOpen: onOpen,
          onMarkAsRead: onMarkAsRead,
          onMarkAllAsRead: onMarkAllAsRead,
        ),
      ),
    )
        .then((app) {
      if (context.mounted && app != null) onOpen?.call(app);
    });
  }

  @override
  State<NotificationSheet> createState() => _NotificationSheetState();
}

class _NotificationSheetState extends State<NotificationSheet> {
  late final List<JobApplication> _followUps;
  late bool _showFollowUps;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _followUps = [...widget.staleApplications]
      ..sort((a, b) => a.appliedDate.compareTo(b.appliedDate));
    _showFollowUps = widget.upcomingSchedules.isEmpty && _followUps.isNotEmpty;
  }

  Future<void> _markRead([JobApplication? app]) async {
    if (_saving || _followUps.isEmpty) return;
    setState(() => _saving = true);
    HapticFeedback.selectionClick();
    final ids =
        app == null ? _followUps.map((item) => item.id).toList() : [app.id];
    final markAll = widget.onMarkAllAsRead;
    final markOne = widget.onMarkAsRead;
    try {
      if (app == null) {
        await NotificationService.instance.markAllFollowUpsAsRead(ids);
        markAll?.call(ids);
      } else {
        await NotificationService.instance.markFollowUpAsRead(app.id);
        markOne?.call(app.id);
      }
      unawaited(BackgroundNotificationService.sync());
      if (!mounted) return;
      setState(() {
        _followUps.removeWhere((item) => ids.contains(item.id));
        if (_followUps.isEmpty) _showFollowUps = false;
      });
      UIHelper.showSuccessSnackBar(
          context,
          app == null
              ? AppStrings.markedAllAsReadToast
              : AppStrings.markedAsReadToast);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final ink = theme.colorScheme.onSurface;
    final muted = theme.brightness == Brightness.dark
        ? const Color(0xFFA1A1AA)
        : const Color(0xFF52525B);
    final subtle = theme.brightness == Brightness.dark
        ? const Color(0xFF303034)
        : const Color(0xFFF1F1F3);
    final agenda = widget.upcomingSchedules;
    final empty = agenda.isEmpty && _followUps.isEmpty;
    final count = _showFollowUps ? _followUps.length : agenda.length;

    Widget segment(String title, int total, bool selected) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Text('$title ($total)',
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(
                  fontSize: 13,
                  letterSpacing: -.15,
                  color: selected ? ink : muted,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
        );

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: theme.colorScheme.surface,
        title: Text(AppStrings.notificationCenterTitle),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 8),
            child: IconButton(
              tooltip: AppStrings.close,
              onPressed: () => Navigator.of(context).pop(),
              icon: CircleAvatar(
                radius: 15,
                backgroundColor: subtle,
                child: Icon(CupertinoIcons.xmark, size: 14, color: ink),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (!empty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<bool>(
                    backgroundColor: subtle,
                    thumbColor: theme.brightness == Brightness.dark
                        ? const Color(0xFF52525B)
                        : Colors.white,
                    groupValue: _showFollowUps,
                    onValueChanged: (value) {
                      if (value == null || value == _showFollowUps) return;
                      HapticFeedback.selectionClick();
                      setState(() => _showFollowUps = value);
                    },
                    children: {
                      false: segment(AppStrings.interviewAgendaSection,
                          agenda.length, !_showFollowUps),
                      true: segment(AppStrings.followUpNeededSection,
                          _followUps.length, _showFollowUps),
                    },
                  ),
                ),
              ),
            Expanded(
              child: count == 0
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              empty
                                  ? CupertinoIcons.checkmark_seal
                                  : _showFollowUps
                                      ? CupertinoIcons.envelope
                                      : CupertinoIcons.calendar,
                              size: 30,
                              color: muted,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              empty
                                  ? AppStrings.allSchedulesSafeTitle
                                  : _showFollowUps
                                      ? AppStrings.noUrgentReminders
                                      : AppStrings.noUpcomingScheduleTitle,
                              textAlign: TextAlign.center,
                              style: text.titleMedium,
                            ),
                            if (empty) ...[
                              const SizedBox(height: 4),
                              Text(
                                AppStrings.allSchedulesSafeDesc,
                                textAlign: TextAlign.center,
                                style: text.bodyMedium?.copyWith(color: muted),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      key: PageStorageKey(_showFollowUps),
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: count,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        thickness: .6,
                        indent: 62,
                        endIndent: 16,
                        color: ink.withValues(alpha: .12),
                      ),
                      itemBuilder: (context, index) {
                        final event = _showFollowUps ? null : agenda[index];
                        final app = event == null
                            ? _followUps[index]
                            : event['app'] as JobApplication;
                        final log = event?['log'] as ApplicationLog?;
                        return _ReminderRow(
                          key: ValueKey(log?.id ?? app.id),
                          app: app,
                          log: log,
                          muted: muted,
                          subtle: subtle,
                          onOpen: widget.onOpen == null
                              ? null
                              : () => Navigator.of(context).pop(app),
                          onRead: _saving ? null : () => _markRead(app),
                        );
                      },
                    ),
            ),
            if (_showFollowUps && count > 1) ...[
              const Divider(height: 1),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: ink),
                onPressed: _saving ? null : () => _markRead(),
                child: Text(AppStrings.markAllAsReadButton),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    super.key,
    required this.app,
    required this.log,
    required this.muted,
    required this.subtle,
    required this.onOpen,
    required this.onRead,
  });

  final JobApplication app;
  final ApplicationLog? log;
  final Color muted;
  final Color subtle;
  final VoidCallback? onOpen;
  final VoidCallback? onRead;

  Widget _calendar(BuildContext context, DateTime date) {
    final text = Theme.of(context).textTheme;
    final ink = Theme.of(context).colorScheme.onSurface;
    final month = switch (LanguageManager.current) {
      AppLanguage.id => const [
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
        ][date.month - 1],
      AppLanguage.en => DateFormat('MMM', 'en').format(date),
      AppLanguage.ja => '${date.month}月',
      AppLanguage.ko => '${date.month}월',
    };
    return Container(
      width: 36,
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration:
          BoxDecoration(color: subtle, borderRadius: BorderRadius.circular(13)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(month,
            style: text.bodySmall
                ?.copyWith(fontSize: 11, color: muted, height: 1.2)),
        Text('${date.day}',
            style: text.titleLarge
                ?.copyWith(fontSize: 18, color: ink, height: 1.2)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final ink = theme.colorScheme.onSurface;
    final date = log?.scheduledAt?.toLocal();
    final caption = text.bodySmall?.copyWith(color: muted, height: 1.35);
    final stage = log?.stageName.trim() ?? '';
    final meta = date == null
        ? AppStrings.appliedDaysAgo(
            DateTime.now().difference(app.appliedDate).inDays)
        : [
            if (DateUtils.isSameDay(date, DateTime.now()))
              AppStrings.sectionToday,
            DateFormat('HH:mm').format(date),
            if (stage.isNotEmpty) stage,
          ].join(' · ');

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      InkWell(
        onTap: onOpen,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, date == null ? 0 : 10),
          child: Row(children: [
            if (date == null)
              CompanyAvatar(app, size: 36)
            else
              _calendar(context, date),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(app.companyName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: ink,
                          height: 1.3)),
                  const SizedBox(height: 2),
                  Text(app.positionTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium
                          ?.copyWith(color: muted, height: 1.35)),
                  const SizedBox(height: 3),
                  Text(meta,
                      style: date == null
                          ? caption
                          : caption?.copyWith(
                              color: ink, fontWeight: FontWeight.w600)),
                ])),
            if (onOpen != null) ...[
              const SizedBox(width: 10),
              Icon(CupertinoIcons.chevron_right, size: 14, color: muted),
            ],
          ]),
        ),
      ),
      if (date == null)
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 62, end: 16),
          child: Row(
            children: [
              Expanded(
                child: _action(context, AppStrings.emailHrButton, () {
                  HrTemplatesSheet.show(
                    context,
                    defaultCompanyName: app.companyName,
                    defaultPosition: app.positionTitle,
                  );
                }),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _action(context, AppStrings.markAsReadButton, onRead),
              ),
            ],
          ),
        ),
    ]);
  }

  Widget _action(BuildContext context, String label, VoidCallback? callback) {
    return TextButton(
      onPressed: callback,
      style: TextButton.styleFrom(
        alignment: AlignmentDirectional.centerStart,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(vertical: 4),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
      ),
      child: Text(label),
    );
  }
}
