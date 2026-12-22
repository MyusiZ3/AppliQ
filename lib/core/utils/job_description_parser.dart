import '../constants/app_enums.dart';

class ParsedJobDescription {
  final String? companyName;
  final String? companyAbout;
  final String? positionTitle;
  final String? location;
  final WorkSystem? workSystem;
  final EmploymentType? employmentType;
  final JobPortal? jobPortal;
  final String? jobPortalCustom;
  final String? jobUrl;
  final double? salaryExpectation;
  final String? notes;

  const ParsedJobDescription({
    this.companyName,
    this.companyAbout,
    this.positionTitle,
    this.location,
    this.workSystem,
    this.employmentType,
    this.jobPortal,
    this.jobPortalCustom,
    this.jobUrl,
    this.salaryExpectation,
    this.notes,
  });

  int get detectedFieldCount {
    int count = 0;
    if (companyName != null && companyName!.isNotEmpty) count++;
    if (companyAbout != null && companyAbout!.isNotEmpty) count++;
    if (positionTitle != null && positionTitle!.isNotEmpty) count++;
    if (location != null && location!.isNotEmpty) count++;
    if (workSystem != null) count++;
    if (employmentType != null) count++;
    if (jobPortal != null) count++;
    if (jobUrl != null && jobUrl!.isNotEmpty) count++;
    if (salaryExpectation != null) count++;
    if (notes != null && notes!.isNotEmpty) count++;
    return count;
  }
}

class JobDescriptionParser {
  /// Known cities & regions for location extraction
  static const List<String> _knownLocations = [
    'Jakarta Selatan',
    'Jakarta Pusat',
    'Jakarta Barat',
    'Jakarta Timur',
    'Jakarta Utara',
    'DKI Jakarta',
    'Jakarta',
    'Tangerang Selatan',
    'Tangerang',
    'Bekasi',
    'Depok',
    'Bogor',
    'Bandung',
    'Surabaya',
    'Yogyakarta',
    'Jogja',
    'Semarang',
    'Malang',
    'Solo',
    'Surakarta',
    'Denpasar',
    'Bali',
    'Medan',
    'Palembang',
    'Makassar',
    'Batam',
    'Pekanbaru',
    'Balikpapan',
    'Samarinda',
    'Banjarmasin',
    'Pontianak',
    'Manado',
    'Lampung',
    'Cikarang',
    'Karawang',
    'Singapore',
    'Kuala Lumpur',
    'Tokyo',
    'Sydney',
    'London',
  ];

  /// Common job position titles
  static const List<String> _commonPositions = [
    'Software Engineer',
    'Frontend Developer',
    'Backend Developer',
    'Full Stack Developer',
    'Mobile Developer',
    'Flutter Developer',
    'React Native Developer',
    'Android Developer',
    'iOS Developer',
    'Web Developer',
    'DevOps Engineer',
    'Cloud Engineer',
    'Site Reliability Engineer (SRE)',
    'QA Engineer',
    'Quality Assurance',
    'Software Tester',
    'Automation Engineer',
    'UI/UX Designer',
    'Product Designer',
    'UX Researcher',
    'Visual Designer',
    'Graphic Designer',
    'Product Manager',
    'Project Manager',
    'Scrum Master',
    'Product Owner',
    'Data Scientist',
    'Data Analyst',
    'Data Engineer',
    'Machine Learning Engineer',
    'AI Engineer',
    'Cyber Security',
    'Security Engineer',
    'System Administrator',
    'Network Engineer',
    'Digital Marketing',
    'SEO Specialist',
    'Content Creator',
    'Social Media Specialist',
    'Copywriter',
    'Human Resources',
    'HR Specialist',
    'Talent Acquisition',
    'Recruiter',
    'HR Generalist',
    'Account Executive',
    'Business Development',
    'Sales Executive',
    'Sales Specialist',
    'Customer Support',
    'Customer Service',
    'Operations Specialist',
    'Finance & Accounting',
  ];

  /// Parses raw job post text into a structured [ParsedJobDescription].
  static ParsedJobDescription parse(
    String rawText, {
    Iterable<String>? extraCompanies,
    Iterable<String>? extraPositions,
    Iterable<String>? extraLocations,
  }) {
    if (rawText.trim().isEmpty) {
      return const ParsedJobDescription();
    }

    final text = rawText.trim().replaceAll('\u00a0', ' ').replaceAll('：', ':');
    final companySection = _extractCompanySection(text);
    final jobText = companySection.textWithoutAbout;
    final lines = jobText
        .split(RegExp(r'[\r\n|•]+'))
        .map((line) => line
            .trim()
            .replaceFirst(
                RegExp(r'^(?:[-*#]+\s*|[📍🏢💼💰]\s*)', unicode: true), '')
            .replaceAll('**', '')
            .replaceAll(RegExp(r'[ \t]+'), ' '))
        .where((l) => l.isNotEmpty)
        .toList();
    final header = lines
        .takeWhile((l) => !_section.hasMatch(l))
        .take(30)
        .where((l) => !l.startsWith('http'))
        .toList();
    final info = header.join('\n');
    final jobUrl = _extractUrl(jobText);
    final jobPortal = _detectJobPortal(jobText, jobUrl);
    final workSystem = _detectWorkSystem(_label(
            header, r'work (?:system|mode|style|arrangement)|sistem kerja') ??
        info);
    final employmentType = _detectEmploymentType(_label(header,
            r'tipe(?: pekerjaan)?|jenis pekerjaan|employment type|job type') ??
        info);
    final salary = _extractSalary(jobText);
    final pair = _matchLine(
        header.take(5).where((line) => !RegExp(
                r'^(?:based|berlokasi|penempatan|lokasi|apply|kirim|silakan|join)\b',
                caseSensitive: false)
            .hasMatch(line)),
        r'^([^:]{3,70}?)\s+(?:at|di|@)\s+([^:]{2,70}?)$');
    final hiring = _matchLine(header,
        r'^(?:(.{2,70}?)\s+(?:is |sedang )?)?(?:hiring|looking for|mencari|membuka lowongan(?: untuk)?|dibutuhkan)(?!\s+segera\s*[:!]?$)(?:\s+(?:a|an|posisi))?[:! ]+(.{3,80}?)(?:\s+(?:in|at|di|to|with)\s+.*|[!.])?$');
    final explicitCompany = _label(header,
            r'company(?: name)?|nama perusahaan|perusahaan|employer|at|organisasi') ??
        _company(header, extraCompanies) ??
        pair?[2] ??
        (RegExp(r'^(we|kami|we are|we.re|currently)$', caseSensitive: false)
                .hasMatch(hiring?[1] ?? '')
            ? null
            : hiring?[1]);
    final positionTitle = _label(header,
            r'position(?: title)?|posisi|role|job title|title|jabatan|lowongan(?: kerja)?|hiring for|we are hiring') ??
        hiring?[2] ??
        pair?[1] ??
        _position(header, extraPositions);
    final companyName =
        explicitCompany ?? _adjacentCompany(header, positionTitle);
    final rawLocation = _label(header,
            r'location|job location|lokasi(?: kerja)?|penempatan|placement|based in|kantor|domisili') ??
        _matchLine(header, r'^(?:based in|berlokasi di)\s+(.+)$')?[1] ??
        _known(header, [...?extraLocations, ..._knownLocations]);
    final location = rawLocation
        ?.replaceFirst(
            RegExp(r'\s*[(\[]?(?:wfo|wfh|hybrid|remote|on[- ]?site)[)\]]?$',
                caseSensitive: false),
            '')
        .trim();
    final finalSection = companySection.about != null
        ? companySection
        : _extractCompanySection(text, companyName: companyName);
    final notes = _extractNotes(finalSection.textWithoutAbout
        .split(RegExp(r'\r?\n'))
        .map((s) => s.trim())
        .toList());

    return ParsedJobDescription(
      companyName: companyName,
      companyAbout: finalSection.about,
      positionTitle: positionTitle,
      location: location?.isEmpty == true ? null : location,
      workSystem: workSystem,
      employmentType: employmentType,
      jobPortal: jobPortal,
      jobUrl: jobUrl,
      salaryExpectation: salary,
      notes: notes,
    );
  }

  static const maxCompanyAboutLength = 2000;

  static final _companyHeading = RegExp(
    r'^(?:about (?:us|(?:the )?company|(?:the )?employer)|company (?:overview|profile|description)|tentang (?:perusahaan|kami)|profil perusahaan|sekilas (?:tentang )?perusahaan)(?:\s*[:–—-]\s*(.*))?$',
    caseSensitive: false,
  );

  static final _nextCompanySection = RegExp(
    r'^(?:(?:job title|role|position|company(?: name)?|employment type|work mode|location|lokasi|posisi|gaji|salary)\s*[:=]|(?:what (?:you.ll do|we offer)|how to apply|apply now|cara melamar|kirim cv|about the (?:team|job|role)|tentang posisi|equal opportunity|similar jobs|lowongan serupa|lowongan lainnya|laporkan lowongan|tips aman cari kerja|jika (?:anda|kamu) memenuhi)\b)',
    caseSensitive: false,
  );

  static final _companyMetadata = RegExp(
    r'^(?:industri|industry|lokasi(?: utama)?|location|ukuran perusahaan|company size|alamat kantor|office address|website|situs web|budaya|culture|benefit perusahaan|tunjangan|company benefits|kehidupan dan budaya)\s*[:.]?$',
    caseSensitive: false,
  );
  static final _companyUiLabel = RegExp(
    r'^(?:(?:image|gambar):\s*.+|selengkapnya|lihat selengkapnya|lihat profil perusahaan|read more|show more|see more|view company profile)$',
    caseSensitive: false,
  );
  static final _employeeCount = RegExp(
    r'^\d[\d.,+]*(?:\s*[-–—]\s*\d[\d.,+]*)?\s+(?:karyawan|pegawai|employees?)$',
    caseSensitive: false,
  );

  static String? extractCompanyAbout(String text, {String? companyName}) =>
      _extractCompanySection(text, companyName: companyName).about;

  static ({String? about, String textWithoutAbout}) _extractCompanySection(
    String text, {
    String? companyName,
  }) {
    final lines = text.replaceAll('\u00a0', ' ').replaceAll('：', ':')
        .split(RegExp(r'\r?\n'));
    final name = companyName?.trim().replaceAll(RegExp(r'\s+'), ' ');
    final namedHeading = name == null || name.isEmpty
        ? null
        : RegExp(
            r'^(?:tentang (?:perusahaan )?|about )' +
                RegExp.escape(name) +
                r'(?:\s*[:–—-]\s*(.*))?$',
            caseSensitive: false,
          );
    String cleanHeading(String line) => line
        .trim()
        .replaceFirst(RegExp(r'^[#*•\-]+\s*'), '')
        .replaceAll('**', '')
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .trim();

    for (var start = 0; start < lines.length; start++) {
      final label = cleanHeading(lines[start]);
      final heading =
          _companyHeading.firstMatch(label) ?? namedHeading?.firstMatch(label);
      if (heading == null) continue;
      final paragraph = <String>[if (heading[1] != null) heading[1]!];
      var end = start + 1;
      while (end < lines.length) {
        final line = cleanHeading(lines[end]);
        if (_section.hasMatch(line) ||
            _nextCompanySection.hasMatch(line) ||
            _companyHeading.hasMatch(line) ||
            (namedHeading?.hasMatch(line) ?? false) ||
            _companyMetadata.hasMatch(line) ||
            RegExp(r'^#{1,6}\s').hasMatch(lines[end].trim())) {
          break;
        }
        if (heading[1]?.trim().isNotEmpty != true &&
            !_containsCompanyParagraph(paragraph) &&
            _employeeCount.hasMatch(line)) {
          // Glints puts the industry immediately before the employee count.
          paragraph.clear();
        } else if (!_companyUiLabel.hasMatch(line) &&
            (paragraph.any((part) => part.isNotEmpty) ||
                line.toLowerCase() != name?.toLowerCase())) {
          paragraph.add(lines[end].trim());
        }
        end++;
      }
      final about = normalizeCompanyAbout(paragraph.join('\n'));
      if (about != null) {
        return (
          about: about,
          textWithoutAbout: [...lines.take(start), ...lines.skip(end)].join('\n'),
        );
      }
    }
    return (about: null, textWithoutAbout: text);
  }

  static bool _containsCompanyParagraph(List<String> lines) =>
      lines.any((line) => line.split(RegExp(r'\s+')).length >= 8);

  static String? normalizeCompanyAbout(String value) {
    final text = value.trim();
    if (text.isEmpty) return null;
    return String.fromCharCodes(text.runes.take(maxCompanyAboutLength)).trimRight();
  }

  static String? _extractUrl(String text) {
    final urlRegex = RegExp(r'https?://[^\s)\]>"<>]+', caseSensitive: false);
    final match = urlRegex.firstMatch(text);
    return match?.group(0)?.replaceFirst(RegExp(r'[.,;!]+$'), '');
  }

  static JobPortal? _detectJobPortal(String text, String? url) {
    final lower =
        (url == null ? text : Uri.tryParse(url)?.host ?? '').toLowerCase();
    if (lower.contains('maganghub')) return JobPortal.magangHub;

    if (lower.contains('linkedin.com') || lower.contains('linkedin')) {
      return JobPortal.linkedIn;
    }
    if (lower.contains('jobstreet.co') || lower.contains('jobstreet')) {
      return JobPortal.jobStreet;
    }
    if (lower.contains('glints.com') || lower.contains('glints')) {
      return JobPortal.glints;
    }
    if (lower.contains('kalibrr.com') || lower.contains('kalibrr')) {
      return JobPortal.kalibrr;
    }
    if (lower.contains('dealls.com') || lower.contains('dealls')) {
      return JobPortal.dealls;
    }
    if (lower.contains('techinasia.com') || lower.contains('tech in asia')) {
      return JobPortal.techInAsia;
    }
    if (lower.contains('kitalulus.com') || lower.contains('kitalulus')) {
      return JobPortal.kitaLulus;
    }
    if (lower.contains('instagram.com') || lower.contains('instagram')) {
      return JobPortal.instagram;
    }
    if (lower.contains('job fair') ||
        lower.contains('jobfair') ||
        lower.contains('campus hiring')) {
      return JobPortal.jobFair;
    }
    if (url != null) return JobPortal.website;
    if (lower.contains('kirim cv ke') ||
        lower.contains('send your cv to') ||
        lower.contains('email:')) {
      return JobPortal.directEmail;
    }
    return null;
  }

  static WorkSystem? _detectWorkSystem(String text) {
    final value = text.toLowerCase();
    if (RegExp(r'\b(remote global|remote worldwide|overseas remote)\b')
        .hasMatch(value)) {
      return WorkSystem.remoteOverseas;
    }
    if (RegExp(r'\b(hybrid|flexible office)\b').hasMatch(value)) {
      return WorkSystem.hybrid;
    }
    if (RegExp(r'\b(wfo|work from office|on[- ]?site)\b').hasMatch(value)) {
      return WorkSystem.onSite;
    }
    if (RegExp(r'\b(wfh|work from home|remote)\b').hasMatch(value)) {
      return WorkSystem.wfh;
    }
    if (RegExp(r'\b(fleksibel|flexible)\b').hasMatch(value)) {
      return WorkSystem.flexible;
    }
    return null;
  }

  static EmploymentType? _detectEmploymentType(String text) {
    final lower = text.toLowerCase().replaceAll('_', ' ');
    if (RegExp(r'\b(internship|intern|magang|praktik kerja)\b')
        .hasMatch(lower)) {
      return EmploymentType.internship;
    }
    if (RegExp(r'\b(contract|contractor|kontrak|pkwt|temporary)\b')
        .hasMatch(lower)) {
      return EmploymentType.contract;
    }
    if (RegExp(r'\b(freelance|freelancer|project-based|lepas)\b')
        .hasMatch(lower)) {
      return EmploymentType.freelance;
    }
    if (RegExp(r'\b(part[- ]time|paruh waktu)\b').hasMatch(lower)) {
      return EmploymentType.partTime;
    }
    if (RegExp(r'\b(full[- ]time|tetap|pkwtt|permanent)\b').hasMatch(lower)) {
      return EmploymentType.fullTime;
    }
    return null;
  }

  static double? _extractSalary(String text) {
    final amount = RegExp(
        r'(\d+(?:[.,]\d+)*)\s*(juta|jt|million|mio|ribu|rb|k\b)?(?:\s*(?:[-–—]|sampai|to|s/d)\s*(?:rp|idr)?[. ]*\d+(?:[.,]\d+)*\s*(juta|jt|million|mio|ribu|rb|k\b)?)?',
        caseSensitive: false);
    for (var line in text.split('\n')) {
      if (RegExp(r'[$€\u00a3]|(?:usd|eur|sgd|gbp)\b', caseSensitive: false)
          .hasMatch(line)) {
        continue;
      }
      final marker = RegExp(
              r'\b(?:rp|idr|salary|gaji|upah|kompensasi)(?=[. :\d])',
              caseSensitive: false)
          .firstMatch(line);
      if (marker == null &&
          !RegExp(r'\d\s*(jt|juta|mio)\b', caseSensitive: false)
              .hasMatch(line)) {
        continue;
      }
      final match = amount.firstMatch(line.substring(marker?.end ?? 0));
      if (match == null) continue;
      final suffix = match[2] ?? match[3];
      if (suffix == null && match[1]!.length < 5) continue;
      final value = _parseNumberToRupiah(match[1], suffix);
      if (value != null && value.isFinite && value >= 10000) return value;
    }
    return null;
  }

  static double? _parseNumberToRupiah(String? rawNum, String? suffix) {
    if (rawNum == null) return null;
    var s = rawNum.trim();
    if (s.isEmpty) return null;

    // Strip trailing ',-' or ', -' or '.-'
    s = s.replaceAll(RegExp(r'[\.,]\s*-$'), '');

    double? baseValue;

    // Detect and handle decimal places (e.g. 20.000,00 or 20,000.00 or 8,5 or 8.5)
    final hasComma = s.contains(',');
    final hasDot = s.contains('.');

    if (hasComma && hasDot) {
      final lastComma = s.lastIndexOf(',');
      final lastDot = s.lastIndexOf('.');
      if (lastComma > lastDot) {
        // Indonesian format: 20.000,00 or 1.500.000,50
        final afterComma = s.substring(lastComma + 1);
        if (afterComma.length <= 2 && RegExp(r'^\d+$').hasMatch(afterComma)) {
          final intPart = s.substring(0, lastComma).replaceAll('.', '');
          baseValue = double.tryParse('$intPart.$afterComma');
        } else {
          final clean = s.replaceAll(RegExp(r'[^\d]'), '');
          baseValue = double.tryParse(clean);
        }
      } else {
        // US format: 20,000.00 or 1,500,000.50
        final afterDot = s.substring(lastDot + 1);
        if (afterDot.length <= 2 && RegExp(r'^\d+$').hasMatch(afterDot)) {
          final intPart = s.substring(0, lastDot).replaceAll(',', '');
          baseValue = double.tryParse('$intPart.$afterDot');
        } else {
          final clean = s.replaceAll(RegExp(r'[^\d]'), '');
          baseValue = double.tryParse(clean);
        }
      }
    } else if (hasComma) {
      final parts = s.split(',');
      // If single comma followed by 1 or 2 digits (e.g. "20,00" or "8,5"):
      if (parts.length == 2 &&
          parts[1].length <= 2 &&
          RegExp(r'^\d+$').hasMatch(parts[1])) {
        baseValue = double.tryParse('${parts[0]}.${parts[1]}');
      } else {
        // Thousands separator like "20,000"
        final clean = s.replaceAll(',', '');
        baseValue = double.tryParse(clean);
      }
    } else if (hasDot) {
      final parts = s.split('.');
      // If single dot followed by 1 or 2 digits (e.g. "8.5" or "20.00"):
      if (parts.length == 2 &&
          parts[1].length <= 2 &&
          RegExp(r'^\d+$').hasMatch(parts[1])) {
        baseValue = double.tryParse('${parts[0]}.${parts[1]}');
      } else {
        // Thousands separator like "20.000" or "20.000.000"
        final clean = s.replaceAll('.', '');
        baseValue = double.tryParse(clean);
      }
    } else {
      final clean = s.replaceAll(RegExp(r'[^\d]'), '');
      baseValue = double.tryParse(clean);
    }

    if (baseValue == null || baseValue <= 0) return null;

    double val = baseValue;
    final sLower = suffix?.toLowerCase() ?? '';

    if (sLower.contains('k') ||
        sLower.contains('rb') ||
        sLower.contains('ribu') ||
        sLower.contains('thousand')) {
      if (val < 100000) {
        val = val * 1000;
      }
    } else if (sLower.contains('jt') ||
        sLower.contains('juta') ||
        sLower.contains('million') ||
        sLower.contains('mio')) {
      if (val < 1000) {
        val = val * 1000000;
      }
    } else if (val < 100) {
      // e.g. "Gaji 12 - 15" -> likely 12jt
      val = val * 1000000;
    }

    return val;
  }

  static final _section = RegExp(
      r'^(?:[*#•-]+\s*)?(requirements?|qualifications?|responsibilities|about the (job|role)|kualifikasi|persyaratan|tanggung jawab|kriteria|syarat|job desc(?:ription)?|deskripsi pekerjaan|tugas|benefits?)\b',
      caseSensitive: false);

  static RegExpMatch? _matchLine(Iterable<String> lines, String pattern) {
    final regex = RegExp(pattern, caseSensitive: false);
    for (final line in lines) {
      final match = regex.firstMatch(line);
      if (match != null) return match;
    }
    return null;
  }

  static String? _label(List<String> lines, String labels) {
    final regex =
        RegExp('^(?:$labels)' r'\s*[:=\-]\s*(.*)$', caseSensitive: false);
    for (var i = 0; i < lines.length; i++) {
      final match = regex.firstMatch(lines[i]);
      if (match == null) continue;
      var value = match[1]!.trim();
      if (value.isEmpty &&
          i + 1 < lines.length &&
          !lines[i + 1].contains(':')) {
        value = lines[i + 1];
      }
      if (value.isNotEmpty && value.length <= 160) return value;
    }
    return null;
  }

  // Copied job boards often place the employer directly above/below the role.
  static String? _adjacentCompany(List<String> header, String? title) {
    if (title == null || header.length < 3) return null;
    final index = header.indexOf(title);
    if (index != 0 && index != 1) return null;
    final candidate = header[1 - index];
    if (candidate.length > 65 ||
        candidate.length < 2 ||
        RegExp(r'[:!@#]|https?://|\b(lowongan|urgent|hiring|dibutuhkan|apply|jobs?|recruitment|loker|looking|location|posted|days?|ago|gaji|salary|terbaru|segera|open|vacancy|rekrutmen|募集)\b',
                caseSensitive: false)
            .hasMatch(candidate) ||
        _known([candidate], _knownLocations) != null ||
        _detectEmploymentType(candidate) != null ||
        _detectWorkSystem(candidate) != null) {
      return null;
    }
    final context = header.skip(2).take(4).toList();
    if (_known(context, _knownLocations) == null &&
        !_labelContext.hasMatch(context.join(' '))) {
      return null;
    }
    return candidate;
  }

  static final _labelContext = RegExp(
      r'\b(location|lokasi|hybrid|on-site|remote|full[- ]time|part[- ]time|applicants?|pelamar)\b',
      caseSensitive: false);

  static String? _company(List<String> lines, Iterable<String>? companies) {
    for (final line in lines) {
      final name = RegExp(
              r'^(?:PT|CV|UD|Yayasan)\.?\s+(.{2,80}?)(?=\s+(?:is|lagi|sedang|membuka|looking|hiring|open|berlokasi|mencari)\b|[,!:]| - |$)',
              caseSensitive: false)
          .firstMatch(line);
      if (name != null &&
          !RegExp(r'^CV\s+(ke|to|anda|via)\b', caseSensitive: false)
              .hasMatch(line)) {
        return name[0];
      }
    }
    return _known(lines, companies ?? []);
  }

  static String? _known(List<String> lines, Iterable<String> values) {
    final sorted = values.where((v) => v.trim().length >= 3).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final line in lines) {
      for (final value in sorted) {
        if (line.toLowerCase().contains(value.toLowerCase()) &&
            RegExp(r'\b' + RegExp.escape(value) + r'\b', caseSensitive: false)
                .hasMatch(line)) {
          return value;
        }
      }
    }
    return null;
  }

  static String? _position(List<String> lines, Iterable<String>? positions) {
    final candidates = lines
        .where((line) =>
            line.length < 90 &&
            !line.contains(':') &&
            !RegExp(r'^(pt|cv)\b', caseSensitive: false).hasMatch(line))
        .toList();
    for (final line in candidates) {
      if (RegExp(
              r'\b(engineer|programmer|architect|developer|designer|analyst|technician|writer|manager|accountant|admin|staff|officer|supervisor|specialist|operator|intern|kasir|barista|perawat|apoteker|guru|akuntan|sales)\b',
              caseSensitive: false)
          .hasMatch(line)) {
        return line;
      }
    }
    return _known(candidates, [...?positions, ..._commonPositions]);
  }

  static String? _extractNotes(List<String> lines) {
    final start = lines.indexWhere(_section.hasMatch);
    if (start < 0) return null;
    final notes = lines
        .skip(start)
        .takeWhile((l) => !RegExp(
                r'^(kirim cv|apply now|how to apply|cara melamar|similar jobs|lowongan serupa)',
                caseSensitive: false)
            .hasMatch(l))
        .join('\n')
        .trim();
    return notes.isEmpty ? null : notes;
  }
}
