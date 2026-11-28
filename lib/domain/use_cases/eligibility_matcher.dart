import '../models/job_listing.dart';
import '../models/user_profile.dart';

enum MatchStatus { eligible, oneMissing, ineligible }

class MatchResult {
  const MatchResult({
    required this.job,
    required this.status,
    required this.missingReasons,
    this.unlockableCertificate,
    this.matchingPositions = const [],
  });

  final JobListing job;
  final MatchStatus status;
  final List<String> missingReasons;
  final String? unlockableCertificate;
  final List<JobPosition> matchingPositions;
}

/// Bölüm, alt kadro, KPSS, ALES, YDS, yaş, boy, askerlik ve ikamet kontrolü yapan sıkı eşleştirme motoru.
class EligibilityMatcher {
  const EligibilityMatcher._();

  static String _normTr(String s) =>
      s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase().trim();

  static bool _hasCertificate(List<String> userCerts, String requiredCert) {
    final reqLower = _normTr(requiredCert);
    return userCerts.any((c) {
      final cLow = _normTr(c);
      return cLow == reqLower || cLow.contains(reqLower) || reqLower.contains(cLow);
    });
  }

  static bool _matchesDepartment(String userDept, List<String> requiredDepts) {
    if (requiredDepts.isEmpty) return true;
    final u = _normTr(userDept);
    if (u.isEmpty || u.contains('genel') || u.contains('şartsız')) return false;
    return requiredDepts.any((req) {
      final r = _normTr(req);
      return r.contains(u) || u.contains(r) || r.split('/').any((part) => u.contains(part.trim()));
    });
  }

  static MatchResult evaluate(UserProfile profile, JobListing job) {
    final reasons = <String>[];
    String? unlockableCert;

    // 1. Alt kadrolarda kendi eğitim/KPSS kuralı varsa pozisyon bazlı kontrol et
    final structuredPos = job.positions.where((p) => p.education != null || p.kpssType != null).toList();
    final matchingPos = <JobPosition>[];
    if (structuredPos.isNotEmpty) {
      for (final pos in structuredPos) {
        final eduOk = pos.education == null || profile.hasEducationOrAbove(pos.education!);
        final kpssOk = pos.kpssType == null ||
            ((profile.kpssScores[pos.kpssType!] ?? -1) >= (pos.minKpss ?? 0));
        final deptOk = _matchesDepartment(profile.department, pos.departments);
        if (eduOk && kpssOk && deptOk) matchingPos.add(pos);
      }
      if (matchingPos.isEmpty) {
        if (!profile.matchesAnyEducation(job.educationLevels)) {
          reasons.add('Eğitim: ${job.educationLevels.map((e) => e.label).join(' / ')}');
        } else {
          reasons.add('Alt kadro puan/bölüm şartı sağlamıyor');
        }
      }
    } else {
      if (!profile.matchesAnyEducation(job.educationLevels)) {
        reasons.add('Eğitim: ${job.educationLevels.map((e) => e.label).join(' / ')}');
      }
      if (job.kpssRequired) {
        if (job.kpssRequirements.isNotEmpty) {
          final passedAny = job.kpssRequirements.entries.any((req) {
            final score = profile.kpssScores[req.key];
            return score != null && score >= req.value;
          });
          if (!passedAny) reasons.add('KPSS: ${job.kpssSummaryLabel}');
        } else if (job.kpssType != null && job.minKpssScore != null) {
          final userScore = profile.kpssScores[job.kpssType!];
          if (userScore == null || userScore < job.minKpssScore!) {
            reasons.add('KPSS ${job.kpssType} ${job.minKpssScore!.toStringAsFixed(0)}+');
          }
        } else {
          reasons.add('KPSS puan türü ilandan kontrol edilmeli');
        }
      }
      if (job.requiredDepartments.isNotEmpty && !_matchesDepartment(profile.department, job.requiredDepartments)) {
        reasons.add('Bölüm: ${job.requiredDepartments.take(2).join(' / ')}');
      }
    }

    if (job.minAlesScore != null && (profile.alesScore == null || profile.alesScore! < job.minAlesScore!)) {
      reasons.add('ALES: En az ${job.minAlesScore!.toStringAsFixed(0)}');
    }
    if (job.minYdsScore != null && (profile.ydsScore == null || profile.ydsScore! < job.minYdsScore!)) {
      reasons.add('YDS/Dil: En az ${job.minYdsScore!.toStringAsFixed(0)}');
    }

    final age = profile.age;
    if (job.minAge != null && (age == null || age < job.minAge!)) {
      reasons.add('Min yaş: ${job.minAge}');
    }
    if (job.maxAge != null && (age == null || age > job.maxAge!)) {
      reasons.add('Maks yaş: ${job.maxAge}');
    }
    if (job.minHeightCm != null && (profile.heightCm == null || profile.heightCm! < job.minHeightCm!)) {
      reasons.add('Boy: En az ${job.minHeightCm} cm');
    }
    if (job.requiredGender != null && profile.gender != job.requiredGender) {
      reasons.add('Cinsiyet: ${job.requiredGender!.label}');
    }
    if (job.requiresResidence && !job.isNationwide && job.cityCodes.isNotEmpty &&
        (profile.cityCode == null || !job.cityCodes.contains(profile.cityCode))) {
      reasons.add('İkamet: ${job.locationLabel}');
    }
    if (job.requiresMilitary && profile.gender == CandidateGender.erkek && !profile.militaryDone) {
      reasons.add('Askerlik: Tamamlanmış/Muaf');
    }

    for (final lic in job.requiredLicenses) {
      if (!profile.driverLicenses.contains(lic)) reasons.add('Ehliyet: $lic sınıfı');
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
      matchingPositions: matchingPos,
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
