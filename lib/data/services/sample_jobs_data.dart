import '../../domain/models/job_listing.dart';
import '../../domain/models/user_profile.dart';

/// Snapshot yüklenemediğinde kullanılacak yedek örnek kamu ilanları.
List<JobListing> buildSampleJobs([DateTime? ref]) {
  final now = ref ?? DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  return [
    JobListing(
      id: 'sample-1',
      title: 'İnfaz ve Koruma Memuru',
      institutionName: 'Adli Tıp / Adalet Bakanlığı',
      category: JobCategory.sozlesmeli4b,
      isNationwide: true,
      quotaCount: 181,
      publishDate: today.subtract(const Duration(days: 2)),
      applicationStart: today.add(const Duration(days: 2)),
      applicationEnd: today.add(const Duration(days: 9)),
      minEducation: EducationLevel.lise,
      educationLevels: const [EducationLevel.lise],
      kpssType: 'P94',
      minKpssScore: 70,
      kpssRequirements: const {'P94': 70},
      hasInterview: true,
      minAge: 18,
      maxAge: 30,
      minHeightCm: 170,
      officialSourceUrl: 'https://kamuilan.sbb.gov.tr/',
      summaryNotes: 'KPSS P94 en az 70 puan, 18-30 yaş ve boy şartı aranır.',
    ),
    JobListing(
      id: 'sample-2',
      title: '5 Sözleşmeli Destek Personeli (Şoför)',
      institutionName: 'Avrupa Birliği Başkanlığı',
      category: JobCategory.sozlesmeli4b,
      cityCodes: const [6],
      cityNames: const ['Ankara'],
      quotaCount: 5,
      publishDate: today,
      applicationEnd: today.add(const Duration(days: 14)),
      minEducation: EducationLevel.lise,
      educationLevels: const [EducationLevel.lise, EducationLevel.onlisans],
      kpssType: 'P94',
      minKpssScore: 70,
      kpssRequirements: const {'P94': 70, 'P93': 70},
      hasInterview: false,
      requiredLicenses: const ['B'],
      officialSourceUrl: 'https://kamuilan.sbb.gov.tr/',
      summaryNotes: 'Sözlü sınav yapılmaksızın KPSS puan üstünlüğü ile alım.',
    ),
  ];
}
