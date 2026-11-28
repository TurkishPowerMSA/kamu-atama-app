import 'package:flutter_test/flutter_test.dart';
import 'package:kamu_atama_app/domain/models/job_listing.dart';
import 'package:kamu_atama_app/domain/models/user_profile.dart';
import 'package:kamu_atama_app/domain/use_cases/eligibility_matcher.dart';

void main() {
  group('EligibilityMatcher', () {
    final sampleJob = JobListing(
      id: '1',
      title: 'Şoför Alımı',
      institutionName: 'Gelir İdaresi',
      category: JobCategory.sozlesmeli4b,
      quotaCount: 5,
      publishDate: DateTime(2026, 11, 27),
      applicationEnd: DateTime(2026, 12, 10),
      officialSourceUrl: 'https://kamuilan.sbb.gov.tr/',
      minEducation: EducationLevel.lise,
      educationLevels: const [EducationLevel.lise, EducationLevel.onlisans],
      kpssRequired: true,
      kpssRequirements: const {'P94': 70, 'P93': 70},
      hasInterview: false,
      minHeightCm: 170,
      requiredLicenses: const ['B'],
      requiredCertificates: const ['SRC-2'],
    );

    test('returns eligible when all criteria match including multi-KPSS', () {
      const profile = UserProfile(
        heightCm: 176,
        educationLevels: [EducationLevel.onlisans],
        kpssScores: {'P93': 74.5},
        driverLicenses: ['B'],
        certificates: ['Yurtiçi Yolcu Taşıma (SRC-2)'],
      );

      final result = EligibilityMatcher.evaluate(profile, sampleJob);
      expect(result.status, MatchStatus.eligible);
      expect(result.missingReasons, isEmpty);
    });

    test('returns oneMissing and unlockable certificate when only cert missing', () {
      const profile = UserProfile(
        heightCm: 176,
        educationLevels: [EducationLevel.onlisans],
        kpssScores: {'P94': 75.0},
        driverLicenses: ['B'],
        certificates: [],
      );

      final result = EligibilityMatcher.evaluate(profile, sampleJob);
      expect(result.status, MatchStatus.oneMissing);
      expect(result.unlockableCertificate, 'SRC-2');

      final opps = EligibilityMatcher.certificateOpportunities([result]);
      expect(opps['SRC-2'], 1);
    });

    test('matches KPSS-free job without KPSS score', () {
      final kpssFreeJob = JobListing(
        id: '2',
        title: 'Sürekli İşçi',
        institutionName: 'Üniversite',
        category: JobCategory.isciIskur,
        quotaCount: 7,
        publishDate: DateTime(2026, 11, 27),
        applicationEnd: DateTime(2026, 12, 10),
        officialSourceUrl: 'https://kamuilan.sbb.gov.tr/',
        kpssRequired: false,
        hasInterview: true,
      );
      const profile = UserProfile(educationLevels: [EducationLevel.lise]);
      final result = EligibilityMatcher.evaluate(profile, kpssFreeJob);
      expect(result.status, MatchStatus.eligible);
    });

    test('returns ineligible when multiple criteria fail', () {
      const profile = UserProfile(
        heightCm: 162,
        educationLevels: [EducationLevel.ilkokul],
        kpssScores: {},
      );

      final result = EligibilityMatcher.evaluate(profile, sampleJob);
      expect(result.status, MatchStatus.ineligible);
      expect(result.missingReasons.length, greaterThan(1));
    });

    test('blocks lise P94 user from inspector/department/missing-kpss-type jobs', () {
      final inspectorJob = JobListing(
        id: '3',
        title: '5 Müfettiş Yardımcısı Alacak',
        institutionName: 'Belediye',
        category: JobCategory.memur4a,
        quotaCount: 5,
        publishDate: DateTime(2026, 11, 28),
        applicationEnd: DateTime(2026, 12, 15),
        officialSourceUrl: 'https://kamuilan.sbb.gov.tr/',
        educationLevels: const [EducationLevel.lisans],
        requiredDepartments: const ['Hukuk', 'İİBF'],
        kpssRequired: true,
        kpssRequirements: const {},
        minYdsScore: 70,
      );
      const liseProfile = UserProfile(
        educationLevels: [EducationLevel.lise],
        kpssScores: {'P94': 87.737},
        department: 'Genel / Bölüm Şartsız',
      );
      final res = EligibilityMatcher.evaluate(liseProfile, inspectorJob);
      expect(res.status, MatchStatus.ineligible);
      expect(res.missingReasons.length, greaterThanOrEqualTo(3));
    });

    test('matches structured sub-position when at least one sub-position fits', () {
      final multiPosJob = JobListing(
        id: '4',
        title: 'Karma Personel Alımı',
        institutionName: 'Üniversite',
        category: JobCategory.sozlesmeli4b,
        quotaCount: 10,
        publishDate: DateTime(2026, 11, 28),
        applicationEnd: DateTime(2026, 12, 15),
        officialSourceUrl: 'https://kamuilan.sbb.gov.tr/',
        educationLevels: const [EducationLevel.lise, EducationLevel.lisans],
        kpssRequired: true,
        positions: const [
          JobPosition(title: 'Mühendis', summary: 'Mühendis · Lisans', quota: 5, education: EducationLevel.lisans, kpssType: 'P3', minKpss: 70),
          JobPosition(title: 'Destek Personeli', summary: 'Destek · Lise · P94', quota: 5, education: EducationLevel.lise, kpssType: 'P94', minKpss: 65),
        ],
      );
      const liseProfile = UserProfile(
        educationLevels: [EducationLevel.lise],
        kpssScores: {'P94': 80.0},
      );
      final res = EligibilityMatcher.evaluate(liseProfile, multiPosJob);
      expect(res.status, MatchStatus.eligible);
      expect(res.matchingPositions.length, 1);
      expect(res.matchingPositions.first.title, 'Destek Personeli');
    });

    test('falls back to overall job pool when partial sub-positions cover less than half of quota', () {
      final partialIcisleri = JobListing(
        id: '5',
        title: '1170 Sözleşmeli Personel Alacak',
        institutionName: 'İçişleri Bakanlığı',
        category: JobCategory.sozlesmeli4b,
        quotaCount: 1170,
        publishDate: DateTime(2026, 11, 28),
        applicationEnd: DateTime(2026, 12, 15),
        officialSourceUrl: 'https://kamuilan.sbb.gov.tr/',
        educationLevels: const [EducationLevel.lise, EducationLevel.onlisans, EducationLevel.lisans],
        kpssRequired: true,
        kpssRequirements: const {'P94': 60, 'P93': 60, 'P3': 60},
        positions: const [
          JobPosition(title: 'Arşiv Uzmanı', summary: 'Arşiv · lisans', quota: 1, education: EducationLevel.lisans, kpssType: 'P3', minKpss: 60),
        ],
      );
      const liseProfile = UserProfile(
        educationLevels: [EducationLevel.lise],
        kpssScores: {'P94': 87.7},
      );
      final res = EligibilityMatcher.evaluate(liseProfile, partialIcisleri);
      expect(res.status, MatchStatus.eligible);
    });
  });
}
