import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/utils/job_description_parser.dart';
import '../../../data/models/job_application.dart';
import '../../../data/models/user_resume.dart';
import '../../../data/repositories/job_repository.dart';
import '../../../services/company_logo_service.dart';
import '../../../services/google_drive_service.dart';
import '../../../services/local_cache_service.dart';
import '../../../utils/language_manager.dart';
import '../../../utils/theme_manager.dart';
import '../../../utils/ui_helper.dart';
import '../../widgets/company_editor.dart';
import '../../widgets/notched_pill_card.dart';
import '../../widgets/job_description_parser_sheet.dart';
import 'cv_attachment.dart';

class ApplicationFormScreen extends StatefulWidget {
  final JobRepository repository;
  final JobApplication? applicationToEdit;
  final String? prefilledCompany;

  const ApplicationFormScreen({
    super.key,
    required this.repository,
    this.applicationToEdit,
    this.prefilledCompany,
  });

  @override
  State<ApplicationFormScreen> createState() => _ApplicationFormScreenState();
}

class _ApplicationFormScreenState extends State<ApplicationFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _companyController;
  final _companyAboutController = TextEditingController();
  String? _autofilledAbout;
  String? _autofilledAboutCompany;
  late TextEditingController _positionController;
  late TextEditingController _locationController;
  late TextEditingController _portalCustomController;
  late TextEditingController _urlController;
  late TextEditingController _salaryExpectationController;
  late TextEditingController _salaryOfferedController;
  late TextEditingController _notesController;

  final FocusNode _companyFocusNode = FocusNode();
  final FocusNode _positionFocusNode = FocusNode();
  final FocusNode _locationFocusNode = FocusNode();

  late EmploymentType _employmentType;
  late WorkSystem _workSystem;
  late JobPortal _jobPortal;
  late ApplicationStatus _status;
  late DateTime _appliedDate;
  String? _cvFileName;
  String? _cvFileUrl;
  String? _pendingDriveDelete;
  bool _isUploadingDrive = false;
  bool _isLoading = false;
  bool _showAllPortals = false;
  bool _isSaved = false;
  bool _hasDraft = false;

  Uint8List? _companyLogo;
  final _previousCompanies = <String, JobApplication>{};
  final _rolesByCompany = <String, Set<String>>{};

  Set<String> _userCompanies = {};
  Set<String> _userPositions = {};
  Set<String> _userLocations = {};

  static const List<String> _defaultCompanies = [
    // Top Indonesian Startups & Tech
    'GoTo', 'Tokopedia', 'Gojek', 'Shopee Indonesia', 'Traveloka',
    'Grab Indonesia',
    'Blibli', 'Bukalapak', 'TikTok Indonesia', 'ByteDance', 'Lazada Indonesia',
    'DANA Indonesia', 'OVO', 'Xendit', 'Midtrans', 'Tiket.com', 'Kredivo',
    'Ajaib', 'Bibit', 'Stockbit', 'Ruangguru', 'Halodoc', 'Alodokter',
    'Sirclo', 'Mekari', 'Pinhome', 'Sayurbox', 'eFishery', 'Kopi Kenangan',
    // Banking & Finance
    'Bank Central Asia (BCA)', 'Bank Mandiri', 'Bank Rakyat Indonesia (BRI)',
    'Bank Negara Indonesia (BNI)', 'Bank Syariah Indonesia (BSI)',
    'Bank Danamon',
    'Bank CIMB Niaga', 'Bank Jago', 'Jenius (BTPN)', 'SeaBank',
    'Blu by BCA Digital',
    // BUMN, Telco & Energy
    'Telkom Indonesia', 'Telkomsel', 'Pertamina', 'PLN', 'Pegadaian',
    'Kereta Api Indonesia (KAI)', 'Garuda Indonesia', 'Pelindo', 'Adaro Energy',
    'Freeport Indonesia', 'Vale Indonesia', 'Aneka Tambang (Antam)',
    // FMCG, Healthcare & Conglomerates
    'Astra International', 'Unilever Indonesia', 'Indofood', 'Mayora Indah',
    'Kalbe Farma', 'Djarum', 'Wings Group', 'Paragon Technology and Innovation',
    'Nutrifood', 'HM Sampoerna',
    // Consulting & Professional Services
    'McKinsey & Company', 'Boston Consulting Group (BCG)', 'Bain & Company',
    'PwC Indonesia', 'EY (Ernst & Young)', 'Deloitte Indonesia',
    'KPMG Indonesia', 'Accenture',
    // Big Tech & Global
    'Google', 'Microsoft', 'Amazon (AWS)', 'Meta', 'Apple', 'Canva', 'Spotify',
  ];

  static const List<String> _defaultPositions = [
    'Software Engineer',
    'Frontend Developer',
    'Backend Developer',
    'Full Stack Developer',
    'Mobile Developer (Flutter)',
    'Mobile Developer (React Native)',
    'Android Developer',
    'iOS Developer',
    'UI/UX Designer',
    'Product Designer',
    'Product Manager',
    'Project Manager',
    'Scrum Master',
    'Data Analyst',
    'Data Scientist',
    'Data Engineer',
    'AI / ML Engineer',
    'DevOps Engineer',
    'Cloud Engineer',
    'QA / Quality Assurance Engineer',
    'Cyber Security Specialist',
    'Digital Marketing Specialist',
    'Content Creator / Specialist',
    'Social Media Specialist',
    'SEO Specialist',
    'Human Resources (HR / HRGA)',
    'Talent Acquisition / Recruiter',
    'Finance & Accounting Specialist',
    'Business Development / Sales',
    'Account Executive',
    'Customer Success / Support',
    'Operations Specialist',
    'Graphic Designer',
    'Copywriter',
  ];

  static const List<String> _defaultLocations = [
    'Jakarta Selatan',
    'Jakarta Pusat',
    'Jakarta Barat',
    'Jakarta Timur',
    'Jakarta Utara',
    'DKI Jakarta',
    'Tangerang',
    'Tangerang Selatan (BSD / Bintaro)',
    'Bekasi',
    'Depok',
    'Bogor',
    'Bandung',
    'Cimahi',
    'Karawang',
    'Cirebon',
    'Semarang',
    'Solo / Surakarta',
    'Yogyakarta (DIY)',
    'Sleman',
    'Surabaya',
    'Sidoarjo',
    'Malang',
    'Denpasar, Bali',
    'Medan',
    'Palembang',
    'Batam',
    'Pekanbaru',
    'Bandar Lampung',
    'Balikpapan',
    'Samarinda',
    'Banjarmasin',
    'Pontianak',
    'Makassar',
    'Manado',
    'Remote (Indonesia)',
    'Remote (Worldwide / Global)',
    'Hybrid (Jakarta)',
    'Hybrid (Bandung)',
    'Hybrid (Surabaya)',
    'Singapura',
    'Kuala Lumpur, Malaysia',
  ];

  List<String> get _combinedLocationSuggestions {
    final seen = <String>{};
    final list = <String>[];
    for (final l in _userLocations) {
      if (seen.add(l.toLowerCase())) list.add(l);
    }
    for (final l in _defaultLocations) {
      if (seen.add(l.toLowerCase())) list.add(l);
    }
    return list;
  }

  late final Future<String?> _draftOwner;

  @override
  void initState() {
    super.initState();
    final app = widget.applicationToEdit;
    final idFormat = NumberFormat.decimalPattern('id');
    _companyController = TextEditingController(
        text: app?.companyName ?? widget.prefilledCompany ?? '');
    _companyController.addListener(_clearMismatchedCompanyAbout);
    _positionController = TextEditingController(text: app?.positionTitle ?? '');
    _locationController = TextEditingController(text: app?.location ?? '');
    _portalCustomController =
        TextEditingController(text: app?.jobPortalCustom ?? '');
    _urlController = TextEditingController(text: app?.jobUrl ?? '');
    _salaryExpectationController = TextEditingController(
      text: app?.salaryExpectation != null
          ? idFormat.format(app!.salaryExpectation!.round())
          : '',
    );
    _salaryOfferedController = TextEditingController(
      text: app?.salaryOffered != null
          ? idFormat.format(app!.salaryOffered!.round())
          : '',
    );
    _notesController = TextEditingController(text: app?.notes ?? '');

    _employmentType = app?.employmentType ?? EmploymentType.fullTime;
    _workSystem = app?.workSystem ?? WorkSystem.onSite;
    _jobPortal = app?.jobPortal ?? JobPortal.linkedIn;
    _status = app?.status ?? ApplicationStatus.applied;
    _appliedDate = app?.appliedDate ?? DateTime.now();
    _cvFileName = app?.cvFileName;
    _cvFileUrl = app?.cvFileUrl;

    const topPortals = [
      JobPortal.linkedIn,
      JobPortal.jobStreet,
      JobPortal.glints,
      JobPortal.kalibrr,
      JobPortal.dealls,
      JobPortal.referral,
    ];
    if (!topPortals.contains(_jobPortal)) {
      _showAllPortals = true;
    }

    _loadHistoricalSuggestions();
    if (widget.applicationToEdit == null) {
      _draftOwner = widget.repository.getCurrentUserProfile().then(
        (profile) => profile?.id,
        onError: (Object _) => null,
      );
      _checkAndRestoreDraft();
    }
  }

  Future<void> _checkAndRestoreDraft() async {
    final owner = await _draftOwner;
    if (owner == null || !mounted) return;
    final draft = await LocalCacheService.getFormDraft(userId: owner);
    if (draft == null || !mounted) return;
    final profile = await widget.repository.getCurrentUserProfile();
    if (!mounted || profile?.id != owner) return;

    final company = draft['company'] as String? ?? '';
    final position = draft['position'] as String? ?? '';

    final companyAbout = draft['companyAbout'] as String? ?? '';
    if (company.isNotEmpty || position.isNotEmpty || companyAbout.isNotEmpty) {
      setState(() {
        _hasDraft = true;
        if (_companyController.text.isEmpty) {
          _companyController.text = company;
        }
        if (_companyAboutController.text.isEmpty &&
            companyKey(_companyController.text) == companyKey(company)) {
          _companyAboutController.text = companyAbout;
        }
        if (_positionController.text.isEmpty) {
          _positionController.text = position;
        }
        if (_locationController.text.isEmpty) {
          _locationController.text = draft['location'] as String? ?? '';
        }
        if (_urlController.text.isEmpty) {
          _urlController.text = draft['url'] as String? ?? '';
        }
        if (_portalCustomController.text.isEmpty) {
          _portalCustomController.text = draft['portalCustom'] as String? ?? '';
        }
        if (_salaryExpectationController.text.isEmpty) {
          _salaryExpectationController.text =
              draft['salaryExpectation'] as String? ?? '';
        }
        if (_salaryOfferedController.text.isEmpty) {
          _salaryOfferedController.text =
              draft['salaryOffered'] as String? ?? '';
        }
        if (_notesController.text.isEmpty) {
          _notesController.text = draft['notes'] as String? ?? '';
        }
        _cvFileName ??= draft['cvFileName'] as String?;
        _cvFileUrl ??= draft['cvFileUrl'] as String?;

        final portalIdx = draft['portal'] as int?;
        if (portalIdx != null &&
            portalIdx >= 0 &&
            portalIdx < JobPortal.values.length) {
          _jobPortal = JobPortal.values[portalIdx];
        }
        final statusIdx = draft['status'] as int?;
        if (statusIdx != null &&
            statusIdx >= 0 &&
            statusIdx < ApplicationStatus.values.length) {
          _status = ApplicationStatus.values[statusIdx];
        }
      });

      if (mounted) {
        UIHelper.showInfoSnackBar(
          context,
          LanguageManager.isEnglish
              ? 'Unsaved draft restored.'
              : 'Draft formulir sebelumnya berhasil dipulihkan.',
        );
      }
    }
  }

  Future<void> _confirmClearDraft() async {
    HapticFeedback.mediumImpact();
    final isEn = LanguageManager.isEnglish;
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(isEn ? 'Discard Draft?' : 'Hapus Draft Formulir?'),
        content: Text(isEn
            ? 'Are you sure you want to clear all entered draft fields? This action cannot be undone.'
            : 'Apakah Anda yakin ingin mengosongkan semua isian formulir ini? Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppStrings.cancel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isEn ? 'Discard' : 'Hapus'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _clearDraft();
      if (!mounted) return;
      setState(() {
        _companyController.clear();
        _companyAboutController.clear();
        _positionController.clear();
        _locationController.clear();
        _urlController.clear();
        _portalCustomController.clear();
        _salaryExpectationController.clear();
        _salaryOfferedController.clear();
        _notesController.clear();
        _cvFileName = null;
        _cvFileUrl = null;
        _hasDraft = false;
      });
      if (mounted) {
        UIHelper.showInfoSnackBar(
          context,
          isEn
              ? 'Draft discarded successfully.'
              : 'Draft formulir berhasil dibersihkan.',
        );
      }
    }
  }

  Future<void> _loadHistoricalSuggestions() async {
    try {
      final apps = await widget.repository.getApplications(forceRefresh: false);
      if (!mounted) return;
      setState(() {
        for (final app in apps) {
          final key = companyKey(app.companyName);
          if (key.isEmpty) continue;
          _previousCompanies.putIfAbsent(key, () => app);
          final role = app.positionTitle.trim();
          if (role.isNotEmpty) {
            _rolesByCompany.putIfAbsent(key, () => <String>{}).add(role);
          }
        }
        _userCompanies = apps
            .map((a) => a.companyName.trim())
            .where((name) => name.isNotEmpty)
            .toSet();
        _userPositions = apps
            .map((a) => a.positionTitle.trim())
            .where((p) => p.isNotEmpty)
            .toSet();
        _userLocations = apps
            .map((a) => a.location?.trim() ?? '')
            .where((loc) => loc.isNotEmpty)
            .toSet();
      });
    } catch (_) {}
  }

  Future<void> _clearDraft() async {
    final owner = await _draftOwner;
    if (owner != null) await LocalCacheService.clearFormDraft(userId: owner);
  }

  Future<void> _saveDraft() async {
    final repository = widget.repository;
    final data = <String, dynamic>{
      'company': _companyController.text,
      'companyAbout': _companyAboutController.text,
      'position': _positionController.text,
      'location': _locationController.text,
      'portal': _jobPortal.index,
      'portalCustom': _portalCustomController.text,
      'url': _urlController.text,
      'status': _status.index,
      'salaryExpectation': _salaryExpectationController.text,
      'salaryOffered': _salaryOfferedController.text,
      'notes': _notesController.text,
      'cvFileName': _cvFileName,
      'cvFileUrl': _cvFileUrl,
    };
    final owner = await _draftOwner;
    if (owner == null) return;
    try {
      final profile = await repository.getCurrentUserProfile();
      if (profile?.id == owner) {
        await LocalCacheService.saveFormDraft(data, userId: owner);
      }
    } catch (_) {
      // This form no longer has a verified owner.
    }
  }

  @override
  void dispose() {
    if (!_isSaved &&
        widget.applicationToEdit == null &&
        (_companyController.text.trim().isNotEmpty ||
            _positionController.text.trim().isNotEmpty ||
            _companyAboutController.text.trim().isNotEmpty)) {
      _saveDraft();
    }
    _companyController.dispose();
    _companyAboutController.dispose();
    _positionController.dispose();
    _locationController.dispose();
    _portalCustomController.dispose();
    _urlController.dispose();
    _salaryExpectationController.dispose();
    _salaryOfferedController.dispose();
    _notesController.dispose();
    _companyFocusNode.dispose();
    _positionFocusNode.dispose();
    _locationFocusNode.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    HapticFeedback.selectionClick();
    final firstDate = DateTime(1990);
    final lastDate = DateTime(2100);
    final initialDate = _appliedDate.isBefore(firstDate)
        ? firstDate
        : (_appliedDate.isAfter(lastDate) ? lastDate : _appliedDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      setState(() => _appliedDate = picked);
    }
  }

  void _clearMismatchedCompanyAbout() {
    final sourceCompany = _autofilledAboutCompany;
    if (sourceCompany == null || sourceCompany == companyKey(_companyController.text)) {
      return;
    }
    if (_companyAboutController.text == _autofilledAbout) {
      _companyAboutController.clear();
    }
    _autofilledAbout = null;
    _autofilledAboutCompany = null;
  }

  Future<void> _openSmartParser() async {
    HapticFeedback.lightImpact();
    final parsed = await JobDescriptionParserSheet.show(
      context,
      userCompanies: _userCompanies,
      userPositions: _userPositions,
      userLocations: _userLocations,
    );

    if (parsed == null || !mounted) return;

    setState(() {
      final parsedCompany = parsed.companyName;
      final about = _companyAboutController.text;
      final hasManualAbout = about.trim().isNotEmpty && about != _autofilledAbout;
      if (parsedCompany != null && parsedCompany.isNotEmpty &&
          (!hasManualAbout || _companyController.text.trim().isEmpty)) {
        _companyController.text = parsedCompany;
      }
      final parsedAbout = parsed.companyAbout;
      if (widget.applicationToEdit == null &&
          parsedAbout != null &&
          _companyAboutController.text.trim().isEmpty) {
        _companyAboutController.text = parsedAbout;
        _autofilledAbout = parsedAbout;
        final key = companyKey(_companyController.text);
        _autofilledAboutCompany = key.isEmpty ? null : key;
      }
      if (parsed.positionTitle != null && parsed.positionTitle!.isNotEmpty) {
        _positionController.text = parsed.positionTitle!;
      }
      if (parsed.location != null && parsed.location!.isNotEmpty) {
        _locationController.text = parsed.location!;
      }
      if (parsed.workSystem != null) {
        _workSystem = parsed.workSystem!;
      }
      if (parsed.employmentType != null) {
        _employmentType = parsed.employmentType!;
      }
      if (parsed.jobPortal != null) {
        _jobPortal = parsed.jobPortal!;
      }
      if (parsed.jobUrl != null && parsed.jobUrl!.isNotEmpty) {
        _urlController.text = parsed.jobUrl!;
      }
      if (parsed.salaryExpectation != null && parsed.salaryExpectation! > 0) {
        final formatted =
            NumberFormat('#,###', 'id_ID').format(parsed.salaryExpectation);
        _salaryExpectationController.text = 'Rp $formatted';
      }
      if (parsed.notes != null && parsed.notes!.isNotEmpty) {
        if (_notesController.text.trim().isEmpty) {
          _notesController.text = parsed.notes!;
        } else {
          _notesController.text =
              '${_notesController.text.trim()}\n\n${parsed.notes!}';
        }
      }
    });

    if (mounted) {
      UIHelper.showSuccessSnackBar(context, AppStrings.smartParserSuccess);
    }
  }

  Future<String> _driveAccountEmail() async {
    final user = await widget.repository.getCurrentUserProfile();
    final applicationOwner = widget.applicationToEdit?.userId;
    if (user == null || user.email.trim().isEmpty ||
        (applicationOwner != null && user.id != applicationOwner)) {
      throw StateError('The current AppliQ account could not be verified.');
    }
    return user.email;
  }

  Future<void> _handleDriveUpload() async {
    final isEn = LanguageManager.isEnglish;
    final company = _companyController.text.trim();
    final position = _positionController.text.trim();

    if (company.isEmpty || position.isEmpty) {
      UIHelper.showGlobalErrorToast(AppStrings.fillRequiredFields);
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _isUploadingDrive = true);

    try {
      final email = await _driveAccountEmail();
      if (!mounted) return;
      final uploadResult = await GoogleDriveService.pickAndUploadDocument(
        expectedEmail: email,
        companyName: company,
        positionTitle: position,
      );

      if (!mounted) return;
      if (uploadResult != null) {
        setState(() {
          _cvFileName = uploadResult['fileName'];
          _cvFileUrl = uploadResult['fileUrl'];
          _isUploadingDrive = false;
        });
        if (mounted) {
          UIHelper.showSuccessSnackBar(
            context,
            isEn
                ? 'File uploaded to Google Drive folder: ${uploadResult['folderPath']}'
                : 'Berkas berhasil diupload ke Google Drive folder: ${uploadResult['folderPath']}',
          );
        }
      } else {
        setState(() => _isUploadingDrive = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingDrive = false);
        UIHelper.handleError(context, e);
      }
    }
  }

  Future<void> _handleDeleteCvAttachment() async {
    final isEn = LanguageManager.isEnglish;
    HapticFeedback.lightImpact();

    final action = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(AppStrings.manageAttachment),
        message: Text(_cvFileName ??
            (isEn ? 'Google Drive Document' : 'Berkas Google Drive')),
        actions: [
          if (_cvFileUrl != null && _cvFileUrl!.isNotEmpty)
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

    if (action == 'delete_drive' && _cvFileUrl != null) {
      if (_cvFileUrl == widget.applicationToEdit?.cvFileUrl) {
        setState(() {
          _pendingDriveDelete = _cvFileUrl;
          _cvFileName = null;
          _cvFileUrl = null;
        });
        UIHelper.showInfoSnackBar(context, isEn
            ? 'The CV will be deleted from Drive when you save.'
            : 'CV akan dihapus dari Drive saat kamu menyimpan perubahan.');
        return;
      }
      setState(() => _isUploadingDrive = true);
      try {
        final email = await _driveAccountEmail();
        if (!mounted) return;
        final deleted = await GoogleDriveService.deleteDocument(
          _cvFileUrl!,
          expectedEmail: email,
        );
        if (!deleted) throw Exception(isEn ? 'Invalid Drive link.' : 'Tautan Drive tidak valid.');
        if (mounted) {
          setState(() {
            _cvFileName = null;
            _cvFileUrl = null;
            _isUploadingDrive = false;
          });
          UIHelper.showSuccessSnackBar(context, AppStrings.fileDeletedDrive);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isUploadingDrive = false);
          UIHelper.handleError(context, e);
        }
      }
    } else if (action == 'detach_only') {
      setState(() {
        _cvFileName = null;
        _cvFileUrl = null;
      });
      if (mounted) {
        UIHelper.showSuccessSnackBar(context, AppStrings.attachmentDetached);
      }
    }
  }

  Future<void> _saveApplication() async {
    if (_isLoading || _isUploadingDrive) return;
    if (!_formKey.currentState!.validate()) return;

    HapticFeedback.mediumImpact();
    setState(() => _isLoading = true);

    try {
      final original = widget.applicationToEdit;
      double? salary(String text, double? previous) {
        final amount = double.tryParse(text.replaceAll(RegExp(r'[^\d]'), ''));
        // The form displays whole rupiah. Preserve untouched fractional values.
        return previous != null && amount == previous.round() ? previous : amount;
      }

      final hasCustomPortal = _jobPortal == JobPortal.lainnya ||
          _jobPortal == JobPortal.referral ||
          _jobPortal == JobPortal.directEmail;
      final customPortal = _portalCustomController.text.trim();
      var application = JobApplication(
        id: original?.id ?? '',
        userId: original?.userId ?? '',
        companyName: _companyController.text.trim(),
        positionTitle: _positionController.text.trim(),
        location: _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
        employmentType: _employmentType,
        workSystem: _workSystem,
        jobPortal: _jobPortal,
        jobPortalCustom: hasCustomPortal
            ? (customPortal.isEmpty ? null : customPortal)
            : (original?.jobPortal == _jobPortal ? original?.jobPortalCustom : null),
        jobUrl: _urlController.text.trim().isEmpty
            ? null
            : _urlController.text.trim(),
        status: _status,
        appliedDate: _appliedDate,
        salaryExpectation: salary(
            _salaryExpectationController.text, original?.salaryExpectation),
        salaryOffered: salary(_salaryOfferedController.text, original?.salaryOffered),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        cvFileName: _cvFileName,
        cvFileUrl: _cvFileUrl,
        isFavorite: original?.isFavorite ?? false,
        reachedStages: original?.reachedStages ?? const ['applied'],
      );

      if (original != null) {
        application = await widget.repository.updateApplication(
          application,
          original: original,
        );
        _isSaved = true;
        final oldCv = _pendingDriveDelete;
        if (oldCv != null && application.cvFileUrl != oldCv &&
            (application.cvFileUrl == null ||
                GoogleDriveService.extractFileId(application.cvFileUrl!) !=
                    GoogleDriveService.extractFileId(oldCv))) {
          final profile = await widget.repository.getCurrentUserProfile();
          await deleteDetachedCv(
            oldCv,
            expectedEmail: profile?.id == original.userId ? profile!.email : '',
          );
        } else if (mounted) {
          UIHelper.showSuccessSnackBar(context, AppStrings.successUpdated);
        }
      } else {
        final companyAbout = _companyAboutController.text.trim();
        final created = await widget.repository.createApplication(application);
        _isSaved = true;
        await _clearDraft();
        final logo = _companyLogo;
        String? aboutNotice;
        if (companyAbout.isNotEmpty) {
          try {
            final saved = await widget.repository.setCompanyAboutIfEmpty(
              created,
              companyAbout,
            );
            if (!saved) aboutNotice = AppStrings.companyAboutAlreadyExists;
          } catch (_) {
            aboutNotice = AppStrings.companyAboutSaveError;
          }
        }
        var logoFailed = false;
        if (logo != null) {
          try {
            final user = await widget.repository.getCurrentUserProfile();
            if (user == null || user.id != created.userId) {
              throw StateError('Account changed');
            }
            await CompanyLogoService.save(
              user, created.companyName, created.companyName, logo,
            );
          } catch (_) {
            logoFailed = true;
          }
        }
        if (mounted) {
          if (logoFailed || aboutNotice != null) {
            UIHelper.showInfoSnackBar(context, [
              if (aboutNotice != null) aboutNotice,
              if (logoFailed)
                LanguageManager.isIndonesian
                    ? 'Lamaran tersimpan. Logo gagal diunggah. Kamu bisa menambahkannya lewat Edit perusahaan.'
                    : 'Application saved. The logo upload failed. You can add it from Edit company.',
            ].join('\n'));
          } else {
            UIHelper.showSuccessSnackBar(context, AppStrings.successSaved);
          }
        }
      }

      if (application.status == ApplicationStatus.accepted &&
          original?.status != ApplicationStatus.accepted &&
          _status == ApplicationStatus.accepted) {
        try {
          final resume = await widget.repository.getUserResume();
          final formattedP =
              '${DateFormat('MMM yyyy').format(DateTime.now())} - ${AppStrings.presentLabel}';
          final newExp = ExperienceItem(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            companyOrProject: application.companyName,
            position: application.positionTitle,
            cityCountry: application.location ?? '',
            period: formattedP,
            startDate: DateTime.now(),
            isCurrentlyWorking: true,
            employmentType: application.employmentType.label,
            monthlySalary:
                application.salaryOffered ?? application.salaryExpectation,
            notes: application.notes,
          );

          var exps = List<ExperienceItem>.from(resume?.experiences ?? []);
          final existingIdx = exps.indexWhere((e) =>
              e.companyOrProject.toLowerCase() ==
                  application.companyName.toLowerCase() &&
              e.position.toLowerCase() ==
                  application.positionTitle.toLowerCase());

          if (existingIdx != -1) {
            exps[existingIdx] =
                exps[existingIdx].copyWith(isCurrentlyWorking: true);
          } else {
            exps =
                exps.map((e) => e.copyWith(isCurrentlyWorking: false)).toList();
            exps.insert(0, newExp);
          }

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
        } catch (_) {}
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      _isSaved = false;
      if (mounted) {
        if (widget.applicationToEdit == null) {
          await _saveDraft();
        }
        if (mounted) {
          UIHelper.handleError(context, e);
        }
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AccentThemeMode>(
      valueListenable: ThemeManager.accentNotifier,
      builder: (context, _, __) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final isMonochrome = ThemeManager.isMonochrome;
        final isEditing = widget.applicationToEdit != null;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
              isEditing
                  ? AppStrings.editApplicationTitle
                  : AppStrings.createApplicationTitle,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color:
                    isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            actions: [
              if (!isEditing &&
                  (_hasDraft ||
                      _companyController.text.isNotEmpty ||
                      _positionController.text.isNotEmpty))
                IconButton(
                  icon: const Icon(CupertinoIcons.trash, size: 20),
                  tooltip: LanguageManager.isEnglish
                      ? 'Discard draft'
                      : 'Hapus draft',
                  color: isDark ? AppColors.textHintDark : AppColors.textHint,
                  onPressed: _confirmClearDraft,
                ),
            ],
          ),
          bottomNavigationBar: Container(
            padding: EdgeInsets.fromLTRB(
                16, 12, 16, MediaQuery.of(context).padding.bottom + 14),
            decoration: BoxDecoration(
              color: AppColors.getBackground(
                  isDark: isDark, isMonochrome: isMonochrome),
              border: Border(
                top: BorderSide(
                  color: AppColors.getBorder(
                      isDark: isDark, isMonochrome: isMonochrome),
                  width: 0.8,
                ),
              ),
            ),
            child: ElevatedButton(
              onPressed: _isLoading || _isUploadingDrive ? null : _saveApplication,
              style: ElevatedButton.styleFrom(
                backgroundColor: isMonochrome
                    ? (isDark ? Colors.white : const Color(0xFF18181B))
                    : AppColors.pastelLime,
                foregroundColor: isMonochrome
                    ? (isDark ? const Color(0xFF18181B) : Colors.white)
                    : AppColors.textOnPastel,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: isMonochrome
                            ? (isDark ? const Color(0xFF18181B) : Colors.white)
                            : AppColors.textOnPastel,
                      ),
                    )
                  : Text(
                      isEditing
                          ? AppStrings.updateApplicationButton
                          : AppStrings.saveApplicationButton,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3),
                    ),
            ),
          ),
          body: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                // Smart Parser Auto-Fill Banner
                if (!isEditing)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _openSmartParser,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.getSurface(
                                isDark: isDark, isMonochrome: isMonochrome),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.getBorder(
                                  isDark: isDark, isMonochrome: isMonochrome),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? (isMonochrome
                                          ? const Color(0xFF27272A)
                                          : AppColors.darkSurfaceVariantPastel)
                                      : (isMonochrome
                                          ? const Color(0xFFF4F4F5)
                                          : AppColors
                                              .lightSurfaceVariantPastel),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.getBorder(
                                        isDark: isDark,
                                        isMonochrome: isMonochrome),
                                    width: 0.8,
                                  ),
                                ),
                                child: Icon(
                                  CupertinoIcons.doc_text_search,
                                  color: isMonochrome
                                      ? (isDark
                                          ? Colors.white
                                          : const Color(0xFF18181B))
                                      : (isDark
                                          ? AppColors.pastelLime
                                          : const Color(0xFF18181B)),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      AppStrings.smartParserAutoFillBanner,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? AppColors.textPrimaryDark
                                            : AppColors.textPrimary,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      AppStrings.smartParserSubtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: isDark
                                            ? AppColors.textSecondaryDark
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                CupertinoIcons.chevron_right,
                                size: 15,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // Section 1: Informasi Lowongan
                _buildSectionCard(
                  title: AppStrings.vacancyInfoSection,
                  icon: CupertinoIcons.building_2_fill,
                  isDark: isDark,
                  children: [
                    _buildHistoryField(
                      controller: _companyController,
                      focusNode: _companyFocusNode,
                      label: AppStrings.companyNameLabel,
                      hint: AppStrings.companyNameHint,
                      icon: CupertinoIcons.building_2_fill,
                      isDark: isDark,
                      allSuggestions: _defaultCompanies,
                      userHistory: _userCompanies,
                      onSelected: () => _positionFocusNode.requestFocus(),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? AppStrings.companyNameRequired
                          : null,
                    ),
                    if (!isEditing) ...[
                      const SizedBox(height: 8),
                      _buildCompanyLogo(),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _companyAboutController,
                        label: AppStrings.aboutCompany,
                        hint: AppStrings.companyAboutHint,
                        icon: CupertinoIcons.building_2_fill,
                        isDark: isDark,
                        maxLines: 3,
                        maxLength: JobDescriptionParser.maxCompanyAboutLength,
                        validator: (value) => (value?.trim().runes.length ?? 0) >
                                JobDescriptionParser.maxCompanyAboutLength
                            ? AppStrings.companyAboutTooLong
                            : null,
                      ),
                      const SizedBox(height: 6),
                      Text(AppStrings.companyAboutNewHelp,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                    const SizedBox(height: 14),
                    _buildHistoryField(
                      controller: _positionController,
                      focusNode: _positionFocusNode,
                      label: AppStrings.positionTitleLabel,
                      hint: AppStrings.positionTitleHint,
                      icon: CupertinoIcons.briefcase_fill,
                      isDark: isDark,
                      allSuggestions: _defaultPositions,
                      userHistory: _userPositions,
                      prioritizeCompanyRoles: true,
                      onSelected: () => _locationFocusNode.requestFocus(),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? AppStrings.positionTitleRequired
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _buildAutocompleteTextField(
                      controller: _locationController,
                      focusNode: _locationFocusNode,
                      label: AppStrings.locationLabel,
                      hint: AppStrings.locationHint,
                      icon: CupertinoIcons.location_solid,
                      isDark: isDark,
                      allSuggestions: _combinedLocationSuggestions,
                      userHistory: _userLocations,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Section 2: Tipe & Sistem Kerja
                _buildSectionCard(
                  title: AppStrings.workTypeAndSystemSection,
                  icon: CupertinoIcons.slider_horizontal_3,
                  isDark: isDark,
                  children: [
                    _buildLabel(AppStrings.employmentTypeLabel, isDark),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: EmploymentType.values.map((type) {
                        return _buildSelectableChip(
                          label: AppStrings.localizedEmploymentType(type),
                          isSelected: _employmentType == type,
                          isDark: isDark,
                          isMonochrome: isMonochrome,
                          onTap: () => setState(() => _employmentType = type),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    _buildLabel(AppStrings.workSystemLabel, isDark),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: WorkSystem.values.map((sys) {
                        return _buildSelectableChip(
                          label: AppStrings.localizedWorkSystem(sys),
                          icon: _getWorkSystemIcon(sys),
                          isSelected: _workSystem == sys,
                          isDark: isDark,
                          isMonochrome: isMonochrome,
                          onTap: () => setState(() => _workSystem = sys),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildDropdown<ApplicationStatus>(
                            label: AppStrings.currentStatusSection,
                            value: _status,
                            items: ApplicationStatus.values,
                            getLabel: (e) => AppStrings.localizedStatus(e),
                            onChanged: (val) => setState(() => _status = val!),
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: _pickDate,
                            borderRadius: BorderRadius.circular(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel(
                                    AppStrings.appliedDateLabel, isDark),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.surfaceDark
                                        : AppColors.surface,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isDark
                                          ? AppColors.borderDark
                                          : AppColors.borderLight,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        DateFormat('dd MMM yyyy')
                                            .format(_appliedDate),
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? AppColors.textPrimaryDark
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      Icon(
                                        CupertinoIcons.calendar,
                                        size: 16,
                                        color: isDark
                                            ? AppColors.textHintDark
                                            : AppColors.textHint,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Section 3: Sumber Portal Lowongan
                _buildSectionCard(
                  title: AppStrings.jobPortalSection,
                  icon: CupertinoIcons.globe,
                  isDark: isDark,
                  children: [
                    _buildLabel(
                        LanguageManager.isEnglish
                            ? 'Select Job Portal'
                            : 'Pilih Portal Loker',
                        isDark),
                    const SizedBox(height: 8),
                    Builder(
                      builder: (context) {
                        const topPortals = [
                          JobPortal.linkedIn,
                          JobPortal.jobStreet,
                          JobPortal.glints,
                          JobPortal.kalibrr,
                          JobPortal.dealls,
                          JobPortal.magangHub,
                          JobPortal.jobFair,
                          JobPortal.referral,
                        ];

                        final visiblePortals = _showAllPortals
                            ? JobPortal.values
                            : (topPortals.contains(_jobPortal)
                                ? topPortals
                                : [...topPortals, _jobPortal]);

                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ...visiblePortals.map((portal) {
                              return _buildSelectableChip(
                                label: AppStrings.localizedJobPortal(portal),
                                icon: _getJobPortalIcon(portal),
                                isSelected: _jobPortal == portal,
                                isDark: isDark,
                                isMonochrome: isMonochrome,
                                onTap: () =>
                                    setState(() => _jobPortal = portal),
                              );
                            }),
                            // Show More / Show Less Toggle Button
                            GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(
                                    () => _showAllPortals = !_showAllPortals);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? (isMonochrome
                                          ? const Color(0xFF3F3F46)
                                              .withValues(alpha: 0.35)
                                          : AppColors.darkSurfaceVariantPastel)
                                      : (isMonochrome
                                          ? const Color(0xFFE4E4E7)
                                              .withValues(alpha: 0.6)
                                          : AppColors
                                              .lightSurfaceVariantPastel),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.getBorder(
                                        isDark: isDark,
                                        isMonochrome: isMonochrome),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      _showAllPortals
                                          ? (LanguageManager.isEnglish
                                              ? 'Show Less'
                                              : 'Lebih Sedikit')
                                          : (LanguageManager.isEnglish
                                              ? '+${JobPortal.values.length - topPortals.length} More Options'
                                              : '+${JobPortal.values.length - topPortals.length} Opsi Lainnya'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? AppColors.textSecondaryDark
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      _showAllPortals
                                          ? CupertinoIcons.chevron_up
                                          : CupertinoIcons.chevron_down,
                                      size: 11,
                                      color: isDark
                                          ? AppColors.textSecondaryDark
                                          : AppColors.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    if (_jobPortal == JobPortal.referral) ...[
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _portalCustomController,
                        label: LanguageManager.isEnglish
                            ? 'Referral Name / Contact (Optional)'
                            : 'Nama Pemberi Referensi / Kontak (Opsional)',
                        hint: LanguageManager.isEnglish
                            ? 'e.g. Kevin (Engineering Lead)'
                            : 'Contoh: Kak Kevin (Tech Lead di Perusahaan ini)',
                        icon: CupertinoIcons.person_crop_circle_badge_checkmark,
                        isDark: isDark,
                      ),
                    ],
                    if (_jobPortal == JobPortal.directEmail) ...[
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _portalCustomController,
                        label: LanguageManager.isEnglish
                            ? 'Recruiter Name / Email (Optional)'
                            : 'Email / Nama Recruiter (Opsional)',
                        hint: LanguageManager.isEnglish
                            ? 'e.g. recruiter@company.com'
                            : 'Contoh: recruiter@company.com / HR Talenta',
                        icon: CupertinoIcons.mail,
                        isDark: isDark,
                      ),
                    ],
                    if (_jobPortal == JobPortal.lainnya) ...[
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _portalCustomController,
                        label: LanguageManager.isEnglish
                            ? 'Specify Portal Name *'
                            : 'Sebutkan Nama Portal *',
                        hint: LanguageManager.isEnglish
                            ? 'e.g. Indeed, Glassdoor, Dribbble'
                            : 'e.g. Indeed, Glassdoor, Dribbble',
                        icon: CupertinoIcons.link,
                        isDark: isDark,
                        validator: (v) => _jobPortal == JobPortal.lainnya &&
                                (v == null || v.trim().isEmpty)
                            ? (LanguageManager.isEnglish
                                ? 'Please specify portal name'
                                : 'Sebutkan nama portal')
                            : null,
                      ),
                    ],
                    const SizedBox(height: 14),
                    _buildTextField(
                      controller: _urlController,
                      label: AppStrings.jobUrlLabel,
                      hint: 'https://...',
                      icon: CupertinoIcons.link,
                      isDark: isDark,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Section 4: Kompensasi & Catatan
                _buildSectionCard(
                  title: AppStrings.salarySection,
                  icon: Icons.account_balance_wallet_rounded,
                  isDark: isDark,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildCurrencyField(
                            controller: _salaryExpectationController,
                            label: AppStrings.salaryExpectation,
                            hint: '8.000.000',
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildCurrencyField(
                            controller: _salaryOfferedController,
                            label: AppStrings.salaryOffered,
                            hint: '8.500.000',
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildTextField(
                      controller: _notesController,
                      label: AppStrings.notesSection,
                      hint: AppStrings.notesHint,
                      icon: CupertinoIcons.doc_text,
                      maxLines: 3,
                      isDark: isDark,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Section 5: Lampiran Berkas & CV (Google Drive)
                _buildSectionCard(
                  title: AppStrings.cvAttachmentTitle,
                  icon: CupertinoIcons.cloud_upload_fill,
                  isDark: isDark,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (isDark
                            ? const Color(0xFF27272A)
                            : const Color(0xFFF4F4F5)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                          width: 0.8,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                CupertinoIcons.folder_badge_plus,
                                size: 16,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF52525B),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  LanguageManager.isEnglish
                                      ? 'Automated Google Drive Storage'
                                      : 'Penyimpanan Google Drive Otomatis',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? AppColors.textPrimaryDark
                                        : AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            LanguageManager.isEnglish
                                ? 'Document files will be neatly organized in folder:\nAppliQ / ${_companyController.text.trim().isNotEmpty ? _companyController.text.trim() : "Company"}_${_positionController.text.trim().isNotEmpty ? _positionController.text.trim() : "Position"}'
                                : 'File dokumen akan otomatis disimpan rapi di folder:\nAppliQ / ${_companyController.text.trim().isNotEmpty ? _companyController.text.trim() : "Perusahaan"}_${_positionController.text.trim().isNotEmpty ? _positionController.text.trim() : "Posisi"}',
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.4,
                              color: isDark
                                  ? AppColors.textHintDark
                                  : AppColors.textHint,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if ((_cvFileName?.isNotEmpty ?? false) ||
                        (_cvFileUrl?.isNotEmpty ?? false)) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                const Color(0xFF10B981).withValues(alpha: 0.3),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981)
                                    .withValues(alpha: isDark ? 0.2 : 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(CupertinoIcons.doc_fill,
                                  size: 18, color: Color(0xFF10B981)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (_cvFileName?.isNotEmpty ?? false) ? _cvFileName! : 'CV',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.2,
                                      color: isDark
                                          ? AppColors.textPrimaryDark
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    AppStrings.savedInDrive,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? AppColors.textHintDark
                                          : AppColors.textHint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444)
                                    .withValues(alpha: isDark ? 0.2 : 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: IconButton(
                                icon: const Icon(CupertinoIcons.trash,
                                    size: 15, color: Color(0xFFEF4444)),
                                tooltip: AppStrings.delete,
                                padding: EdgeInsets.zero,
                                onPressed: _isUploadingDrive || _isLoading
                                    ? null
                                    : _handleDeleteCvAttachment,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton(
                          onPressed:
                              _isUploadingDrive || _isLoading ? null : _handleDriveUpload,
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: isDark
                                  ? const Color(0xFF3F3F46)
                                  : const Color(0xFFE4E4E7),
                              width: 1.0,
                            ),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isUploadingDrive)
                                Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: isDark
                                          ? Colors.white
                                          : const Color(0xFF18181B),
                                    ),
                                  ),
                                ),
                              Text(
                                _isUploadingDrive
                                    ? (LanguageManager.isEnglish
                                        ? 'Uploading to Google Drive...'
                                        : 'Mengupload ke Google Drive...')
                                    : AppStrings.uploadCvToDrive,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF18181B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
    required bool isDark,
  }) {
    return NotchedCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: isDark ? Colors.white70 : const Color(0xFF52525B),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _buildLabel(String text, bool isDark) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
      ),
    );
  }

  Widget _buildCurrencyField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, isDark),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            ThousandsSeparatorInputFormatter(),
          ],
          style: TextStyle(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: isDark ? AppColors.textHintDark : AppColors.textHint,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
            prefixIcon: Container(
              width: 38,
              alignment: Alignment.center,
              child: Text(
                'Rp',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondary,
                ),
              ),
            ),
            filled: true,
            fillColor: AppColors.getSurfaceVariant(
                isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: AppColors.getBorder(
                    isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
                width: 0.8,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: AppColors.getBorder(
                    isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
                width: 0.8,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompanyLogo() {
    final id = LanguageManager.isIndonesian;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _companyController,
      builder: (context, value, _) {
        final existing = _previousCompanies[companyKey(value.text)];
        final logo = _companyLogo;
        return Row(
          children: [
            if (logo != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(logo, width: 36, height: 36, fit: BoxFit.contain),
              )
            else if (existing != null)
              CompanyAvatar(existing, size: 36)
            else
              const SizedBox(
                width: 36, height: 36,
                child: Icon(CupertinoIcons.photo, size: 18),
              ),
            const SizedBox(width: 8),
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(alignment: AlignmentDirectional.centerStart),
                onPressed: _isLoading ? null : () async {
                  FocusScope.of(context).unfocus();
                  final picked = await CompanyLogoPicker.show(context);
                  if (mounted && picked != null) setState(() => _companyLogo = picked);
                },
                child: Text(logo != null || existing != null
                    ? (id ? 'Pilih logo perusahaan' : 'Choose company logo')
                    : (id ? 'Tambah logo perusahaan' : 'Add company logo')),
              ),
            ),
            if (logo != null)
              IconButton(
                tooltip: id ? 'Batalkan perubahan logo' : 'Undo logo change',
                onPressed: _isLoading ? null : () => setState(() => _companyLogo = null),
                icon: const Icon(CupertinoIcons.xmark_circle, size: 19),
              ),
          ],
        );
      },
    );
  }

  Widget _buildHistoryField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required String hint,
    required IconData icon,
    required bool isDark,
    required List<String> allSuggestions,
    required Set<String> userHistory,
    required String? Function(String?) validator,
    required VoidCallback onSelected,
    bool prioritizeCompanyRoles = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTextField(
          controller: controller,
          focusNode: focusNode,
          label: label,
          hint: hint,
          icon: icon,
          isDark: isDark,
          validator: validator,
        ),
        AnimatedBuilder(
          animation: Listenable.merge([
            controller,
            focusNode,
            if (prioritizeCompanyRoles) _companyController,
          ]),
          builder: (context, _) {
            if (!focusNode.hasFocus) return const SizedBox.shrink();
            final query = controller.text.trim().toLowerCase();
            final companyRoles = prioritizeCompanyRoles
                ? _rolesByCompany[companyKey(_companyController.text)] ?? const <String>{}
                : const <String>{};
            final seen = <String>{};
            final options = <String>[
              ...companyRoles,
              ...userHistory,
              if (query.isNotEmpty) ...allSuggestions,
            ].where((option) {
              final normalized = option.trim().toLowerCase();
              return normalized != query && normalized.contains(query) && seen.add(normalized);
            }).take(4).toList();
            if (options.isEmpty) return const SizedBox.shrink();

            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                children: [
                  for (final option in options)
                    ListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                      leading: Icon(
                        userHistory.contains(option) ? CupertinoIcons.clock : icon,
                        size: 16,
                      ),
                      title: Text(option, maxLines: 1, overflow: TextOverflow.ellipsis),
                      onTap: () {
                        controller.value = TextEditingValue(
                          text: option,
                          selection: TextSelection.collapsed(offset: option.length),
                        );
                        HapticFeedback.selectionClick();
                        onSelected();
                      },
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAutocompleteTextField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required String hint,
    required IconData icon,
    required bool isDark,
    required List<String> allSuggestions,
    required Set<String> userHistory,
    String? Function(String?)? validator,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLabel(label, isDark),
            const SizedBox(height: 6),
            RawAutocomplete<String>(
              textEditingController: controller,
              focusNode: focusNode,
              optionsBuilder: (TextEditingValue textEditingValue) {
                final query = textEditingValue.text.trim().toLowerCase();
                if (query.isEmpty) {
                  return const Iterable<String>.empty();
                }
                final startsWithList = <String>[];
                final containsList = <String>[];
                for (final option in allSuggestions) {
                  final optLower = option.toLowerCase();
                  if (optLower.startsWith(query)) {
                    startsWithList.add(option);
                  } else if (optLower.contains(query)) {
                    containsList.add(option);
                  }
                }
                return [...startsWithList, ...containsList].take(5);
              },
              onSelected: (String selection) {
                HapticFeedback.selectionClick();
                controller.text = selection;
              },
              optionsViewBuilder: (context, onSelected, options) {
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 8,
                    shadowColor: Colors.black.withValues(alpha: 0.25),
                    color: AppColors.getSurface(
                        isDark: isDark,
                        isMonochrome: ThemeManager.isMonochrome),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: constraints.maxWidth,
                      constraints: const BoxConstraints(maxHeight: 220),
                      decoration: BoxDecoration(
                        color: AppColors.getSurface(
                            isDark: isDark,
                            isMonochrome: ThemeManager.isMonochrome),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.getBorder(
                              isDark: isDark,
                              isMonochrome: ThemeManager.isMonochrome),
                          width: 0.8,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          shrinkWrap: true,
                          itemCount: options.length,
                          separatorBuilder: (context, index) => Divider(
                            height: 1,
                            thickness: 0.5,
                            color: isDark
                                ? AppColors.borderDark.withValues(alpha: 0.5)
                                : AppColors.borderLight,
                          ),
                          itemBuilder: (BuildContext context, int index) {
                            final String option = options.elementAt(index);
                            final isRecent = userHistory.contains(option);
                            return InkWell(
                              onTap: () => onSelected(option),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                child: Row(
                                  children: [
                                    Icon(
                                      isRecent
                                          ? CupertinoIcons.clock_fill
                                          : icon,
                                      size: 15,
                                      color: isRecent
                                          ? (isDark ? AppColors.primary : const Color(0xFF18181B))
                                          : (isDark
                                              ? AppColors.textHintDark
                                              : AppColors.textHint),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        option,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: isRecent
                                              ? FontWeight.w600
                                              : FontWeight.w500,
                                          color: isDark
                                              ? AppColors.textPrimaryDark
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    if (isRecent)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isDark ? AppColors.primary.withValues(alpha: 0.15) : const Color(0xFFF4F4F5),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          LanguageManager.isEnglish
                                              ? 'History'
                                              : 'Riwayat',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: isDark ? AppColors.primary : const Color(0xFF18181B),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                );
              },
              fieldViewBuilder: (context, fieldTextEditingController,
                  fieldFocusNode, onFieldSubmitted) {
                return TextFormField(
                  controller: fieldTextEditingController,
                  focusNode: fieldFocusNode,
                  validator: validator,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimary,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: TextStyle(
                      color:
                          isDark ? AppColors.textHintDark : AppColors.textHint,
                      fontSize: 14,
                    ),
                    prefixIcon: Icon(
                      icon,
                      size: 18,
                      color:
                          isDark ? AppColors.textHintDark : AppColors.textHint,
                    ),
                    filled: true,
                    fillColor: AppColors.getSurfaceVariant(
                        isDark: isDark,
                        isMonochrome: ThemeManager.isMonochrome),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: AppColors.getBorder(
                            isDark: isDark,
                            isMonochrome: ThemeManager.isMonochrome),
                        width: 0.8,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: AppColors.getBorder(
                            isDark: isDark,
                            isMonochrome: ThemeManager.isMonochrome),
                        width: 0.8,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Theme.of(context).colorScheme.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    FocusNode? focusNode,
    required String label,
    required String hint,
    required IconData icon,
    required bool isDark,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    int maxLines = 1,
    int? maxLength,
  }) {
    final isMulti = maxLines > 1;
    final effectiveKeyboardType = keyboardType ??
        (isMulti ? TextInputType.multiline : TextInputType.text);
    final effectiveAction = textInputAction ??
        (isMulti ? TextInputAction.newline : TextInputAction.next);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, isDark),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          validator: validator,
          keyboardType: effectiveKeyboardType,
          textInputAction: effectiveAction,
          maxLines: maxLines,
          maxLength: maxLength,
          style: TextStyle(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: isDark ? AppColors.textHintDark : AppColors.textHint,
              fontSize: 14,
            ),
            prefixIcon: maxLines == 1
                ? Icon(
                    icon,
                    size: 18,
                    color: isDark ? AppColors.textHintDark : AppColors.textHint,
                  )
                : null,
            filled: true,
            fillColor: AppColors.getSurfaceVariant(
                isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: AppColors.getBorder(
                    isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
                width: 0.8,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: AppColors.getBorder(
                    isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
                width: 0.8,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required T value,
    required List<T> items,
    required String Function(T) getLabel,
    required void Function(T?) onChanged,
    required bool isDark,
  }) {
    final safeValue = items.contains(value) ? value : items.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, isDark),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.getSurfaceVariant(
                isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.getBorder(
                  isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
              width: 0.8,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: safeValue,
              isExpanded: true,
              dropdownColor: AppColors.getSurface(
                  isDark: isDark, isMonochrome: ThemeManager.isMonochrome),
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color:
                    isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
              items: items.map((item) {
                return DropdownMenuItem<T>(
                  value: item,
                  child: Text(getLabel(item)),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  IconData _getWorkSystemIcon(WorkSystem sys) {
    switch (sys) {
      case WorkSystem.onSite:
        return CupertinoIcons.building_2_fill;
      case WorkSystem.hybrid:
        return CupertinoIcons.arrow_2_squarepath;
      case WorkSystem.wfh:
        return CupertinoIcons.house_fill;
      case WorkSystem.remoteOverseas:
        return CupertinoIcons.globe;
      case WorkSystem.flexible:
        return CupertinoIcons.sparkles;
    }
  }

  IconData _getJobPortalIcon(JobPortal portal) {
    switch (portal) {
      case JobPortal.linkedIn:
        return CupertinoIcons.person_2_fill;
      case JobPortal.jobStreet:
        return CupertinoIcons.briefcase_fill;
      case JobPortal.glints:
        return CupertinoIcons.flame_fill;
      case JobPortal.kalibrr:
        return CupertinoIcons.compass_fill;
      case JobPortal.dealls:
        return CupertinoIcons.star_fill;
      case JobPortal.magangHub:
        return CupertinoIcons.rosette;
      case JobPortal.techInAsia:
        return CupertinoIcons.bolt_fill;
      case JobPortal.referral:
        return CupertinoIcons.person_crop_circle_badge_checkmark;
      case JobPortal.directEmail:
        return CupertinoIcons.mail_solid;
      case JobPortal.kitaLulus:
        return CupertinoIcons.check_mark_circled_solid;
      case JobPortal.jobFair:
        return CupertinoIcons.placemark_fill;
      case JobPortal.website:
        return CupertinoIcons.globe;
      case JobPortal.instagram:
        return CupertinoIcons.camera_fill;
      case JobPortal.komunitas:
        return CupertinoIcons.chat_bubble_2_fill;
      case JobPortal.freelance:
        return CupertinoIcons.device_laptop;
      case JobPortal.lainnya:
        return CupertinoIcons.ellipsis_circle_fill;
    }
  }

  Widget _buildSelectableChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
    required bool isMonochrome,
    IconData? icon,
  }) {
    final activeBg = isMonochrome
        ? (isDark ? Colors.white : const Color(0xFF18181B))
        : AppColors.pastelLime;
    final activeFg = isMonochrome
        ? (isDark ? const Color(0xFF18181B) : Colors.white)
        : AppColors.textOnPastel;
    final inactiveBg = isMonochrome
        ? (isDark ? const Color(0xFF27272A) : const Color(0xFFF4F4F5))
        : (isDark
            ? AppColors.darkSurfaceVariantPastel
            : AppColors.lightSurfaceVariantPastel);
    final inactiveBorder = isMonochrome
        ? (isDark ? AppColors.borderDark : AppColors.borderLight)
        : (isDark ? AppColors.darkBorderPastel : AppColors.lightBorderPastel);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : inactiveBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? activeBg : inactiveBorder,
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected
                    ? activeFg
                    : (isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? activeFg
                    : (isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  static final NumberFormat _formatter = NumberFormat.decimalPattern('id');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^\d]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final number = int.tryParse(digitsOnly);
    if (number == null) {
      return oldValue;
    }

    final formatted = _formatter.format(number);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
