import '../models/job_listing.dart';
import '../models/user_profile.dart';

enum MatchStatus { eligible, oneMissing, ineligible }

class MatchResult {
  const MatchResult({
    required this.job,
    required this.status,
    required this.missingReasons,
    this.unlockableCertificate,
  });

  final JobListing job;
  final MatchStatus status;
  final List<String> missingReasons;
  final String? unlockableCertificate;
}

/// Aday profilini ilan şartlarıyla karşılaştıran saf Dart eşleştirme motoru.
class EligibilityMatcher {
  const EligibilityMatcher._();

  static bool _hasCertificate(List<String> userCerts, String requiredCert) {
    final reqLower = requiredCert.toLowerCase();
    return userCerts.any((c) {
      final cLow = c.toLowerCase();
      return cLow == reqLower || cLow.contains(reqLower) || reqLower.contains(cLow);
    });
  }

  static MatchResult evaluate(UserProfile profile, JobListing job) {
    final reasons = <String>[];
    String? unlockableCert;

    if (!profile.matchesAnyEducation(job.educationLevels)) {
      final acceptedLabels = job.educationLevels.map((e) => e.label).join(' / ');
      reasons.add('Eğitim: $acceptedLabels');
    }

    if (job.kpssRequired) {
      if (job.kpssRequirements.isNotEmpty) {
        final passedAny = job.kpssRequirements.entries.any((req) {
          final score = profile.kpssScores[req.key];
          return score != null && score >= req.value;
        });
        if (!passedAny) {
          reasons.add('KPSS: ${job.kpssSummaryLabel}');
        }
      } else if (job.kpssType != null && job.minKpssScore != null) {
        final userScore = profile.kpssScores[job.kpssType!];
        if (userScore == null || userScore < job.minKpssScore!) {
          reasons.add('KPSS ${job.kpssType} ${job.minKpssScore!.toStringAsFixed(0)}+');
        }
      }
    }

    final age = profile.age;
    if (job.minAge != null && (age == null || age < job.minAge!)) {
      reasons.add('Min yaş: ${job.minAge}');
    }
    if (job.maxAge != null && (age == null || age > job.maxAge!)) {
      reasons.add('Maks yaş: ${job.maxAge}');
    }

    if (job.minHeightCm != null &&
        (profile.heightCm == null || profile.heightCm! < job.minHeightCm!)) {
      reasons.add('Boy: En az ${job.minHeightCm} cm');
    }

    if (job.requiredGender != null && profile.gender != job.requiredGender) {
      reasons.add('Cinsiyet: ${job.requiredGender!.label}');
    }

    for (final lic in job.requiredLicenses) {
      if (!profile.driverLicenses.contains(lic)) {
        reasons.add('Ehliyet: $lic sınıfı');
      }
    }

    for (final cert in job.requiredCertificates) {
      if (!_hasCertificate(profile.certificates, cert)) {
        reasons.add('Belge: $cert');
        unlockableCert ??= cert;
      }
    }

    if (job.requiresStudent == true && !profile.isActiveStudent) {
      reasons.add('Aktif öğrencilik gerekli');
    }
    if (job.minSgkDays > 0 && profile.sgkDays < job.minSgkDays) {
      reasons.add('SGK: En az ${job.minSgkDays} gün');
    }
    if (job.requiresDisabled && !profile.isDisabled) {
      reasons.add('Engelli / EKPSS şartı');
    }
    if (job.requiresSecurityCard && !profile.hasSecurityCard) {
      reasons.add('Özel Güvenlik Kimlik Kartı');
    }

    final status = reasons.isEmpty
        ? MatchStatus.eligible
        : (reasons.length == 1 ? MatchStatus.oneMissing : MatchStatus.ineligible);

    return MatchResult(
      job: job,
      status: status,
      missingReasons: reasons,
      unlockableCertificate: reasons.length == 1 ? unlockableCert : null,
    );
  }

  /// "Belgen olsa +X ilan" öneri özetini çıkarır.
  static Map<String, int> certificateOpportunities(List<MatchResult> results) {
    final counts = <String, int>{};
    for (final r in results) {
      final cert = r.unlockableCertificate;
      if (r.status == MatchStatus.oneMissing && cert != null) {
        counts[cert] = (counts[cert] ?? 0) + 1;
      }
    }
    return counts;
  }
}
