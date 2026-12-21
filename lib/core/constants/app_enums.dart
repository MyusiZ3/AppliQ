enum EmploymentType {
  fullTime('Full Time'),
  internship('Internship'),
  contract('Contract'),
  partTime('Part Time'),
  freelance('Freelance');

  final String label;
  const EmploymentType(this.label);

  static EmploymentType fromString(String val) {
    return EmploymentType.values.firstWhere(
      (e) => e.label.toLowerCase() == val.trim().toLowerCase(),
      orElse: () => EmploymentType.fullTime,
    );
  }
}

enum WorkSystem {
  onSite('On-site'),
  hybrid('Hybrid'),
  wfh('WFH'),
  remoteOverseas('Remote Global'),
  flexible('Fleksibel');

  final String label;
  const WorkSystem(this.label);

  /// Nilai enum aman untuk database PostgreSQL lama (`On-site`, `Hybrid`, `WFH`)
  String get legacyDbLabel {
    switch (this) {
      case WorkSystem.onSite:
        return 'On-site';
      case WorkSystem.hybrid:
      case WorkSystem.flexible:
        return 'Hybrid';
      case WorkSystem.wfh:
      case WorkSystem.remoteOverseas:
        return 'WFH';
    }
  }

  static WorkSystem fromString(String val) {
    final clean = val.trim().toLowerCase();
    return WorkSystem.values.firstWhere(
      (e) => e.label.toLowerCase() == clean || e.name.toLowerCase() == clean,
      orElse: () => WorkSystem.onSite,
    );
  }
}

enum JobPortal {
  linkedIn('Linked In'),
  jobStreet('JobStreet'),
  glints('Glints'),
  kalibrr('Kalibrr'),
  dealls('Dealls'),
  magangHub('MagangHub'),
  jobFair('Job Fair'),
  techInAsia('Tech in Asia'),
  referral('Referral / Teman'),
  directEmail('Email / HR Outreach'),
  kitaLulus('KitaLulus'),
  website('Website Perusahaan'),
  instagram('Instagram / Sosmed'),
  komunitas('Komunitas / Grup'),
  freelance('Freelance Platform'),
  lainnya('Lainnya');

  final String label;
  const JobPortal(this.label);

  static const String _fallbackPrefix = '__portal:';

  /// Nilai enum aman untuk database PostgreSQL awal (`job_portal_type`)
  String get legacyDbLabel {
    switch (this) {
      case JobPortal.linkedIn:
        return 'Linked In';
      case JobPortal.jobStreet:
        return 'JobStreet';
      case JobPortal.glints:
        return 'Glints';
      case JobPortal.kitaLulus:
        return 'KitaLulus';
      case JobPortal.website:
        return 'Website';
      case JobPortal.instagram:
        return 'Instagram';
      case JobPortal.kalibrr:
      case JobPortal.dealls:
      case JobPortal.magangHub:
      case JobPortal.jobFair:
      case JobPortal.techInAsia:
      case JobPortal.referral:
      case JobPortal.directEmail:
      case JobPortal.komunitas:
      case JobPortal.freelance:
      case JobPortal.lainnya:
        return 'Lainnya';
    }
  }

  /// Apakah portal ini perlu fallback encoding ke `job_portal_custom` pada DB enum lama
  bool get requiresLegacyCustomEncoding {
    return legacyDbLabel == 'Lainnya' && this != JobPortal.lainnya;
  }

  /// Encode nama portal asli (+ catatan opsional) ke `job_portal_custom` agar aman dari error enum 22P02
  String? encodeFallbackCustom(String? customNote) {
    final trimmed = customNote?.trim();
    if (!requiresLegacyCustomEncoding) {
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    }
    if (trimmed != null && trimmed.isNotEmpty) {
      return '$_fallbackPrefix$name|$trimmed';
    }
    return '$_fallbackPrefix$name';
  }

  /// Decode pasangan `(job_portal, job_portal_custom)` dari DB menjadi enum `JobPortal` & custom text bersih
  static ({JobPortal portal, String? custom}) resolveFromDb(
    String? rawPortal,
    String? rawCustom,
  ) {
    final customTrimmed = rawCustom?.trim();
    if (customTrimmed != null && customTrimmed.startsWith(_fallbackPrefix)) {
      final payload = customTrimmed.substring(_fallbackPrefix.length);
      final sepIdx = payload.indexOf('|');
      final enumKey = sepIdx == -1 ? payload : payload.substring(0, sepIdx);
      final note = sepIdx == -1 ? null : payload.substring(sepIdx + 1).trim();
      final resolved = fromString(enumKey);
      return (
        portal: resolved,
        custom: (note == null || note.isEmpty) ? null : note,
      );
    }

    final parsedPortal = fromString(rawPortal ?? 'Linked In');
    return (
      portal: parsedPortal,
      custom: (customTrimmed == null || customTrimmed.isEmpty)
          ? null
          : customTrimmed,
    );
  }

  static JobPortal fromString(String val) {
    final clean = val.trim().toLowerCase();
    if (clean == 'website') return JobPortal.website;
    if (clean == 'instagram') return JobPortal.instagram;
    if (clean == 'linkedin') return JobPortal.linkedIn;
    if (clean == 'job fair / kampus' || clean == 'job fair / campus') {
      return JobPortal.jobFair;
    }
    if (clean == 'referral / colleague' || clean == 'referral') {
      return JobPortal.referral;
    }
    if (clean == 'direct email / hr outreach') return JobPortal.directEmail;
    if (clean == 'magang hub' || clean == 'maganghub') {
      return JobPortal.magangHub;
    }
    return JobPortal.values.firstWhere(
      (e) => e.label.toLowerCase() == clean || e.name.toLowerCase() == clean,
      orElse: () => JobPortal.linkedIn,
    );
  }
}

enum ApplicationStatus {
  applied('Applied'),
  interview('Interview'),
  offering('Offering'),
  accepted('Accepted'),
  rejected('Rejected'),
  noResponse('No Response');

  final String label;
  const ApplicationStatus(this.label);

  static ApplicationStatus fromString(String val) {
    final normalized = val.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
    return ApplicationStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == normalized,
      orElse: () => ApplicationStatus.applied,
    );
  }
}
