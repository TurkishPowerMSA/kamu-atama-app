import 'package:material_ui/material_ui.dart';
import '../../../core/config/app_config.dart';
import '../../../domain/use_cases/eligibility_matcher.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final sem = context.sem;
        final matches = controller.matchResults;
        final eligible =
            matches.where((m) => m.status == MatchStatus.eligible).toList();
        final opportunities = EligibilityMatcher.certificateOpportunities(matches);
        final topOpportunity = opportunities.entries.isEmpty
            ? null
            : (opportunities.entries.toList()
                  ..sort((a, b) => b.value.compareTo(a.value)))
                .first;

        final nearestDays = eligible.isEmpty
            ? null
            : eligible
                .map((m) => m.job.daysLeft())
                .where((d) => d >= 0)
                .fold<int?>(null, (min, d) => min == null || d < min ? d : min);

        final centralDays = AppConfig.nextCentralAppointmentStart
            .difference(DateTime.now())
            .inDays
            .clamp(0, 999);

        final isDark = Theme.of(context).brightness == Brightness.dark;
        final kpssSummary = controller.profile.kpssScores.entries.isEmpty
            ? controller.profile.highestEducation.label
            : '${controller.profile.kpssScores.entries.first.key} · ${controller.profile.kpssScores.entries.first.value.toStringAsFixed(2)} · ${controller.profile.highestEducation.label}';

        return RefreshIndicator(
          onRefresh: controller.refreshJobs,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: sem.heroStart,
                    foregroundColor: Colors.white,
                    child: Text(
                      controller.profile.nickname.isNotEmpty
                          ? controller.profile.nickname[0].toUpperCase()
                          : 'A',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Merhaba, ${controller.profile.nickname}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          kpssSummary,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isDark ? 'Açık Tema' : 'Koyu Tema',
                    onPressed: () =>
                        controller.toggleDarkMode(Theme.of(context).brightness),
                    icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [sem.heroStart, sem.heroEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${eligible.length}',
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Toplam ${controller.jobs.length} aktif ilan',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Profiline tam uygun ilan (Tamamen Ücretsiz)',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (nearestDays != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'En yakın son başvuru: $nearestDays gün sonra',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => controller.setTab(1),
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Uygun İlanları Keşfet'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _BentoCard(
                      icon: Icons.trending_up,
                      title: 'Şansını Artır',
                      subtitle: topOpportunity == null
                          ? 'Belgelerini güncel tut'
                          : '${topOpportunity.key} ile +${topOpportunity.value} ilan',
                      onTap: () => controller.setTab(1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _BentoCard(
                      icon: Icons.bookmark_added_outlined,
                      title: 'Başvuru Takip',
                      subtitle: '${controller.savedJobs.length} kayıtlı ilan',
                      onTap: () => controller.setTab(2),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              AppConfig.centralAppointmentTitle,
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: sem.successBg,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '$centralDays gün kaldı',
                              style: TextStyle(
                                color: sem.successFg,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tercihler: ${AppConfig.centralAppointmentRangeText}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: controller.profile.kpssScores.isEmpty ? 0.4 : 0.8,
                          minHeight: 7,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            controller.profile.kpssScores.isEmpty
                                ? 'KPSS puanını ekleyip hazırlığı tamamla'
                                : 'Profilin atama takibine hazır',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          TextButton(
                            onPressed: () => controller.setTab(3),
                            child: const Text('Profilim'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (controller.filterAlerts.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Aktif Filtre Bildirimlerin',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: controller.filterAlerts
                              .map(
                                (alert) => Chip(
                                  label: Text(alert),
                                  onDeleted: () =>
                                      controller.removeFilterAlert(alert),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _BentoCard extends StatelessWidget {
  const _BentoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
