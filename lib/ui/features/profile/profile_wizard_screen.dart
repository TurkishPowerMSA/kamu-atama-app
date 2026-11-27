import 'package:material_ui/material_ui.dart';
import '../../../core/constants/turkey_cities.dart';
import '../../../domain/models/user_profile.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';

/// 4 adımlı aday profil sihirbazı (alta sabit eylem çubuğuyla).
class ProfileWizardScreen extends StatefulWidget {
  const ProfileWizardScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<ProfileWizardScreen> createState() => _ProfileWizardScreenState();
}

class _ProfileWizardScreenState extends State<ProfileWizardScreen> {
  int _step = 0;
  late TextEditingController _nickCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _kpssScoreCtrl;
  late TextEditingController _sgkCtrl;
  String _selectedKpssType = 'P94';
  bool _hasKpssScore = false;
  late UserProfile _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.controller.profile;
    _nickCtrl = TextEditingController(text: _draft.nickname);
    _ageCtrl = TextEditingController(text: _draft.age?.toString() ?? '');
    _heightCtrl = TextEditingController(text: _draft.heightCm?.toString() ?? '');
    _weightCtrl = TextEditingController(text: _draft.weightKg?.toString() ?? '');
    _sgkCtrl = TextEditingController(
      text: _draft.sgkDays > 0 ? _draft.sgkDays.toString() : '',
    );
    if (_draft.kpssScores.isNotEmpty) {
      _hasKpssScore = true;
      _selectedKpssType = _draft.kpssScores.keys.first;
      _kpssScoreCtrl = TextEditingController(
        text: _draft.kpssScores[_selectedKpssType]!.toString(),
      );
    } else {
      _kpssScoreCtrl = TextEditingController();
    }
  }

  @override
  void dispose() {
    _nickCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _kpssScoreCtrl.dispose();
    _sgkCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveCurrent({bool showToast = true}) async {
    final score = double.tryParse(_kpssScoreCtrl.text.replaceAll(',', '.'));
    final nextScores = (_hasKpssScore && score != null)
        ? {_selectedKpssType: score}
        : <String, double>{};

    final updated = _draft.copyWith(
      nickname: _nickCtrl.text.trim().isEmpty ? 'Aday' : _nickCtrl.text.trim(),
      manualAge: int.tryParse(_ageCtrl.text.trim()),
      heightCm: int.tryParse(_heightCtrl.text.trim()),
      weightKg: int.tryParse(_weightCtrl.text.trim()),
      sgkDays: int.tryParse(_sgkCtrl.text.trim()) ?? 0,
      kpssScores: nextScores,
    );
    _draft = updated;
    await widget.controller.updateProfile(updated);

    if (showToast && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil kaydedildi ve ilanlar güncellendi')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sem = context.sem;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Aday Profilim (${_step + 1} / 4)',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      TextButton(
                        onPressed: () => _saveCurrent(),
                        child: const Text('Kaydet'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: (_step + 1) / 4, minHeight: 6),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: ListView(
                  key: ValueKey(_step),
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_step == 0) _buildStep1(),
                    if (_step == 1) _buildStep2(),
                    if (_step == 2) _buildStep3(),
                    if (_step == 3) _buildStep4(),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: sem.cardBorder)),
              ),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: const Text('Geri'),
                      ),
                    ),
                  if (_step > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () async {
                        await _saveCurrent(showToast: _step == 3);
                        if (_step < 3) {
                          setState(() => _step++);
                        } else {
                          widget.controller.setTab(1);
                        }
                      },
                      child: Text(
                        _step < 3 ? 'Kaydet ve Devam Et' : 'Kaydet ve İlanları Gör',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('1. Kişisel Bilgiler', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        TextField(
          controller: _nickCtrl,
          decoration: const InputDecoration(
            labelText: 'Takma Ad',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Yaş',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _heightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Boy (cm)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _weightCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Kilo (kg)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<CandidateGender>(
          initialValue: _draft.gender,
          decoration: const InputDecoration(
            labelText: 'Cinsiyet',
            border: OutlineInputBorder(),
          ),
          items: CandidateGender.values
              .map((g) => DropdownMenuItem(value: g, child: Text(g.label)))
              .toList(),
          onChanged: (g) {
            if (g != null) setState(() => _draft = _draft.copyWith(gender: g));
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int?>(
          initialValue: _draft.cityCode,
          decoration: const InputDecoration(
            labelText: 'Yaşadığın İl',
            border: OutlineInputBorder(),
          ),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Seçiniz')),
            ...turkeyCities.entries.map(
              (e) => DropdownMenuItem<int?>(
                value: e.key,
                child: Text('${e.key} - ${e.value}'),
              ),
            ),
          ],
          onChanged: (code) {
            setState(() {
              _draft = _draft.copyWith(
                cityCode: code,
                cityName: code == null ? null : turkeyCities[code],
              );
            });
          },
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('2. Eğitim ve KPSS', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: EducationLevel.values.map((lvl) {
            final selected = _draft.educationLevels.contains(lvl);
            return FilterChip(
              label: Text(lvl.label),
              selected: selected,
              onSelected: (val) {
                final next = List<EducationLevel>.from(_draft.educationLevels);
                if (val && !next.contains(lvl)) {
                  next.add(lvl);
                } else if (!val && next.length > 1) {
                  next.remove(lvl);
                }
                setState(() => _draft = _draft.copyWith(educationLevels: next));
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('KPSS Puanım Var'),
          value: _hasKpssScore,
          onChanged: (v) => setState(() => _hasKpssScore = v),
        ),
        if (_hasKpssScore) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedKpssType,
                  decoration: const InputDecoration(
                    labelText: 'Puan Türü',
                    border: OutlineInputBorder(),
                  ),
                  items: const ['P94', 'P93', 'P3', 'P10', 'P121']
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedKpssType = v);
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _kpssScoreCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Puan (ör: 78,50)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('3. Ehliyet ve Özel Durumlar', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: driverLicenseClasses.map((lic) {
            final sel = _draft.driverLicenses.contains(lic);
            return FilterChip(
              label: Text(lic),
              selected: sel,
              onSelected: (v) {
                final next = List<String>.from(_draft.driverLicenses);
                if (v) {
                  next.add(lic);
                } else {
                  next.remove(lic);
                }
                setState(() => _draft = _draft.copyWith(driverLicenses: next));
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Engelli Durumu (EKPSS)'),
          value: _draft.isDisabled,
          onChanged: (v) => setState(() => _draft = _draft.copyWith(isDisabled: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Özel Güvenlik Kimlik Kartı'),
          value: _draft.hasSecurityCard,
          onChanged: (v) =>
              setState(() => _draft = _draft.copyWith(hasSecurityCard: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Aktif Öğrencilik Durumu'),
          value: _draft.isActiveStudent,
          onChanged: (v) =>
              setState(() => _draft = _draft.copyWith(isActiveStudent: v)),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _sgkCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'SGK Prim / Deneyim Günü (isteğe bağlı)',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('4. Sertifika ve Belgeler', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: commonCertificates.map((cert) {
            final sel = _draft.certificates.contains(cert);
            return FilterChip(
              label: Text(cert),
              selected: sel,
              onSelected: (v) {
                final next = List<String>.from(_draft.certificates);
                if (v) {
                  next.add(cert);
                } else {
                  next.remove(cert);
                }
                setState(() => _draft = _draft.copyWith(certificates: next));
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}
