import 'package:flutter/foundation.dart';

/// Eğitim düzeyleri sıralı seviye değeriyle (eşleştirme kıyaslaması için).
enum EducationLevel {
  ilkokul('İlkokul / Ortaokul', 1),
  lise('Lise (Ortaöğretim)', 2),
  onlisans('Ön Lisans', 3),
  lisans('Lisans', 4),
  yuksekLisans('Yüksek Lisans', 5),
  doktora('Doktora', 6);

  const EducationLevel(this.label, this.rank);
  final String label;
  final int rank;

  static EducationLevel fromKey(String? key) {
    return EducationLevel.values.firstWhere(
      (e) => e.name == key || (key == 'yuksek_lisans' && e == EducationLevel.yuksekLisans),
      orElse: () => EducationLevel.lise,
    );
  }

  String get dbKey => this == EducationLevel.yuksekLisans ? 'yuksek_lisans' : name;
}

/// Cinsiyet seçenekleri.
enum CandidateGender {
  erkek('Erkek'),
  kadin('Kadın'),
  belirtilmedi('Belirtmek istemiyorum');

  const CandidateGender(this.label);
  final String label;

  static CandidateGender fromKey(String? key) {
    return CandidateGender.values.firstWhere(
      (e) => e.name == key,
      orElse: () => CandidateGender.belirtilmedi,
    );
  }
}

/// Aday profil modeli (Web + Android + iOS tek kimlik uyumlu).
@immutable
class UserProfile {
  const UserProfile({
    this.nickname = 'Aday',
    this.birthDate,
    this.manualAge,
    this.heightCm,
    this.weightKg,
    this.gender = CandidateGender.belirtilmedi,
    this.cityCode,
    this.cityName,
    this.educationLevels = const [EducationLevel.lise],
    this.department = 'Genel / Bölüm Şartsız',
    this.kpssScores = const {},
    this.alesScore,
    this.ydsScore,
    this.militaryDone = false,
    this.driverLicenses = const [],
    this.isDisabled = false,
    this.hasSecurityCard = false,
    this.isActiveStudent = false,
    this.sgkDays = 0,
    this.certificates = const [],
    this.onboardingDone = false,
  });

  final String nickname;
  final DateTime? birthDate;
  final int? manualAge;
  final int? heightCm;
  final int? weightKg;
  final CandidateGender gender;
  final int? cityCode;
  final String? cityName;
  final List<EducationLevel> educationLevels;
  final String department;
  final Map<String, double> kpssScores;
  final double? alesScore;
  final double? ydsScore;
  final bool militaryDone;
  final List<String> driverLicenses;
  final bool isDisabled;
  final bool hasSecurityCard;
  final bool isActiveStudent;
  final int sgkDays;
  final List<String> certificates;
  final bool onboardingDone;

  int? get age {
    if (birthDate != null) {
      final now = DateTime.now();
      var years = now.year - birthDate!.year;
      if (now.month < birthDate!.month ||
          (now.month == birthDate!.month && now.day < birthDate!.day)) {
        years--;
      }
      return years;
    }
    return manualAge;
  }

  EducationLevel get highestEducation {
    if (educationLevels.isEmpty) return EducationLevel.lise;
    return educationLevels.reduce((a, b) => a.rank >= b.rank ? a : b);
  }

  bool hasEducationOrAbove(EducationLevel required) {
    return educationLevels.any((lvl) => lvl.rank >= required.rank);
  }

  bool matchesAnyEducation(List<EducationLevel> accepted) {
    if (accepted.isEmpty) return true;
    return accepted.any(hasEducationOrAbove);
  }

  UserProfile copyWith({
    String? nickname,
    DateTime? birthDate,
    int? manualAge,
    int? heightCm,
    int? weightKg,
    CandidateGender? gender,
    int? cityCode,
    String? cityName,
    List<EducationLevel>? educationLevels,
    String? department,
    Map<String, double>? kpssScores,
    double? alesScore,
    double? ydsScore,
    bool? militaryDone,
    List<String>? driverLicenses,
    bool? isDisabled,
    bool? hasSecurityCard,
    bool? isActiveStudent,
    int? sgkDays,
    List<String>? certificates,
    bool? onboardingDone,
  }) {
    return UserProfile(
      nickname: nickname ?? this.nickname,
      birthDate: birthDate ?? this.birthDate,
      manualAge: manualAge ?? this.manualAge,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      gender: gender ?? this.gender,
      cityCode: cityCode ?? this.cityCode,
      cityName: cityName ?? this.cityName,
      educationLevels: educationLevels ?? this.educationLevels,
      department: department ?? this.department,
      kpssScores: kpssScores ?? this.kpssScores,
      alesScore: alesScore ?? this.alesScore,
      ydsScore: ydsScore ?? this.ydsScore,
      militaryDone: militaryDone ?? this.militaryDone,
      driverLicenses: driverLicenses ?? this.driverLicenses,
      isDisabled: isDisabled ?? this.isDisabled,
      hasSecurityCard: hasSecurityCard ?? this.hasSecurityCard,
      isActiveStudent: isActiveStudent ?? this.isActiveStudent,
      sgkDays: sgkDays ?? this.sgkDays,
      certificates: certificates ?? this.certificates,
      onboardingDone: onboardingDone ?? this.onboardingDone,
    );
  }

  Map<String, dynamic> toJson() => {
        'nickname': nickname,
        'birthDate': birthDate?.toIso8601String(),
        'manualAge': manualAge,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'gender': gender.name,
        'cityCode': cityCode,
        'cityName': cityName,
        'educationLevels': educationLevels.map((e) => e.name).toList(),
        'department': department,
        'kpssScores': kpssScores,
        'alesScore': alesScore,
        'ydsScore': ydsScore,
        'militaryDone': militaryDone,
        'driverLicenses': driverLicenses,
        'isDisabled': isDisabled,
        'hasSecurityCard': hasSecurityCard,
        'isActiveStudent': isActiveStudent,
        'sgkDays': sgkDays,
        'certificates': certificates,
        'onboardingDone': onboardingDone,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawEdus = (json['educationLevels'] as List?) ?? ['lise'];
    final rawScores = (json['kpssScores'] as Map?) ?? {};
    return UserProfile(
      nickname: (json['nickname'] as String?) ?? 'Aday',
      birthDate: json['birthDate'] != null ? DateTime.tryParse(json['birthDate'] as String) : null,
      manualAge: json['manualAge'] as int?,
      heightCm: json['heightCm'] as int?,
      weightKg: json['weightKg'] as int?,
      gender: CandidateGender.fromKey(json['gender'] as String?),
      cityCode: json['cityCode'] as int?,
      cityName: json['cityName'] as String?,
      educationLevels: rawEdus.map((e) => EducationLevel.fromKey(e.toString())).toList(),
      department: (json['department'] as String?) ?? 'Genel / Bölüm Şartsız',
      kpssScores: rawScores.map((k, v) => MapEntry(k.toString(), (v as num).toDouble())),
      alesScore: (json['alesScore'] as num?)?.toDouble(),
      ydsScore: (json['ydsScore'] as num?)?.toDouble(),
      militaryDone: (json['militaryDone'] as bool?) ?? false,
      driverLicenses: List<String>.from((json['driverLicenses'] as List?) ?? []),
      isDisabled: (json['isDisabled'] as bool?) ?? false,
      hasSecurityCard: (json['hasSecurityCard'] as bool?) ?? false,
      isActiveStudent: (json['isActiveStudent'] as bool?) ?? false,
      sgkDays: (json['sgkDays'] as int?) ?? 0,
      certificates: List<String>.from((json['certificates'] as List?) ?? []),
      onboardingDone: (json['onboardingDone'] as bool?) ?? false,
    );
  }
}
