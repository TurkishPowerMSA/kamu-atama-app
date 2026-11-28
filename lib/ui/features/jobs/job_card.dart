import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/use_cases/eligibility_matcher.dart';
import '../../core/theme/app_theme.dart';

/// Ana Sayfa, İlanlar (Liste) ve Web Izgarası tarafından paylaşılan taşmayan ilan kartı.
class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.result,
    required this.isSaved,
    required this.onTap,
    required this.onToggleSave,
  });

  final MatchResult result;
  final bool isSaved;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    final job = result.job;
    final sem = context.sem;
    final days = job.daysLeft();
    final daysText = days == 0
        ? 'Bugün son gün'
        : (days > 0 ? '$days gün kaldı' : 'Süresi doldu');

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InstitutionAvatar(
                        name: job.institutionName,
                        logoUrl: job.institutionLogoUrl,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${job.institutionName} · ${job.locationLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StatusBadge(status: result.status),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _MetaPill('${job.quotaCount} kadro'),
                      _MetaPill(daysText, highlight: days >= 0 && days <= 2),
                      _MetaPill(job.kpssSummaryLabel),
                      if (job.hasInterview != null) _MetaPill(job.interviewLabel),
                      if (job.positions.isNotEmpty)
                        _MetaPill('${job.positions.length} alt kadro'),
                    ],
                  ),
                  if (result.missingReasons.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Eksik: ${result.missingReasons.join(', ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: sem.warnFg),
                    ),
                  ],
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        job.educationLevels
                            .map((e) => e.label.split(' ').first)
                            .toSet()
                            .join(' / '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: isSaved ? 'Kaydı kaldır' : 'Kaydet',
                          onPressed: onToggleSave,
                          icon: Icon(
                            isSaved ? Icons.bookmark : Icons.bookmark_border,
                            size: 20,
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, size: 14),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InstitutionAvatar extends StatelessWidget {
  const _InstitutionAvatar({required this.name, this.logoUrl});
  final String name;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'K';
    final fallback = CircleAvatar(
      radius: 18,
      backgroundColor: context.sem.chipBg,
      foregroundColor: context.sem.chipFg,
      child: Text(letter, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
    if (logoUrl == null || logoUrl!.isEmpty) return fallback;
    var resolvedUrl = logoUrl!;
    if (kIsWeb && resolvedUrl.contains('kamuilan.sbb.gov.tr/ilan_dosyalar/logolar/')) {
      final fname = Uri.tryParse(resolvedUrl)?.pathSegments.lastOrNull;
      if (fname != null && fname.isNotEmpty) {
        resolvedUrl = '/logos/$fname';
      }
    }

    return ClipOval(
      child: Image.network(
        resolvedUrl,
        width: 36,
        height: 36,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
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
  const _MetaPill(this.text, {this.highlight = false});
  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final sem = context.sem;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: highlight ? sem.dangerBg : sem.chipBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: highlight ? sem.dangerFg : sem.chipFg,
        ),
      ),
    );
  }
}
