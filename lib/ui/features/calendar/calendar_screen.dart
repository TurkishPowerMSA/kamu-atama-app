import 'package:material_ui/material_ui.dart';
import '../../../domain/use_cases/eligibility_matcher.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../jobs/job_detail_sheet.dart';

/// Günlere göre ilanlar (kırmızı: son gün, yeşil: yeni yayımlanan) + kayıtlı takip listesi.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _selectedDay = _stripTime(DateTime.now());

  static DateTime _stripTime(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final sem = context.sem;
        final cs = Theme.of(context).colorScheme;
        final today = _stripTime(DateTime.now());
        final days = List.generate(7, (i) => today.add(Duration(days: i - 2)));
        final all = widget.controller.matchResults;

        final closingToday = all
            .where((m) => _sameDay(m.job.applicationEnd, _selectedDay))
            .toList();
        final publishedToday = all
            .where((m) => _sameDay(m.job.publishDate, _selectedDay))
            .toList();

        final savedEntries = all
            .where((m) => widget.controller.savedJobs.containsKey(m.job.id))
            .toList();

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Text(
                  'Günlere Göre İlanlar',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: days.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final day = days[i];
                      final isSel = _sameDay(day, _selectedDay);
                      final hasEnd =
                          all.any((m) => _sameDay(m.job.applicationEnd, day));
                      final hasPub =
                          all.any((m) => _sameDay(m.job.publishDate, day));

                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() => _selectedDay = day),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 64,
                          decoration: BoxDecoration(
                            color: isSel
                                ? cs.primary
                                : Theme.of(context).cardTheme.color,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSel ? cs.primary : sem.cardBorder,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _sameDay(day, today)
                                    ? 'Bugün'
                                    : '${day.day}/${day.month}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isSel ? cs.onPrimary : null,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (hasEnd)
                                    Container(
                                      width: 7,
                                      height: 7,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: Colors.redAccent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  if (hasPub)
                                    Container(
                                      width: 7,
                                      height: 7,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF10B981),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '🔴 ${closingToday.length} son gün  ·  🟢 ${publishedToday.length} yayımlandı',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (closingToday.isEmpty && publishedToday.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Seçili gün için son başvuru veya yeni ilan kaydı yok.',
                      ),
                    ),
                  ),
                ...closingToday.map(
                  (m) => _TimelineItem(
                    result: m,
                    badgeText: 'Son Başvuru Günü',
                    bg: sem.dangerBg,
                    fg: sem.dangerFg,
                    onTap: () =>
                        showJobDetailSheet(context, widget.controller, m),
                  ),
                ),
                ...publishedToday.map(
                  (m) => _TimelineItem(
                    result: m,
                    badgeText: 'Yeni Yayımlandı',
                    bg: sem.successBg,
                    fg: sem.successFg,
                    onTap: () =>
                        showJobDetailSheet(context, widget.controller, m),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Kayıtlı ve Başvurulan İlanlarım (${savedEntries.length})',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (savedEntries.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Henüz kaydettiğin bir ilan yok.'),
                    ),
                  )
                else
                  ...savedEntries.map((m) {
                    final st = widget.controller.savedJobs[m.job.id]!;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(
                          m.job.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle:
                            Text('${m.job.institutionName} · ${st.label}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () =>
                            showJobDetailSheet(context, widget.controller, m),
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({
    required this.result,
    required this.badgeText,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final MatchResult result;
  final String badgeText;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        title: Text(
          result.job.institutionName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text('${result.job.title} · ${result.job.quotaCount} kadro'),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            badgeText,
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}
