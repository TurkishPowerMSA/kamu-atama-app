import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../domain/models/job_listing.dart';
import '../../../domain/use_cases/eligibility_matcher.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';

/// İlan detay alt sayfası: şart analizi, alt kadrolar, başvuru durumu ve resmî PDF/link açma.
void showJobDetailSheet(
  BuildContext context,
  AppController controller,
  MatchResult result,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      final job = result.job;
      final sem = ctx.sem;
      final targetUrl = (job.applicationUrl != null && job.applicationUrl!.isNotEmpty)
          ? job.applicationUrl!
          : job.officialSourceUrl;

      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final savedStatus = controller.savedJobs[job.id];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.78,
                minChildSize: 0.5,
                maxChildSize: 0.94,
                builder: (_, scrollController) => ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      job.title,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${job.institutionName} · ${job.locationLabel}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _InfoChip('${job.quotaCount} kadro'),
                        _InfoChip(job.category.label),
                        _InfoChip(job.kpssSummaryLabel),
                        _InfoChip(job.interviewLabel),
                        if (job.minHeightCm != null)
                          _InfoChip('Boy ${job.minHeightCm}+ cm'),
                        if (job.maxAge != null) _InfoChip('Maks ${job.maxAge} yaş'),
                        _InfoChip('Kaynak: ${job.sourceName}'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: result.status == MatchStatus.eligible
                            ? sem.successBg
                            : (result.status == MatchStatus.oneMissing
                                ? sem.warnBg
                                : sem.dangerBg),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            result.status == MatchStatus.eligible
                                ? '✅ Profilin bu ilana tam uygun!'
                                : (result.status == MatchStatus.oneMissing
                                    ? '⚠️ Tek eksiğin var:'
                                    : '❌ Şu şartlar sağlanmıyor:'),
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: result.status == MatchStatus.eligible
                                  ? sem.successFg
                                  : (result.status == MatchStatus.oneMissing
                                      ? sem.warnFg
                                      : sem.dangerFg),
                            ),
                          ),
                          if (result.missingReasons.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            ...result.missingReasons.map((r) => Text('• $r')),
                          ],
                        ],
                      ),
                    ),
                    if (job.positions.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'İlan Alt Kadroları (${job.positions.length})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      ...job.positions.map(
                        (pos) => Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: sem.chipBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  pos.summary,
                                  style: TextStyle(fontSize: 12, color: sem.chipFg),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${pos.quota} kadro',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (job.summaryNotes != null && job.summaryNotes!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'İlan Metni Özeti',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(job.summaryNotes!, style: const TextStyle(height: 1.4)),
                    ],
                    const SizedBox(height: 16),
                    const Text(
                      'Başvuru Takip Durumum',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: SavedJobStatus.values.map((st) {
                        final selected = savedStatus == st;
                        return ChoiceChip(
                          label: Text(st.label),
                          selected: selected,
                          onSelected: (_) =>
                              controller.updateSavedStatus(job.id, st),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => controller.toggleSaveJob(job.id),
                            icon: Icon(
                              savedStatus != null
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                            ),
                            label: Text(savedStatus != null ? 'Kayıtlı' : 'Kaydet'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () async {
                              final uri = Uri.tryParse(targetUrl);
                              if (uri != null &&
                                  await launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  )) {
                                return;
                              }
                              await Clipboard.setData(ClipboardData(text: targetUrl));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Resmî link panoya kopyalandı'),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.open_in_new),
                            label: const Text('Resmî PDF / Başvuru'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: context.sem.chipBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: context.sem.chipFg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
