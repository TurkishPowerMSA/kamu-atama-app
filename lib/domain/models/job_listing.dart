import 'package:flutter/foundation.dart';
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

/// Kamu personel alım ilanı modeli.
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
    this.cityCodes = const [],
    this.cityNames = const [],
    this.isNationwide = false,
    this.applicationStart,
    this.minEducation = EducationLevel.lise,
    this.kpssType,
    this.minKpssScore,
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
    this.sourceName = 'Resmî Gazete',
    this.summaryNotes,
  });

  final String id;
  final String title;
  final String institutionName;
  final JobCategory category;
  final List<int> cityCodes;
  final List<String> cityNames;
  final bool isNationwide;
  final int quotaCount;
  final DateTime publishDate;
  final DateTime? applicationStart;
  final DateTime applicationEnd;
  final EducationLevel minEducation;
  final String? kpssType;
  final double? minKpssScore;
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
  final String officialSourceUrl;
  final String sourceName;
  final String? summaryNotes;

  String get locationLabel {
    if (isNationwide || cityNames.isEmpty) return 'Türkiye Geneli';
    if (cityNames.length == 1) return cityNames.first;
    return '${cityNames.first} +${cityNames.length - 1} il';
  }

  int daysLeft([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final end = DateTime(applicationEnd.year, applicationEnd.month, applicationEnd.day);
    return end.difference(today).inDays;
  }

  factory JobListing.fromSupabase(Map<String, dynamic> row) {
    return JobListing(
      id: row['id'].toString(),
      title: (row['title'] as String?) ?? '',
      institutionName: (row['institution_name'] as String?) ?? 'Kamu Kurumu',
      category: JobCategory.fromKey(row['category'] as String?),
      cityCodes: List<int>.from((row['city_codes'] as List?) ?? []),
      isNationwide: (row['is_nationwide'] as bool?) ?? false,
      quotaCount: (row['quota_count'] as int?) ?? 1,
      publishDate: DateTime.parse(row['publish_date'] as String),
      applicationStart: row['application_start'] != null
          ? DateTime.tryParse(row['application_start'] as String)
          : null,
      applicationEnd: DateTime.parse(row['application_end'] as String),
      minEducation: EducationLevel.fromKey(row['min_education'] as String?),
      kpssType: row['kpss_type'] as String?,
      minKpssScore: (row['min_kpss_score'] as num?)?.toDouble(),
      minAge: row['min_age'] as int?,
      maxAge: row['max_age'] as int?,
      minHeightCm: row['min_height_cm'] as int?,
      requiredGender: row['required_gender'] != null
          ? CandidateGender.fromKey(row['required_gender'] as String?)
          : null,
      requiredLicenses: List<String>.from((row['required_licenses'] as List?) ?? []),
      requiredCertificates:
          List<String>.from((row['required_certificates'] as List?) ?? []),
      requiresStudent: row['requires_student'] as bool?,
      minSgkDays: (row['min_sgk_days'] as int?) ?? 0,
      requiresDisabled: (row['requires_disabled'] as bool?) ?? false,
      requiresSecurityCard: (row['requires_security_card'] as bool?) ?? false,
      officialSourceUrl: (row['official_source_url'] as String?) ?? '',
      sourceName: (row['source_name'] as String?) ?? 'Resmî Gazete',
      summaryNotes: row['summary_notes'] as String?,
    );
  }
}
