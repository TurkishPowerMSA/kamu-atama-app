import 'package:material_ui/material_ui.dart';
import '../../../domain/models/job_listing.dart';
import '../../../domain/models/user_profile.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';

/// Sadece role == 'admin' kullanıcılara açılan ilan ekleme, düzenleme ve silme paneli.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final jobs = controller.jobs;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Yönetici İlan Paneli',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${jobs.length} ilan · Buradan ekle, düzelt veya yayından kaldır',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      FilledButton.icon(
                        onPressed: () => _openJobEditor(context, null),
                        icon: const Icon(Icons.add),
                        label: const Text('Yeni İlan'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: jobs.length,
                    itemBuilder: (context, i) {
                      final job = jobs[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                            job.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${job.institutionName} · ${job.quotaCount} kadro · ${job.kpssSummaryLabel}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Düzenle',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _openJobEditor(context, job),
                              ),
                              IconButton(
                                tooltip: 'Sil',
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: context.sem.dangerFg,
                                ),
                                onPressed: () async {
                                  await controller.adminDeleteJob(job.id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('İlan silindi')),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openJobEditor(BuildContext context, JobListing? existing) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _AdminJobEditor(controller: controller, existing: existing),
    );
  }
}

class _AdminJobEditor extends StatefulWidget {
  const _AdminJobEditor({required this.controller, this.existing});
  final AppController controller;
  final JobListing? existing;

  @override
  State<_AdminJobEditor> createState() => _AdminJobEditorState();
}

class _AdminJobEditorState extends State<_AdminJobEditor> {
  late TextEditingController _titleCtrl;
  late TextEditingController _instCtrl;
  late TextEditingController _quotaCtrl;
  late TextEditingController _kpssScoreCtrl;
  late TextEditingController _maxAgeCtrl;
  late TextEditingController _minHeightCtrl;
  late TextEditingController _urlCtrl;
  late TextEditingController _notesCtrl;

  JobCategory _category = JobCategory.sozlesmeli4b;
  EducationLevel _minEdu = EducationLevel.lise;
  String _kpssType = 'P94';
  bool _kpssRequired = true;
  bool? _hasInterview;
  bool _busy = false;
  late DateTime _endDate;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _instCtrl = TextEditingController(text: e?.institutionName ?? '');
    _quotaCtrl = TextEditingController(text: (e?.quotaCount ?? 1).toString());
    _kpssScoreCtrl = TextEditingController(
      text: e?.minKpssScore?.toStringAsFixed(0) ?? '60',
    );
    _maxAgeCtrl = TextEditingController(text: e?.maxAge?.toString() ?? '');
    _minHeightCtrl =
        TextEditingController(text: e?.minHeightCm?.toString() ?? '');
    _urlCtrl = TextEditingController(
      text: e?.applicationUrl ?? e?.officialSourceUrl ?? 'https://kamuilan.sbb.gov.tr/',
    );
    _notesCtrl = TextEditingController(text: e?.summaryNotes ?? '');
    if (e != null) {
      _category = e.category;
      _minEdu = e.minEducation;
      _kpssType = e.kpssType ?? 'P94';
      _kpssRequired = e.kpssRequired;
      _hasInterview = e.hasInterview;
      _endDate = e.applicationEnd;
    } else {
      _endDate = DateTime.now().add(const Duration(days: 14));
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _instCtrl.dispose();
    _quotaCtrl.dispose();
    _kpssScoreCtrl.dispose();
    _maxAgeCtrl.dispose();
    _minHeightCtrl.dispose();
    _urlCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String _catDbKey(JobCategory c) => switch (c) {
        JobCategory.memur4a => 'memur_4a',
        JobCategory.sozlesmeli4b => 'sozlesmeli_4b',
        JobCategory.isciIskur => 'isci_iskur',
        JobCategory.kpsssiz => 'kpsssiz',
        JobCategory.polisAsker => 'polis_asker',
        JobCategory.akademik => 'akademik',
      };

  Future<void> _save() async {
    if (_titleCtrl.text.trim().isEmpty || _instCtrl.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final score = double.tryParse(_kpssScoreCtrl.text.trim());
      final key = widget.existing?.id ??
          'manual_${DateTime.now().millisecondsSinceEpoch}';
      final payload = <String, dynamic>{
        if (widget.existing != null) 'id': widget.existing!.id,
        'external_key': key,
        'title': _titleCtrl.text.trim(),
        'institution_name': _instCtrl.text.trim(),
        'category': _catDbKey(_category),
        'quota_count': int.tryParse(_quotaCtrl.text.trim()) ?? 1,
        'is_nationwide': true,
        'publish_date': DateTime.now().toIso8601String().split('T').first,
        'application_end': _endDate.toIso8601String().split('T').first,
        'min_education': _minEdu.dbKey,
        'education_levels': [_minEdu.dbKey],
        'kpss_required': _kpssRequired,
        'kpss_type': _kpssRequired ? _kpssType : null,
        'min_kpss_score': _kpssRequired ? score : null,
        'kpss_requirements':
            (_kpssRequired && score != null) ? {_kpssType: score} : {},
        'has_interview': _hasInterview,
        'max_age': int.tryParse(_maxAgeCtrl.text.trim()),
        'min_height_cm': int.tryParse(_minHeightCtrl.text.trim()),
        'official_source_url': _urlCtrl.text.trim(),
        'application_url': _urlCtrl.text.trim(),
        'source_name': 'Yönetici Girişi',
        'summary_notes': _notesCtrl.text.trim(),
        'is_active': true,
      };
      await widget.controller.adminSaveJob(payload);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('İlan kaydedildi')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.existing == null ? 'Yeni İlan Ekle' : 'İlanı Düzenle',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _instCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Kurum Adı',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'İlan Başlığı / Pozisyon',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<JobCategory>(
                        initialValue: _category,
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                          border: OutlineInputBorder(),
                        ),
                        items: JobCategory.values
                            .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _category = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _quotaCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Kadro Sayısı',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<EducationLevel>(
                  initialValue: _minEdu,
                  decoration: const InputDecoration(
                    labelText: 'En Az Eğitim',
                    border: OutlineInputBorder(),
                  ),
                  items: EducationLevel.values
                      .map((e) => DropdownMenuItem(value: e, child: Text(e.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _minEdu = v);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('KPSS Şartı Var'),
                  value: _kpssRequired,
                  onChanged: (v) => setState(() => _kpssRequired = v),
                ),
                if (_kpssRequired)
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _kpssType,
                          decoration: const InputDecoration(
                            labelText: 'KPSS Türü',
                            border: OutlineInputBorder(),
                          ),
                          items: const ['P94', 'P93', 'P3', 'P10', 'P121']
                              .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _kpssType = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _kpssScoreCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Taban Puan',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _minHeightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Min Boy (cm)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _maxAgeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Maks Yaş',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<bool?>(
                  initialValue: _hasInterview,
                  decoration: const InputDecoration(
                    labelText: 'Mülakat Durumu',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Belirsiz')),
                    DropdownMenuItem(value: false, child: Text('Mülakatsız')),
                    DropdownMenuItem(value: true, child: Text('Sözlü / Mülakatlı')),
                  ],
                  onChanged: (v) => setState(() => _hasInterview = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Resmî PDF / Başvuru Linki',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Özet / Şart Notu',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: _busy ? null : _save,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Kaydet ve Yayınla'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
