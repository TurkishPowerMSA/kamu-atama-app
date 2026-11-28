import 'package:material_ui/material_ui.dart';
import '../../../core/constants/turkey_cities.dart';
import '../../../domain/models/user_profile.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_sheet.dart';
import 'profile_sections.dart';

/// Mobilde 4 adımlı sihirbaz, Web/Masaüstünde modern 2 sütunlu profil ve hesap paneli.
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
  late TextEditingController _deptCtrl;
  late TextEditingController _kpssScoreCtrl;
  late TextEditingController _alesCtrl;
  late TextEditingController _ydsCtrl;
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
    _deptCtrl = TextEditingController(text: _draft.department);
    _alesCtrl = TextEditingController(text: _draft.alesScore?.toString() ?? '');
    _ydsCtrl = TextEditingController(text: _draft.ydsScore?.toString() ?? '');
    _sgkCtrl = TextEditingController(text: _draft.sgkDays > 0 ? _draft.sgkDays.toString() : '');
    if (_draft.kpssScores.isNotEmpty) {
      _hasKpssScore = true;
      _selectedKpssType = _draft.kpssScores.keys.first;
      _kpssScoreCtrl = TextEditingController(text: _draft.kpssScores[_selectedKpssType]!.toString());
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
    _deptCtrl.dispose();
    _kpssScoreCtrl.dispose();
    _alesCtrl.dispose();
    _ydsCtrl.dispose();
    _sgkCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveCurrent({bool showToast = true}) async {
    final score = double.tryParse(_kpssScoreCtrl.text.replaceAll(',', '.'));
    final ales = double.tryParse(_alesCtrl.text.replaceAll(',', '.'));
    final yds = double.tryParse(_ydsCtrl.text.replaceAll(',', '.'));
    final nextScores = (_hasKpssScore && score != null) ? {_selectedKpssType: score} : <String, double>{};
    final updated = _draft.copyWith(
      nickname: _nickCtrl.text.trim().isEmpty ? 'Aday' : _nickCtrl.text.trim(),
      department: _deptCtrl.text.trim().isEmpty ? 'Genel / Bölüm Şartsız' : _deptCtrl.text.trim(),
      manualAge: int.tryParse(_ageCtrl.text.trim()),
      heightCm: int.tryParse(_heightCtrl.text.trim()),
      weightKg: int.tryParse(_weightCtrl.text.trim()),
      sgkDays: int.tryParse(_sgkCtrl.text.trim()) ?? 0,
      kpssScores: nextScores,
      alesScore: ales,
      ydsScore: yds,
    );
    _draft = updated;
    await widget.controller.updateProfile(updated);
    if (showToast && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil kaydedildi ve ilanlar güncellendi')),
      );
    }
  }

  void _toggleEducation(EducationLevel lvl) {
    final next = List<EducationLevel>.from(_draft.educationLevels);
    if (!next.contains(lvl)) {
      next.add(lvl);
    } else if (next.length > 1) {
      next.remove(lvl);
    }
    setState(() => _draft = _draft.copyWith(educationLevels: next));
  }

  void _toggleLicense(String lic) {
    final next = List<String>.from(_draft.driverLicenses);
    next.contains(lic) ? next.remove(lic) : next.add(lic);
    setState(() => _draft = _draft.copyWith(driverLicenses: next));
  }

  void _toggleCertificate(String cert) {
    final next = List<String>.from(_draft.certificates);
    next.contains(cert) ? next.remove(cert) : next.add(cert);
    setState(() => _draft = _draft.copyWith(certificates: next));
  }

  Widget _buildAccountBanner(BuildContext context) {
    final session = widget.controller.session;
    final sem = context.sem;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: sem.heroStart,
              foregroundColor: Colors.white,
              child: Icon(session == null ? Icons.person_outline : Icons.verified_user),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session == null ? 'Tek Hesap Senkronizasyonu' : session.email,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    session == null
                        ? 'Google veya e-posta ile giriş yaparak profilini tüm cihazlarında sakla.'
                        : (session.isAdmin ? 'Yönetici (Admin) hesabı aktif' : 'Profilin bulut ile senkronlu'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (session != null && session.isAdmin) ...[
              FilledButton.tonal(
                onPressed: () => widget.controller.setTab(4),
                child: const Text('Yönetim'),
              ),
              const SizedBox(width: 8),
            ],
            FilledButton(
              onPressed: () => showAuthSheet(context, widget.controller),
              child: Text(session == null ? 'Giriş Yap' : 'Hesap'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final step1 = ProfileStep1Personal(
      nickCtrl: _nickCtrl,
      ageCtrl: _ageCtrl,
      heightCtrl: _heightCtrl,
      weightCtrl: _weightCtrl,
      gender: _draft.gender,
      cityCode: _draft.cityCode,
      onGenderChanged: (g) => setState(() => _draft = _draft.copyWith(gender: g)),
      onCityChanged: (code) => setState(() => _draft = _draft.copyWith(
        cityCode: code,
        cityName: code == null ? null : turkeyCities[code],
      )),
    );
    final step2 = ProfileStep2Education(
      educationLevels: _draft.educationLevels,
      deptCtrl: _deptCtrl,
      hasKpssScore: _hasKpssScore,
      selectedKpssType: _selectedKpssType,
      kpssScoreCtrl: _kpssScoreCtrl,
      alesCtrl: _alesCtrl,
      ydsCtrl: _ydsCtrl,
      onToggleEducation: _toggleEducation,
      onDepartmentPicked: (val) => setState(() => _deptCtrl.text = val),
      onHasKpssChanged: (v) => setState(() => _hasKpssScore = v),
      onKpssTypeChanged: (v) => setState(() => _selectedKpssType = v),
    );
    final step3 = ProfileStep3Special(
      draft: _draft,
      sgkCtrl: _sgkCtrl,
      onToggleLicense: _toggleLicense,
      onDraftChanged: (u) => setState(() => _draft = u),
    );
    final step4 = ProfileStep4Certificates(
      selectedCertificates: _draft.certificates,
      onToggleCertificate: _toggleCertificate,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 780) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1040),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Aday Profilim ve Tercihlerim',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      FilledButton.icon(
                        onPressed: () async {
                          await _saveCurrent();
                          widget.controller.setTab(1);
                        },
                        icon: const Icon(Icons.check),
                        label: const Text('Kaydet ve İlanları Gör'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildAccountBanner(context),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16), child: step1))),
                      const SizedBox(width: 14),
                      Expanded(child: Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16), child: step2))),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16), child: step3))),
                      const SizedBox(width: 14),
                      Expanded(child: Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(16), child: step4))),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        final sem = context.sem;
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildAccountBanner(context),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Aday Profilim (${_step + 1} / 4)', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                      TextButton(onPressed: () => _saveCurrent(), child: const Text('Kaydet')),
                    ],
                  ),
                  const SizedBox(height: 6),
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
                    if (_step == 0) step1,
                    if (_step == 1) step2,
                    if (_step == 2) step3,
                    if (_step == 3) step4,
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: sem.cardBorder))),
              child: Row(
                children: [
                  if (_step > 0) ...[
                    Expanded(child: OutlinedButton(onPressed: () => setState(() => _step--), child: const Text('Geri'))),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () async {
                        await _saveCurrent(showToast: _step == 3);
                        _step < 3 ? setState(() => _step++) : widget.controller.setTab(1);
                      },
                      child: Text(_step < 3 ? 'Kaydet ve Devam Et' : 'Kaydet ve İlanları Gör'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
