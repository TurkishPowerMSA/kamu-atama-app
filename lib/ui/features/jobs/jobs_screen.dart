import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/config/app_config.dart';
import '../../../core/constants/turkey_cities.dart';
import '../../../domain/models/job_listing.dart';
import '../../../domain/models/user_profile.dart';
import '../../../domain/use_cases/eligibility_matcher.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_sheet.dart';
import 'job_card.dart';
import 'job_detail_sheet.dart';
import 'jobs_filter_sidebar.dart';

enum DeadlineFilter { all, today, within7Days }

enum JobSortOrder {
  soonest('Son başvuru yakın'),
  mostQuota('En çok kontenjan'),
  newest('En yeni');

  const JobSortOrder(this.label);
  final String label;
}

/// Mobil ve Responsive Web ilan akışı.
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
  String? _kpssTypeFilter;
  DeadlineFilter _deadlineFilter = DeadlineFilter.all;
  JobSortOrder _sortOrder = JobSortOrder.soonest;
  bool _onlyKpssFree = false;
  bool _onlyNoInterview = false;
  bool _onlyAgeHeightMatch = false;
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
      _kpssTypeFilter = null;
      _deadlineFilter = DeadlineFilter.all;
      _sortOrder = JobSortOrder.soonest;
      _onlyKpssFree = false;
      _onlyNoInterview = false;
      _onlyAgeHeightMatch = false;
      _selectedCityCode = null;
      _searchCtrl.clear();
      _searchQuery = '';
    });
  }

  bool _ensureWebAuthIfNeeded(String reason) {
    if (!kIsWeb || widget.controller.isSignedIn) return true;
    showAuthSheet(context, widget.controller, promptMessage: reason);
    return false;
  }

  bool _matchesKpssType(JobListing job) {
    if (_kpssTypeFilter == null) return true;
    if (_kpssTypeFilter == 'ALES') return job.minAlesScore != null;
    if (_kpssTypeFilter == 'A Grubu') {
      return job.kpssRequirements.keys.any((k) {
        final numPart = int.tryParse(k.replaceAll('P', '')) ?? 0;
        return numPart >= 4 && numPart <= 90;
      });
    }
    return job.kpssRequirements.containsKey(_kpssTypeFilter) || job.kpssType == _kpssTypeFilter;
  }

  List<MatchResult> _applyFilters(List<MatchResult> all) {
    final prof = widget.controller.profile;
    final list = all.where((m) {
      final job = m.job;
      if (_personalOnly && m.status != _matchTab) return false;
      if (_selectedCategory != null && job.category != _selectedCategory) return false;
      if (_selectedEducation != null && !job.educationLevels.contains(_selectedEducation)) return false;
      if (!_matchesKpssType(job)) return false;
      if (_onlyKpssFree && job.kpssRequired) return false;
      if (_onlyNoInterview && job.hasInterview != false) return false;
      if (_onlyAgeHeightMatch) {
        final age = prof.age;
        if (job.minAge != null && (age == null || age < job.minAge!)) return false;
        if (job.maxAge != null && (age == null || age > job.maxAge!)) return false;
        if (job.minHeightCm != null && (prof.heightCm == null || prof.heightCm! < job.minHeightCm!)) return false;
      }
      final days = job.daysLeft();
      if (_deadlineFilter == DeadlineFilter.today && days != 0) return false;
      if (_deadlineFilter == DeadlineFilter.within7Days && (days < 0 || days > 7)) return false;
      if (_selectedCityCode != null && !job.isNationwide && !job.cityCodes.contains(_selectedCityCode)) return false;
      if (_searchQuery.isNotEmpty) {
        final hay = '${job.title} ${job.institutionName} ${job.locationLabel} ${job.requiredDepartments.join(' ')} ${job.summaryNotes ?? ''}'.toLowerCase();
        if (!hay.contains(_searchQuery)) return false;
      }
      return true;
    }).toList();

    switch (_sortOrder) {
      case JobSortOrder.soonest:
        list.sort((a, b) => a.job.applicationEnd.compareTo(b.job.applicationEnd));
      case JobSortOrder.mostQuota:
        list.sort((a, b) => b.job.quotaCount.compareTo(a.job.quotaCount));
      case JobSortOrder.newest:
        list.sort((a, b) => b.job.publishDate.compareTo(a.job.publishDate));
    }
    return list;
  }

  Future<void> _openCityPicker() async {
    final picked = await showModalBottomSheet<int?>(
      context: context,
      builder: (ctx) {
        final entries = turkeyCities.entries.toList();
        return Column(
          children: [
            ListTile(
              title: const Text('İl Filtresi Seç (81 İl)', style: TextStyle(fontWeight: FontWeight.w700)),
              trailing: TextButton(onPressed: () => Navigator.pop(ctx, 0), child: const Text('Tüm Türkiye')),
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
    if (picked != null) setState(() => _selectedCityCode = picked == 0 ? null : picked);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final all = widget.controller.matchResults;
        final filtered = _applyFilters(all);
        final eligibleCount = all.where((m) => m.status == MatchStatus.eligible).length;
        final oneMissingCount = all.where((m) => m.status == MatchStatus.oneMissing).length;
        final opportunities = EligibilityMatcher.certificateOpportunities(all);

        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktopWeb = constraints.maxWidth >= 900;
            final main = _buildMainContent(
              context,
              filtered: filtered,
              eligibleCount: eligibleCount,
              oneMissingCount: oneMissingCount,
              opportunities: opportunities,
              isDesktopWeb: isDesktopWeb,
            );
            if (!isDesktopWeb) return main;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 280,
                  child: JobsFilterSidebar(
                    deadlineFilter: _deadlineFilter,
                    sortOrder: _sortOrder,
                    selectedEducation: _selectedEducation,
                    kpssTypeFilter: _kpssTypeFilter,
                    onlyKpssFree: _onlyKpssFree,
                    onlyNoInterview: _onlyNoInterview,
                    onlyAgeHeightMatch: _onlyAgeHeightMatch,
                    selectedCityCode: _selectedCityCode,
                    onClear: _clearFilters,
                    onDeadlineChanged: (f) => setState(() => _deadlineFilter = f),
                    onSortChanged: (s) => setState(() => _sortOrder = s),
                    onEducationChanged: (e) => setState(() => _selectedEducation = e),
                    onKpssTypeChanged: (k) => setState(() => _kpssTypeFilter = k),
                    onKpssFreeChanged: (v) => setState(() => _onlyKpssFree = v),
                    onNoInterviewChanged: (v) => setState(() => _onlyNoInterview = v),
                    onAgeHeightMatchChanged: (v) => setState(() => _onlyAgeHeightMatch = v),
                    onOpenCityPicker: _openCityPicker,
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: main),
              ],
            );
          },
        );
      },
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
                        const ButtonSegment(value: false, icon: Icon(Icons.work_outline), label: Text('Tüm İlanlar')),
                        ButtonSegment(value: true, icon: const Icon(Icons.verified_user_outlined), label: Text('Sana Özel ($eligibleCount)')),
                      ],
                      selected: {_personalOnly},
                      onSelectionChanged: (s) {
                        if (s.first && !_ensureWebAuthIfNeeded('Sana özel KPSS, bölüm ve şart eşleştirmesi için giriş yap.')) return;
                        setState(() => _personalOnly = s.first);
                      },
                    ),
                  ),
                  if (kIsWeb && !widget.controller.isSignedIn) ...[
                    const SizedBox(width: 10),
                    FilledButton.tonalIcon(
                      onPressed: () => showAuthSheet(context, widget.controller),
                      icon: const Icon(Icons.login, size: 18),
                      label: const Text('Giriş Yap'),
                    ),
                  ],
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
                        hintText: 'Kurum, unvan, bölüm, şehir veya şart ara...',
                        prefixIcon: const Icon(Icons.search),
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  if (!isDesktopWeb) ...[
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _openCityPicker,
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: Text(_selectedCityCode == null ? 'İl' : turkeyCities[_selectedCityCode!]!),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (!isDesktopWeb) ...[
                      FilterChip(label: const Text("KPSS'siz"), selected: _onlyKpssFree, onSelected: (v) => setState(() => _onlyKpssFree = v)),
                      const SizedBox(width: 6),
                      FilterChip(label: const Text('Mülakatsız'), selected: _onlyNoInterview, onSelected: (v) => setState(() => _onlyNoInterview = v)),
                      const SizedBox(width: 6),
                    ],
                    FilterChip(
                      label: Text(isDesktopWeb ? 'Tüm Kategoriler' : 'Tümü'),
                      selected: _selectedCategory == null,
                      onSelected: (_) => setState(() => _selectedCategory = null),
                    ),
                    ...JobCategory.values.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: FilterChip(
                          label: Text(cat.label),
                          selected: _selectedCategory == cat,
                          onSelected: (_) => setState(() => _selectedCategory = _selectedCategory == cat ? null : cat),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_personalOnly) ...[
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(label: Text('Uygun ($eligibleCount)'), selected: _matchTab == MatchStatus.eligible, onSelected: (_) => setState(() => _matchTab = MatchStatus.eligible)),
                      const SizedBox(width: 8),
                      ChoiceChip(label: Text('Tek Eksik ($oneMissingCount)'), selected: _matchTab == MatchStatus.oneMissing, onSelected: (_) => setState(() => _matchTab = MatchStatus.oneMissing)),
                      const SizedBox(width: 8),
                      ChoiceChip(label: const Text('Uygun Değil'), selected: _matchTab == MatchStatus.ineligible, onSelected: (_) => setState(() => _matchTab = MatchStatus.ineligible)),
                    ],
                  ),
                ),
              ],
              if (_personalOnly && _matchTab == MatchStatus.oneMissing && opportunities.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: sem.heroStart, borderRadius: BorderRadius.circular(12)),
                  child: Text(
                    '🏅 ${opportunities.entries.first.key} belgen olsa +${opportunities.entries.first.value} ilana daha başvurabilirsin',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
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
              Text('${filtered.length} ilan listeleniyor', style: Theme.of(context).textTheme.labelMedium),
              if (_selectedCategory != null || _selectedCityCode != null || _onlyKpssFree || _onlyNoInterview || _kpssTypeFilter != null)
                TextButton.icon(
                  onPressed: () {
                    if (!_ensureWebAuthIfNeeded('Filtre bildirimlerini kaydetmek için giriş yap.')) return;
                    final label = [
                      if (_selectedCityCode != null) turkeyCities[_selectedCityCode!],
                      if (_selectedCategory != null) _selectedCategory!.label,
                      ?_kpssTypeFilter,
                      if (_onlyKpssFree) "KPSS'siz",
                      if (_onlyNoInterview) 'Mülakatsız',
                    ].join(' · ');
                    widget.controller.addFilterAlert(label);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Bildirim alarmı eklendi: $label')));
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
                      Text(widget.controller.jobs.isEmpty ? 'Henüz aktif ilan bulunmuyor.' : 'Seçili kriterlere uyan ilan bulunamadı.'),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: widget.controller.jobs.isEmpty ? widget.controller.refreshJobs : _clearFilters,
                        child: Text(widget.controller.jobs.isEmpty ? 'Yenile' : 'Filtreleri Sıfırla'),
                      ),
                    ],
                  ),
                )
              : isDesktopWeb
                  ? GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 460,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 248,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) => _buildJobCard(filtered[index]),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildJobCard(filtered[index]),
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildJobCard(MatchResult item) {
    return JobCard(
      result: item,
      isSaved: widget.controller.savedJobs.containsKey(item.job.id),
      onTap: () => showJobDetailSheet(context, widget.controller, item),
      onToggleSave: () {
        if (!_ensureWebAuthIfNeeded('İlanı kaydetmek ve başvuru takibi yapmak için giriş yap.')) return;
        widget.controller.toggleSaveJob(item.job.id);
      },
    );
  }
}
