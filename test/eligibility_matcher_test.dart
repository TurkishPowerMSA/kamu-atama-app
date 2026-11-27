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
      officialSourceUrl: 'https://www.gib.gov.tr/',
      minEducation: EducationLevel.lise,
      kpssType: 'P94',
      minKpssScore: 70,
      minHeightCm: 170,
      requiredLicenses: const ['B'],
      requiredCertificates: const ['SRC-2'],
    );

    test('returns eligible when all criteria match', () {
      const profile = UserProfile(
        heightCm: 176,
        educationLevels: [EducationLevel.lise],
        kpssScores: {'P94': 78.5},
        driverLicenses: ['B'],
        certificates: ['SRC-2'],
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
  });
}
