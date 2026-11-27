import 'package:material_ui/material_ui.dart';
import '../../../core/config/app_config.dart';
import '../../../domain/use_cases/eligibility_matcher.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_sheet.dart';
import '../jobs/job_card.dart';
import '../jobs/job_detail_sheet.dart';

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
        final oneMissing =
            matches.where((m) => m.status == MatchStatus.oneMissing).toList();
        final featuredMatches = [...eligible, ...oneMissing].take(6).toList();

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

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: RefreshIndicator(
              onRefresh: controller.refreshJobs,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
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
                        tooltip: controller.session == null
                            ? 'Tek Hesap Girişi'
                            : controller.session!.email,
                        onPressed: () => showAuthSheet(context, controller),
                        icon: Icon(
                          controller.session == null
                              ? Icons.login
                              : (controller.session!.isAdmin
                                  ? Icons.admin_panel_settings
                                  : Icons.verified_user),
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
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                style: FilledButton.styleFrom(
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.18),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () => controller.setTab(1),
                                icon: const Icon(Icons.arrow_forward),
                                label: const Text('Tümünü İncele'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.45),
                                ),
                              ),
                              onPressed: () => controller.setTab(3),
                              child: const Text('Profili Düzenle'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _BentoCard(
                            icon: Icons.trending_up,
                            title: 'Şansını Artır',
                            subtitle: topOpportunity == null
                                ? 'Belgelerini profiline ekle'
                                : '${topOpportunity.key} ile +${topOpportunity.value} ilan',
                            onTap: () => controller.setTab(3),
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
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Sana Özel İlanlar',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      TextButton(
                        onPressed: () => controller.setTab(1),
                        child: const Text('Hepsini Gör →'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (featuredMatches.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Profil bilgilerini tamamladığında sana uygun ilanlar doğrudan burada görünecek.',
                              ),
                            ),
                            TextButton(
                              onPressed: () => controller.setTab(3),
                              child: const Text('Profil Kur'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 700;
                        if (isWide) {
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              mainAxisExtent: 205,
                            ),
                            itemCount: featuredMatches.length,
                            itemBuilder: (_, i) {
                              final item = featuredMatches[i];
                              return JobCard(
                                result: item,
                                isSaved: controller.savedJobs
                                    .containsKey(item.job.id),
                                onTap: () => showJobDetailSheet(
                                  context,
                                  controller,
                                  item,
                                ),
                                onToggleSave: () =>
                                    controller.toggleSaveJob(item.job.id),
                              );
                            },
                          );
                        }
                        return Column(
                          children: featuredMatches
                              .map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: SizedBox(
                                    height: 196,
                                    child: JobCard(
                                      result: item,
                                      isSaved: controller.savedJobs
                                          .containsKey(item.job.id),
                                      onTap: () => showJobDetailSheet(
                                        context,
                                        controller,
                                        item,
                                      ),
                                      onToggleSave: () =>
                                          controller.toggleSaveJob(item.job.id),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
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
                              value: controller.profile.kpssScores.isEmpty
                                  ? 0.4
                                  : 0.8,
                              minHeight: 7,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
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
