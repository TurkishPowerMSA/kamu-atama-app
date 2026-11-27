import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../../core/config/app_config.dart';
import '../../../core/constants/turkey_cities.dart';
import '../../../domain/models/job_listing.dart';
import '../../../domain/use_cases/eligibility_matcher.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import 'job_detail_sheet.dart';

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  bool _personalOnly = true;
  MatchStatus _matchTab = MatchStatus.eligible;
  JobCategory? _selectedCategory;
  int? _selectedCityCode;
  String _searchQuery = '';
  Timer? _debounce;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: AppConfig.searchDebounceMs),
      () => setState(() => _searchQuery = val.trim().toLowerCase()),
    );
  }

  Future<void> _openCityPicker() async {
    final picked = await showModalBottomSheet<int?>(
      context: context,
      builder: (ctx) {
        final entries = turkeyCities.entries.toList();
        return Column(
          children: [
            ListTile(
              title: const Text(
                'İl Filtresi Seç (81 İl)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: TextButton(
                onPressed: () => Navigator.pop(ctx, 0),
                child: const Text('Tüm Türkiye'),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: entries.length,
                itemBuilder: (_, i) {
                  final e = entries[i];
                  return ListTile(
                    title: Text('${e.key} - ${e.value}'),
                    selected: _selectedCityCode == e.key,
                    onTap: () => Navigator.pop(ctx, e.key),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedCityCode = picked == 0 ? null : picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final sem = context.sem;
        final all = widget.controller.matchResults;
        final opportunities = EligibilityMatcher.certificateOpportunities(all);

        final filtered = all.where((m) {
          if (_personalOnly && m.status != _matchTab) return false;
          if (_selectedCategory != null && m.job.category != _selectedCategory) {
            return false;
          }
          if (_selectedCityCode != null &&
              !m.job.isNationwide &&
              !m.job.cityCodes.contains(_selectedCityCode)) {
            return false;
          }
          if (_searchQuery.isNotEmpty) {
            final hay =
                '${m.job.title} ${m.job.institutionName} ${m.job.locationLabel}'
                    .toLowerCase();
            if (!hay.contains(_searchQuery)) return false;
          }
          return true;
        }).toList();

        final eligibleCount =
            all.where((m) => m.status == MatchStatus.eligible).length;
        final oneMissingCount =
            all.where((m) => m.status == MatchStatus.oneMissing).length;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Column(
                children: [
                  SegmentedButton<bool>(
                    segments: [
                      const ButtonSegment(
                        value: false,
                        icon: Icon(Icons.work_outline),
                        label: Text('Tüm İlanlar'),
                      ),
                      ButtonSegment(
                        value: true,
                        icon: const Icon(Icons.verified_user_outlined),
                        label: Text('Sana Özel ($eligibleCount)'),
                      ),
                    ],
                    selected: {_personalOnly},
                    onSelectionChanged: (s) =>
                        setState(() => _personalOnly = s.first),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: _onSearchChanged,
                          decoration: InputDecoration(
                            hintText: 'Kurum, unvan veya şehir ara...',
                            prefixIcon: const Icon(Icons.search),
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _openCityPicker,
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: Text(
                          _selectedCityCode == null
                              ? 'İl'
                              : turkeyCities[_selectedCityCode!]!,
                        ),
                      ),
                    ],
                  ),
                  if (_personalOnly) ...[
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text('Uygun ($eligibleCount)'),
                            selected: _matchTab == MatchStatus.eligible,
                            onSelected: (_) =>
                                setState(() => _matchTab = MatchStatus.eligible),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text('Tek Eksik ($oneMissingCount)'),
                            selected: _matchTab == MatchStatus.oneMissing,
                            onSelected: (_) => setState(
                              () => _matchTab = MatchStatus.oneMissing,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('Uygun Değil'),
                            selected: _matchTab == MatchStatus.ineligible,
                            onSelected: (_) => setState(
                              () => _matchTab = MatchStatus.ineligible,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('Tümü'),
                          selected: _selectedCategory == null,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = null),
                        ),
                        ...JobCategory.values.map(
                          (cat) => Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: FilterChip(
                              label: Text(cat.label),
                              selected: _selectedCategory == cat,
                              onSelected: (_) => setState(
                                () => _selectedCategory =
                                    _selectedCategory == cat ? null : cat,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_selectedCategory != null || _selectedCityCode != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: sem.chipBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.notifications_active_outlined, size: 18),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Bu filtreye yeni ilan gelince haber ver',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              final label = [
                                if (_selectedCityCode != null)
                                  turkeyCities[_selectedCityCode!],
                                if (_selectedCategory != null)
                                  _selectedCategory!.label,
                              ].join(' · ');
                              widget.controller.addFilterAlert(label);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Alarm kaydedildi: $label'),
                                ),
                              );
                            },
                            child: const Text('Kaydet'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_personalOnly &&
                      _matchTab == MatchStatus.oneMissing &&
                      opportunities.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: sem.heroStart,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '🏅 ${opportunities.entries.first.key} belgen olsa +${opportunities.entries.first.value} ilana daha başvurabilirsin',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text('Seçili kriterlere uyan ilan bulunamadı.'),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final job = item.job;
                        final isSaved =
                            widget.controller.savedJobs.containsKey(job.id);
                        final days = job.daysLeft();

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => showJobDetailSheet(
                              context,
                              widget.controller,
                              item,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              job.title,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${job.institutionName} · ${job.locationLabel}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      _StatusBadge(status: item.status),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      _MetaPill('${job.quotaCount} kadro'),
                                      const SizedBox(width: 6),
                                      _MetaPill(
                                        days == 0
                                            ? 'Bugün son gün'
                                            : (days > 0
                                                ? '$days gün kaldı'
                                                : 'Süresi doldu'),
                                      ),
                                      if (job.kpssType != null &&
                                          job.minKpssScore != null) ...[
                                        const SizedBox(width: 6),
                                        _MetaPill(
                                          '${job.kpssType} ${job.minKpssScore!.toStringAsFixed(0)}+',
                                        ),
                                      ],
                                      const Spacer(),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => widget.controller
                                            .toggleSaveJob(job.id),
                                        icon: Icon(
                                          isSaved
                                              ? Icons.bookmark
                                              : Icons.bookmark_border,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (item.missingReasons.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Eksik: ${item.missingReasons.join(', ')}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: sem.warnFg,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final MatchStatus status;

  @override
  Widget build(BuildContext context) {
    final sem = context.sem;
    final (bg, fg, txt) = switch (status) {
      MatchStatus.eligible => (sem.successBg, sem.successFg, 'Uygun'),
      MatchStatus.oneMissing => (sem.warnBg, sem.warnFg, 'Tek Eksik'),
      MatchStatus.ineligible => (sem.dangerBg, sem.dangerFg, 'Uymuyor'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        txt,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: context.sem.chipBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, color: context.sem.chipFg),
      ),
    );
  }
}
