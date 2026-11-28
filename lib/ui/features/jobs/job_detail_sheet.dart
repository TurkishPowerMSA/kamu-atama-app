import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../domain/models/job_listing.dart';
import '../../../domain/use_cases/eligibility_matcher.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';

/// İlan detay alt sayfası: sade önemli şart özeti, açılır tam PDF metni, alt kadrolar ve sabit alt buton çubuğu.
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
      final rawTarget = (job.applicationUrl != null && job.applicationUrl!.isNotEmpty)
          ? job.applicationUrl!
          : job.officialSourceUrl;
      final targetUrl = rawTarget.toLowerCase().contains('ilandetay.aspx')
          ? 'https://kamuilan.sbb.gov.tr/'
          : rawTarget;

      return ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final savedStatus = controller.savedJobs[job.id];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.84,
                minChildSize: 0.55,
                maxChildSize: 0.95,
                builder: (_, scrollController) => Column(
                  children: [
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                        children: [
                          Text(
                            job.title,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text('${job.institutionName} · ${job.locationLabel}', style: Theme.of(context).textTheme.bodyMedium),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _InfoChip('${job.quotaCount} kadro'),
                              _InfoChip(job.category.label),
                              _InfoChip(job.kpssSummaryLabel),
                              _InfoChip(job.interviewLabel),
                              _InfoChip('Eğitim: ${job.educationLevels.map((e) => e.label.split(' ').first).join('/')}'),
                              if (job.minAlesScore != null) _InfoChip('ALES ${job.minAlesScore!.toStringAsFixed(0)}+'),
                              if (job.minYdsScore != null) _InfoChip('YDS ${job.minYdsScore!.toStringAsFixed(0)}+'),
                              if (job.minHeightCm != null) _InfoChip('Boy ${job.minHeightCm}+ cm'),
                              if (job.maxAge != null) _InfoChip('Maks ${job.maxAge} yaş'),
                              if (job.requiresResidence) const _InfoChip('İkamet Şartı'),
                              if (job.aiVerified) const _InfoChip('AI Doğrulandı'),
                            ],
                          ),
                          if (job.requiredDepartments.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Aranan Bölümler: ${job.requiredDepartments.join(', ')}',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: result.status == MatchStatus.eligible
                                  ? sem.successBg
                                  : (result.status == MatchStatus.oneMissing ? sem.warnBg : sem.dangerBg),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  result.status == MatchStatus.eligible
                                      ? '✅ Profilin bu ilana tam uygun!'
                                      : (result.status == MatchStatus.oneMissing ? '⚠️ Tek eksiğin var:' : '❌ Şu şartlar sağlanmıyor:'),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: result.status == MatchStatus.eligible
                                        ? sem.successFg
                                        : (result.status == MatchStatus.oneMissing ? sem.warnFg : sem.dangerFg),
                                  ),
                                ),
                                if (result.missingReasons.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  ...result.missingReasons.map((r) => Text('• $r')),
                                ],
                              ],
                            ),
                          ),
                          if (job.highlights.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: sem.chipBg.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: sem.cardBorder),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Önemli Başvuru Şartları (Özet)', style: TextStyle(fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 6),
                                  ...job.highlights.map(
                                    (h) => Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Text('• $h', style: const TextStyle(fontSize: 13, height: 1.35)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (job.positions.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text('İlan Alt Kadroları (${job.positions.length})', style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 8),
                            ...job.positions.map((pos) {
                              final matched = result.matchingPositions.contains(pos);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: matched ? sem.successBg : sem.chipBg,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    if (matched) ...[
                                      Icon(Icons.check_circle, size: 16, color: sem.successFg),
                                      const SizedBox(width: 6),
                                    ],
                                    Expanded(
                                      child: Text(
                                        pos.summary,
                                        style: TextStyle(fontSize: 12, color: matched ? sem.successFg : sem.chipFg),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text('${pos.quota} kadro', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                                  ],
                                ),
                              );
                            }),
                          ],
                          const SizedBox(height: 12),
                          if (job.summaryNotes != null && job.summaryNotes!.isNotEmpty)
                            ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              initiallyExpanded: job.highlights.isEmpty,
                              title: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Tam PDF Metni', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                  TextButton.icon(
                                    onPressed: () async {
                                      await Clipboard.setData(ClipboardData(text: job.summaryNotes!));
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('İlan metni panoya kopyalandı')),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.copy, size: 15),
                                    label: const Text('Kopyala'),
                                  ),
                                ],
                              ),
                              children: [
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: sem.chipBg.withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: sem.cardBorder),
                                  ),
                                  child: SelectableText(job.summaryNotes!, style: const TextStyle(height: 1.45, fontSize: 12.5)),
                                ),
                              ],
                            )
                          else
                            const Text(
                              'Not: Bu ilanın PDF dosyası görsel/taranmış biçimde olduğu için ham metin bulunmuyor; SBB Kamu İlan sayfasından inceleyebilirsiniz.',
                              style: TextStyle(fontSize: 12),
                            ),
                          const SizedBox(height: 14),
                          const Text('Başvuru Takip Durumum', style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: SavedJobStatus.values.map((st) {
                              return ChoiceChip(
                                label: Text(st.label),
                                selected: savedStatus == st,
                                onSelected: (_) => controller.updateSavedStatus(job.id, st),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                      decoration: BoxDecoration(border: Border(top: BorderSide(color: sem.cardBorder))),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => controller.toggleSaveJob(job.id),
                              icon: Icon(savedStatus != null ? Icons.bookmark : Icons.bookmark_border),
                              label: Text(savedStatus != null ? 'Kayıtlı' : 'Kaydet'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              onPressed: () async {
                                final uri = Uri.tryParse(targetUrl);
                                if (uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
                                await Clipboard.setData(ClipboardData(text: targetUrl));
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Resmî link panoya kopyalandı')),
                                  );
                                }
                              },
                              icon: const Icon(Icons.open_in_new),
                              label: Text(targetUrl.contains('kamuilan.sbb.gov.tr') ? 'SBB Kamu İlan Aç' : 'Başvuru Sayfasını Aç'),
                            ),
                          ),
                        ],
                      ),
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
      decoration: BoxDecoration(color: context.sem.chipBg, borderRadius: BorderRadius.circular(10)),
      child: Text(text, style: TextStyle(fontSize: 12, color: context.sem.chipFg, fontWeight: FontWeight.w600)),
    );
  }
}
