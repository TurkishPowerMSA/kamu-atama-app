import 'package:material_ui/material_ui.dart';
import '../../../core/constants/turkey_cities.dart';
import '../../../domain/models/user_profile.dart';
import 'jobs_screen.dart';

/// Geniş Web ekranlarında sol tarafta duran sabit filtre yan çubuğu.
class JobsFilterSidebar extends StatelessWidget {
  const JobsFilterSidebar({
    super.key,
    required this.deadlineFilter,
    required this.selectedEducation,
    required this.onlyKpssFree,
    required this.onlyNoInterview,
    required this.selectedCityCode,
    required this.onClear,
    required this.onDeadlineChanged,
    required this.onEducationChanged,
    required this.onKpssFreeChanged,
    required this.onNoInterviewChanged,
    required this.onOpenCityPicker,
  });

  final DeadlineFilter deadlineFilter;
  final EducationLevel? selectedEducation;
  final bool onlyKpssFree;
  final bool onlyNoInterview;
  final int? selectedCityCode;
  final VoidCallback onClear;
  final ValueChanged<DeadlineFilter> onDeadlineChanged;
  final ValueChanged<EducationLevel?> onEducationChanged;
  final ValueChanged<bool> onKpssFreeChanged;
  final ValueChanged<bool> onNoInterviewChanged;
  final VoidCallback onOpenCityPicker;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Filtreler', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            TextButton(onPressed: onClear, child: const Text('Temizle')),
          ],
        ),
        const Divider(),
        const Text('Son Başvuru', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 6),
        ...DeadlineFilter.values.map((f) {
          final selected = deadlineFilter == f;
          return ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 20,
              color: selected ? Theme.of(context).colorScheme.primary : null,
            ),
            title: Text(switch (f) {
              DeadlineFilter.all => 'Hepsi',
              DeadlineFilter.today => 'Bugün kapananlar',
              DeadlineFilter.within7Days => '7 gün içinde kapananlar',
            }),
            onTap: () => onDeadlineChanged(f),
          );
        }),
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
                  selected: selectedEducation == e,
                  onSelected: (_) => onEducationChanged(selectedEducation == e ? null : e),
                ),
              )
              .toList(),
        ),
        const Divider(),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text("Sadece KPSS'siz"),
          value: onlyKpssFree,
          onChanged: onKpssFreeChanged,
        ),
        SwitchListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text('Sadece Mülakatsız'),
          value: onlyNoInterview,
          onChanged: onNoInterviewChanged,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onOpenCityPicker,
          icon: const Icon(Icons.location_city_outlined, size: 18),
          label: Text(
            selectedCityCode == null ? 'İl Seç (Tümü)' : turkeyCities[selectedCityCode!]!,
          ),
        ),
      ],
    );
  }
}
