import 'package:flutter/foundation.dart' show setEquals;

import '../models/application_log.dart';
import '../models/job_application.dart';

// Compare against the snapshot the user saw, never a refreshed cache entry.
// An absent key leaves the column alone. A present null clears it.
Map<String, dynamic> _changes(
  Map<String, dynamic> before,
  Map<String, dynamic> after,
  List<String> fields,
) {
  Object? comparable(Object? value) {
    if (value is! String) return value;
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  return {
    for (final key in fields)
      if (comparable(before[key]) != comparable(after[key])) key: after[key],
  };
}

extension ApplicationPatch on JobApplication {
  Map<String, dynamic> changesFrom(JobApplication original) {
    if (id != original.id || userId != original.userId) {
      throw ArgumentError('Application does not match the original');
    }
    final patch = _changes(original.toJson(), toJson(), const [
      'company_name',
      'position_title',
      'location',
      'employment_type',
      'work_system',
      'job_portal',
      'job_portal_custom',
      'job_url',
      'status',
      'applied_date',
      'salary_expectation',
      'salary_offered',
      'notes',
      'cv_file_url',
      'cv_file_name',
    ]);

    // Older schemas encode the portal itself inside job_portal_custom.
    // Keep the pair together when that encoding may need to change.
    if (patch.containsKey('job_portal') &&
        original.jobPortal.requiresLegacyCustomEncoding) {
      patch['job_portal_custom'] = jobPortalCustom;
    } else if (patch.containsKey('job_portal_custom') &&
        jobPortal.requiresLegacyCustomEncoding) {
      patch['job_portal'] = jobPortal.label;
    }

    final previous = original.reachedStages.toSet();
    final stages = reachedStages.toSet();
    if (status != original.status || !setEquals(stages, previous)) {
      stages.addAll(['applied', status.name.toLowerCase()]);
      if (!setEquals(stages, previous)) patch['reached_stages'] = stages.toList();
    }
    if (patch.isNotEmpty) {
      patch['updated_at'] = DateTime.now().toUtc().toIso8601String();
    }
    return patch;
  }
}

extension ApplicationLogPatch on ApplicationLog {
  Map<String, dynamic> changesFrom(ApplicationLog original) {
    if (id != original.id ||
        userId != original.userId ||
        applicationId != original.applicationId) {
      throw ArgumentError('Stage does not match the original');
    }
    return _changes(original.toJson(), toJson(), const [
      'stage_name',
      'scheduled_at',
      'interviewer_name',
      'meeting_link',
      'notes',
      'result',
    ]);
  }
}
