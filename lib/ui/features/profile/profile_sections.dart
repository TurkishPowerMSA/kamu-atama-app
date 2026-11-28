import 'package:material_ui/material_ui.dart';
import '../../../core/constants/turkey_cities.dart';
import '../../../domain/models/user_profile.dart';

const List<String> commonDepartmentTags = [
  'Genel / Bölüm Şartsız',
  'Hukuk',
  'İİBF / İktisat / Maliye',
  'Bilgisayar / Bilişim / Yazılım',
  'Mühendislik',
  'Sağlık / Hemşirelik',
  'Eğitim / Öğretmenlik',
  'Teknik / Elektrik / Makine',
];

/// Profil ekranının 4 form bölümünü hem mobil sihirbazda hem web grid kartlarında paylaşır.
class ProfileStep1Personal extends StatelessWidget {
  const ProfileStep1Personal({
    super.key,
    required this.nickCtrl,
    required this.ageCtrl,
    required this.heightCtrl,
    required this.weightCtrl,
    required this.gender,
    required this.cityCode,
    required this.onGenderChanged,
    required this.onCityChanged,
  });

  final TextEditingController nickCtrl;
  final TextEditingController ageCtrl;
  final TextEditingController heightCtrl;
  final TextEditingController weightCtrl;
  final CandidateGender gender;
  final int? cityCode;
  final ValueChanged<CandidateGender> onGenderChanged;
  final ValueChanged<int?> onCityChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('1. Kişisel Bilgiler', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 12),
        TextField(
          controller: nickCtrl,
          decoration: const InputDecoration(labelText: 'Takma Ad', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: ageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Yaş', border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: heightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Boy (cm)', border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: weightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Kilo (kg)', border: OutlineInputBorder()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<CandidateGender>(
          initialValue: gender,
          decoration: const InputDecoration(labelText: 'Cinsiyet', border: OutlineInputBorder()),
          items: CandidateGender.values
              .map((g) => DropdownMenuItem(value: g, child: Text(g.label)))
              .toList(),
          onChanged: (g) {
            if (g != null) onGenderChanged(g);
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int?>(
          initialValue: cityCode,
          decoration: const InputDecoration(labelText: 'Yaşadığın İl', border: OutlineInputBorder()),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Seçiniz')),
            ...turkeyCities.entries.map(
              (e) => DropdownMenuItem<int?>(value: e.key, child: Text('${e.key} - ${e.value}')),
            ),
          ],
          onChanged: onCityChanged,
        ),
      ],
    );
  }
}

class ProfileStep2Education extends StatelessWidget {
  const ProfileStep2Education({
    super.key,
    required this.educationLevels,
    required this.deptCtrl,
    required this.hasKpssScore,
    required this.selectedKpssType,
    required this.kpssScoreCtrl,
    required this.alesCtrl,
    required this.ydsCtrl,
    required this.onToggleEducation,
    required this.onDepartmentPicked,
    required this.onHasKpssChanged,
    required this.onKpssTypeChanged,
  });

  final List<EducationLevel> educationLevels;
  final TextEditingController deptCtrl;
  final bool hasKpssScore;
  final String selectedKpssType;
  final TextEditingController kpssScoreCtrl;
  final TextEditingController alesCtrl;
  final TextEditingController ydsCtrl;
  final ValueChanged<EducationLevel> onToggleEducation;
  final ValueChanged<String> onDepartmentPicked;
  final ValueChanged<bool> onHasKpssChanged;
  final ValueChanged<String> onKpssTypeChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('2. Eğitim, Bölüm ve Puanlar', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: EducationLevel.values.map((lvl) {
            return FilterChip(
              label: Text(lvl.label),
              selected: educationLevels.contains(lvl),
              onSelected: (_) => onToggleEducation(lvl),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: deptCtrl,
          decoration: const InputDecoration(
            labelText: 'Mezuniyet Bölümü / Alanı',
            hintText: 'Örn: Bilgisayar, Hukuk veya Genel',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: commonDepartmentTags.map((tag) {
            return ActionChip(
              label: Text(tag, style: const TextStyle(fontSize: 11)),
              onPressed: () => onDepartmentPicked(tag),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('KPSS Puanım Var'),
          value: hasKpssScore,
          onChanged: onHasKpssChanged,
        ),
        if (hasKpssScore) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: selectedKpssType,
                  decoration: const InputDecoration(labelText: 'KPSS Türü', border: OutlineInputBorder()),
                  items: const ['P94', 'P93', 'P3', 'P48', 'P40', 'P10', 'P121']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) onKpssTypeChanged(v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: kpssScoreCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'KPSS Puanı', border: OutlineInputBorder()),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: alesCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'ALES (isteğe bağlı)', border: OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: ydsCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'YDS/YÖKDİL', border: OutlineInputBorder()),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ProfileStep3Special extends StatelessWidget {
  const ProfileStep3Special({
    super.key,
    required this.draft,
    required this.sgkCtrl,
    required this.onToggleLicense,
    required this.onDraftChanged,
  });

  final UserProfile draft;
  final TextEditingController sgkCtrl;
  final ValueChanged<String> onToggleLicense;
  final ValueChanged<UserProfile> onDraftChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('3. Ehliyet ve Özel Durumlar', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: driverLicenseClasses.map((lic) {
            return FilterChip(
              label: Text(lic),
              selected: draft.driverLicenses.contains(lic),
              onSelected: (_) => onToggleLicense(lic),
            );
          }).toList(),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Askerlik Tamamlandı / Muaf'),
          value: draft.militaryDone,
          onChanged: (v) => onDraftChanged(draft.copyWith(militaryDone: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Engelli Durumu (EKPSS)'),
          value: draft.isDisabled,
          onChanged: (v) => onDraftChanged(draft.copyWith(isDisabled: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Özel Güvenlik Kimlik Kartı'),
          value: draft.hasSecurityCard,
          onChanged: (v) => onDraftChanged(draft.copyWith(hasSecurityCard: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Aktif Öğrencilik Durumu'),
          value: draft.isActiveStudent,
          onChanged: (v) => onDraftChanged(draft.copyWith(isActiveStudent: v)),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: sgkCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'SGK Prim / Deneyim Günü (isteğe bağlı)',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }
}

class ProfileStep4Certificates extends StatelessWidget {
  const ProfileStep4Certificates({
    super.key,
    required this.selectedCertificates,
    required this.onToggleCertificate,
  });

  final List<String> selectedCertificates;
  final ValueChanged<String> onToggleCertificate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('4. Sertifika ve Belgeler', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: commonCertificates.map((cert) {
            return FilterChip(
              label: Text(cert),
              selected: selectedCertificates.contains(cert),
              onSelected: (_) => onToggleCertificate(cert),
            );
          }).toList(),
        ),
      ],
    );
  }
}
