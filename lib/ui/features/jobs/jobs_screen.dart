import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../../core/config/app_config.dart';
import '../../../core/constants/turkey_cities.dart';
import '../../../domain/models/job_listing.dart';
import '../../../domain/models/user_profile.dart';
import '../../../domain/use_cases/eligibility_matcher.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import 'job_card.dart';
import 'job_detail_sheet.dart';

enum DeadlineFilter { all, today, within7Days }

/// Hem Mobil (tek sütun + filtre modal) hem Web (solda filtre çubuğu + sağda 2 sütun grid) uyumlu ilan ekranı.
class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  bool _personalOnly = false;
  MatchStatus _matchTab = MatchStatus.eligible;
  JobCategory? _selectedCategory;
  EducationLevel? _selectedEducation;
  DeadlineFilter _deadlineFilter = DeadlineFilter.all;
  bool _onlyKpssFree = false;
  bool _onlyNoInterview = false;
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

  void _clearFilters() {
    setState(() {
      _selectedCategory = null;
      _selectedEducation = null;
      _deadlineFilter = DeadlineFilter.all;
      _onlyKpssFree = false;
      _onlyNoInterview = false;
      _selectedCityCode = null;
      _searchCtrl.clear();
      _searchQuery = '';
    });
  }

  List<MatchResult> _applyFilters(List<MatchResult> all) {
    return all.where((m) {
      final job = m.job;
      if (_personalOnly && m.status != _matchTab) return false;
      if (_selectedCategory != null && job.category != _selectedCategory) {
        return false;
      }
      if (_selectedEducation != null &&
          !job.educationLevels.contains(_selectedEducation)) {
        return false;
      }
      if (_onlyKpssFree && job.kpssRequired) return false;
      if (_onlyNoInterview && job.hasInterview != false) return false;
      final days = job.daysLeft();
      if (_deadlineFilter == DeadlineFilter.today && days != 0) return false;
      if (_deadlineFilter == DeadlineFilter.within7Days &&
          (days < 0 || days > 7)) {
        return false;
      }
      if (_selectedCityCode != null &&
          !job.isNationwide &&
          !job.cityCodes.contains(_selectedCityCode)) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final hay =
            '${job.title} ${job.institutionName} ${job.locationLabel}'
                .toLowerCase();
        if (!hay.contains(_searchQuery)) return false;
      }
      return true;
    }).toList();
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
        final all = widget.controller.matchResults;
        final filtered = _applyFilters(all);
        final eligibleCount =
            all.where((m) => m.status == MatchStatus.eligible).length;
        final oneMissingCount =
            all.where((m) => m.status == MatchStatus.oneMissing).length;
        final opportunities = EligibilityMatcher.certificateOpportunities(all);

        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktopWeb = constraints.maxWidth >= 900;
            if (isDesktopWeb) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 280,
                    child: _buildSidebarFilters(context),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: _buildMainContent(
                      context,
                      filtered: filtered,
                      eligibleCount: eligibleCount,
                      oneMissingCount: oneMissingCount,
                      opportunities: opportunities,
                      isDesktopWeb: true,
                    ),
                  ),
                ],
              );
            }
            return _buildMainContent(
              context,
              filtered: filtered,
              eligibleCount: eligibleCount,
              oneMissingCount: oneMissingCount,
              opportunities: opportunities,
              isDesktopWeb: false,
            );
          },
        );
      },
    );
  }

  Widget _buildSidebarFilters(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Filtreler', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            TextButton(onPressed: _clearFilters, child: const Text('Temizle')),
          ],
        ),
        const Divider(),
        const Text('Son Başvuru', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 6),
        ...DeadlineFilter.values.map(
          (f) {
            final selected = _deadlineFilter == f;
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 20,
                color: selected ? Theme.of(context).colorScheme.primary : null,
              ),
              title: Text(switch (f) {
                DeadlineFilter.all => 'Hepsi',
                DeadlineFilter.today => 'Bugün kapananlar',
                DeadlineFilter.within7Days => '7 gün içinde kapananlar',
              }),
              onTap: () => setState(() => _deadlineFilter = f),
            );
          },
        ),
        const Divider(),
        const Text('Öğrenim Düzeyi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: EducationLevel.values
              .map(
                (e) => FilterChip(
                  label: Text(e.label.split(' ').first),
                  selected: _selectedEducation == e,
                  onSelected: (_) => setState(
                    () => _selectedEducation = _selectedEducation == e ? null : e,
                  ),
                ),
              )
              .toList(),
        ),
        const Divider(),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text("Sadece KPSS'siz"),
          value: _onlyKpssFree,
          onChanged: (v) => setState(() => _onlyKpssFree = v),
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text('Sadece Mülakatsız'),
          value: _onlyNoInterview,
          onChanged: (v) => setState(() => _onlyNoInterview = v),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _openCityPicker,
          icon: const Icon(Icons.location_city_outlined, size: 18),
          label: Text(
            _selectedCityCode == null
                ? 'İl Seç (Tümü)'
                : turkeyCities[_selectedCityCode!]!,
          ),
        ),
      ],
    );
  }

  Widget _buildMainContent(
    BuildContext context, {
    required List<MatchResult> filtered,
    required int eligibleCount,
    required int oneMissingCount,
    required Map<String, int> opportunities,
    required bool isDesktopWeb,
  }) {
    final sem = context.sem;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<bool>(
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
                  ),
                ],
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
                  if (!isDesktopWeb) ...[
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
                ],
              ),
              if (!isDesktopWeb) ...[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text("KPSS'siz"),
                        selected: _onlyKpssFree,
                        onSelected: (v) => setState(() => _onlyKpssFree = v),
                      ),
                      const SizedBox(width: 6),
                      FilterChip(
                        label: const Text('Mülakatsız'),
                        selected: _onlyNoInterview,
                        onSelected: (v) => setState(() => _onlyNoInterview = v),
                      ),
                      const SizedBox(width: 6),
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
              ] else ...[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('Tüm Kategoriler'),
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
              ],
              if (_personalOnly) ...[
                const SizedBox(height: 8),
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
                        onSelected: (_) =>
                            setState(() => _matchTab = MatchStatus.oneMissing),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('Uygun Değil'),
                        selected: _matchTab == MatchStatus.ineligible,
                        onSelected: (_) =>
                            setState(() => _matchTab = MatchStatus.ineligible),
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${filtered.length} ilan listeleniyor',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              if (_selectedCategory != null ||
                  _selectedCityCode != null ||
                  _onlyKpssFree ||
                  _onlyNoInterview)
                TextButton.icon(
                  onPressed: () {
                    final parts = [
                      if (_selectedCityCode != null)
                        turkeyCities[_selectedCityCode!],
                      if (_selectedCategory != null) _selectedCategory!.label,
                      if (_onlyKpssFree) "KPSS'siz",
                      if (_onlyNoInterview) 'Mülakatsız',
                    ];
                    final label = parts.join(' · ');
                    widget.controller.addFilterAlert(label);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Bildirim alarmı eklendi: $label')),
                    );
                  },
                  icon: const Icon(Icons.notifications_active_outlined, size: 16),
                  label: const Text('Yeni ilanda haber ver'),
                ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Seçili kriterlere uyan ilan bulunamadı.'),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _clearFilters,
                        child: const Text('Filtreleri Sıfırla'),
                      ),
                    ],
                  ),
                )
              : isDesktopWeb
                  ? GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 460,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 205,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return JobCard(
                          result: item,
                          isSaved: widget.controller.savedJobs
                              .containsKey(item.job.id),
                          onTap: () => showJobDetailSheet(
                            context,
                            widget.controller,
                            item,
                          ),
                          onToggleSave: () =>
                              widget.controller.toggleSaveJob(item.job.id),
                        );
                      },
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: SizedBox(
                            height: 196,
                            child: JobCard(
                              result: item,
                              isSaved: widget.controller.savedJobs
                                  .containsKey(item.job.id),
                              onTap: () => showJobDetailSheet(
                                context,
                                widget.controller,
                                item,
                              ),
                              onToggleSave: () =>
                                  widget.controller.toggleSaveJob(item.job.id),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
