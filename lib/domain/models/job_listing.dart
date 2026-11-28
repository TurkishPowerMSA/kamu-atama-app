import 'package:flutter/foundation.dart';
import '../../core/constants/turkey_cities.dart';
import 'user_profile.dart';

/// Kamu ilanı kategorileri.
enum JobCategory {
  memur4a('Memur (4-A)'),
  sozlesmeli4b('Sözleşmeli (4-B)'),
  isciIskur('İşçi (İŞKUR)'),
  kpsssiz("KPSS'siz"),
  polisAsker('Polis / Asker'),
  akademik('Akademik');

  const JobCategory(this.label);
  final String label;

  static JobCategory fromKey(String? key) {
    switch (key) {
      case 'memur_4a':
        return JobCategory.memur4a;
      case 'sozlesmeli_4b':
        return JobCategory.sozlesmeli4b;
      case 'isci_iskur':
        return JobCategory.isciIskur;
      case 'kpsssiz':
        return JobCategory.kpsssiz;
      case 'polis_asker':
        return JobCategory.polisAsker;
      case 'akademik':
        return JobCategory.akademik;
      default:
        return JobCategory.sozlesmeli4b;
    }
  }
}

/// Başvuru takip durumları.
enum SavedJobStatus {
  saved('Kaydedildi'),
  applied('Başvuruldu'),
  interview('Mülakat / Evrak'),
  completed('Tamamlandı');

  const SavedJobStatus(this.label);
  final String label;
}

/// Tek bir ilan içindeki alt kadro / meslek satırı (kendi öğrenim ve KPSS şartıyla).
@immutable
class JobPosition {
  const JobPosition({
    required this.title,
    required this.summary,
    this.quota = 1,
    this.education,
    this.kpssType,
    this.minKpss,
    this.departments = const [],
  });

  final String title;
  final String summary;
  final int quota;
  final EducationLevel? education;
  final String? kpssType;
  final double? minKpss;
  final List<String> departments;

  factory JobPosition.fromJson(Map<String, dynamic> json) {
    return JobPosition(
      title: (json['title'] as String?) ?? '',
      summary: (json['summary'] as String?) ?? '',
      quota: (json['quota'] as int?) ?? 1,
      education: json['education'] != null ? EducationLevel.fromKey(json['education'].toString()) : null,
      kpssType: json['kpss_type'] as String?,
      minKpss: (json['min_kpss'] as num?)?.toDouble(),
      departments: ((json['departments'] as List?) ?? []).map((e) => e.toString()).toList(),
    );
  }
}

/// Kamu personel alım ilanı modeli (Web, Android, iOS ortak veri modeli).
@immutable
class JobListing {
  const JobListing({
    required this.id,
    required this.title,
    required this.institutionName,
    required this.category,
    required this.quotaCount,
    required this.publishDate,
    required this.applicationEnd,
    required this.officialSourceUrl,
    this.institutionLogoUrl,
    this.applicationUrl,
    this.cityCodes = const [],
    this.cityNames = const [],
    this.isNationwide = false,
    this.applicationStart,
    this.minEducation = EducationLevel.lise,
    this.educationLevels = const [EducationLevel.lise],
    this.requiredDepartments = const [],
    this.kpssRequired = true,
    this.kpssType,
    this.minKpssScore,
    this.kpssRequirements = const {},
    this.minAlesScore,
    this.minYdsScore,
    this.hasInterview,
    this.minAge,
    this.maxAge,
    this.minHeightCm,
    this.requiredGender,
    this.requiredLicenses = const [],
    this.requiredCertificates = const [],
    this.requiresStudent,
    this.minSgkDays = 0,
    this.requiresDisabled = false,
    this.requiresSecurityCard = false,
    this.requiresResidence = false,
    this.highlights = const [],
    this.aiVerified = false,
    this.positions = const [],
    this.sourceName = 'SBB Kamu İlan',
    this.summaryNotes,
  });

  final String id;
  final String title;
  final String institutionName;
  final String? institutionLogoUrl;
  final String? applicationUrl;
  final JobCategory category;
  final List<int> cityCodes;
  final List<String> cityNames;
  final bool isNationwide;
  final int quotaCount;
  final DateTime publishDate;
  final DateTime? applicationStart;
  final DateTime applicationEnd;
  final EducationLevel minEducation;
  final List<EducationLevel> educationLevels;
  final List<String> requiredDepartments;
  final bool kpssRequired;
  final String? kpssType;
  final double? minKpssScore;
  final Map<String, double> kpssRequirements;
  final double? minAlesScore;
  final double? minYdsScore;
  final bool? hasInterview;
  final int? minAge;
  final int? maxAge;
  final int? minHeightCm;
  final CandidateGender? requiredGender;
  final List<String> requiredLicenses;
  final List<String> requiredCertificates;
  final bool? requiresStudent;
  final int minSgkDays;
  final bool requiresDisabled;
  final bool requiresSecurityCard;
  final bool requiresResidence;
  final List<String> highlights;
  final bool aiVerified;
  final List<JobPosition> positions;
  final String officialSourceUrl;
  final String sourceName;
  final String? summaryNotes;

  String get locationLabel {
    if (isNationwide || cityNames.isEmpty) return 'Türkiye Geneli';
    if (cityNames.length == 1) return cityNames.first;
    return '${cityNames.first} +${cityNames.length - 1} il';
  }

  String get interviewLabel {
    if (hasInterview == false) return 'Mülakatsız';
    if (hasInterview == true) return 'Sözlü / Mülakatlı';
    return 'İlan Metninde';
  }

  String get kpssSummaryLabel {
    if (!kpssRequired) {
      if (category == JobCategory.akademik) {
        final parts = <String>[
          if (minAlesScore != null) 'ALES ${minAlesScore!.toStringAsFixed(0)}+',
          if (minYdsScore != null) 'YDS ${minYdsScore!.toStringAsFixed(0)}+',
        ];
        return parts.isNotEmpty ? parts.join(' · ') : 'Akademik Şartlı';
      }
      return "KPSS'siz";
    }
    if (kpssRequirements.isNotEmpty) {
      return kpssRequirements.entries
          .map((e) => '${e.key} ${e.value.toStringAsFixed(0)}+')
          .take(3)
          .join(' · ');
    }
    if (kpssType != null && minKpssScore != null) {
      return '$kpssType ${minKpssScore!.toStringAsFixed(0)}+';
    }
    return "KPSS'li";
  }

  int daysLeft([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final end = DateTime(applicationEnd.year, applicationEnd.month, applicationEnd.day);
    return end.difference(today).inDays;
  }

  factory JobListing.fromJson(Map<String, dynamic> row) {
    final codes = List<int>.from((row['city_codes'] as List?) ?? []);
    final rawCityNames = (row['city_names'] as List?)?.map((e) => e.toString()).toList();
    final resolvedNames = (rawCityNames != null && rawCityNames.isNotEmpty)
        ? rawCityNames
        : codes.map((c) => turkeyCities[c]).whereType<String>().toList();

    final rawEdus = (row['education_levels'] as List?) ?? [];
    final edus = rawEdus.isNotEmpty
        ? rawEdus.map((e) => EducationLevel.fromKey(e.toString())).toList()
        : [EducationLevel.fromKey(row['min_education'] as String?)];

    final rawKpssReqs = (row['kpss_requirements'] as Map?) ?? {};
    final kpssReqs = <String, double>{};
    double? alesScore;
    double? ydsScore;
    for (final entry in rawKpssReqs.entries) {
      final k = entry.key.toString();
      final val = (entry.value as num).toDouble();
      if (k == '_ales') {
        alesScore = val;
      } else if (k == '_yds') {
        ydsScore = val;
      } else {
        kpssReqs[k] = val;
      }
    }

    final rawPositions = (row['positions'] as List?) ?? [];
    Map<String, dynamic>? meta;
    final parsedPositions = <JobPosition>[];
    for (final item in rawPositions.whereType<Map<String, dynamic>>()) {
      if (item['_meta'] == true) {
        meta = item;
      } else {
        parsedPositions.add(JobPosition.fromJson(item));
      }
    }

    return JobListing(
      id: (row['id'] ?? row['external_key'] ?? '').toString(),
      title: (row['title'] as String?) ?? '',
      institutionName: (row['institution_name'] as String?) ?? 'Kamu Kurumu',
      institutionLogoUrl: row['institution_logo_url'] as String?,
      applicationUrl: row['application_url'] as String?,
      category: JobCategory.fromKey(row['category'] as String?),
      cityCodes: codes,
      cityNames: resolvedNames,
      isNationwide: (row['is_nationwide'] as bool?) ?? codes.isEmpty,
      quotaCount: (row['quota_count'] as int?) ?? 1,
      publishDate: DateTime.tryParse((row['publish_date'] as String?) ?? '') ?? DateTime.now(),
      applicationStart: row['application_start'] != null ? DateTime.tryParse(row['application_start'] as String) : null,
      applicationEnd: DateTime.tryParse((row['application_end'] as String?) ?? '') ?? DateTime.now().add(const Duration(days: 14)),
      minEducation: EducationLevel.fromKey(row['min_education'] as String?),
      educationLevels: edus,
      requiredDepartments: ((meta?['departments'] as List?) ?? []).map((e) => e.toString()).toList(),
      kpssRequired: (row['kpss_required'] as bool?) ?? true,
      kpssType: row['kpss_type'] as String?,
      minKpssScore: (row['min_kpss_score'] as num?)?.toDouble(),
      kpssRequirements: kpssReqs,
      minAlesScore: alesScore,
      minYdsScore: ydsScore,
      hasInterview: row['has_interview'] as bool?,
      minAge: row['min_age'] as int?,
      maxAge: row['max_age'] as int?,
      minHeightCm: row['min_height_cm'] as int?,
      requiredGender: row['required_gender'] != null ? CandidateGender.fromKey(row['required_gender'] as String) : null,
      requiredLicenses: List<String>.from((row['required_licenses'] as List?) ?? []),
      requiredCertificates: List<String>.from((row['required_certificates'] as List?) ?? []),
      requiresStudent: row['requires_student'] as bool?,
      minSgkDays: (row['min_sgk_days'] as int?) ?? 0,
      requiresDisabled: (row['requires_disabled'] as bool?) ?? false,
      requiresSecurityCard: (row['requires_security_card'] as bool?) ?? false,
      requiresResidence: (meta?['residence'] as bool?) ?? false,
      highlights: ((meta?['highlights'] as List?) ?? []).map((e) => e.toString()).toList(),
      aiVerified: (meta?['ai_verified'] as bool?) ?? false,
      positions: parsedPositions,
      officialSourceUrl: (row['official_source_url'] as String?) ?? 'https://kamuilan.sbb.gov.tr/',
      sourceName: (row['source_name'] as String?) ?? 'SBB Kamu İlan',
      summaryNotes: row['summary_notes'] as String?,
    );
  }
}
