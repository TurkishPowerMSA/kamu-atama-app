import 'package:material_ui/material_ui.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';

/// İlk açılışta gösterilen 3 adımlı şık tanıtım ekranı.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageCtrl = PageController();
  int _page = 0;

  static const _slides = [
    (
      icon: Icons.verified_user_outlined,
      title: 'Sana Özel Akıllı Eşleştirme',
      desc:
          'Yaş, boy, kilo, KPSS puanı, ehliyet ve belgelerini bir kez gir; sadece sana uyan veya tek eksiği kalan ilanları anında gör.',
    ),
    (
      icon: Icons.account_balance_outlined,
      title: 'Tüm Resmî Kamu İlanları Tek Yerde',
      desc:
          'Bakanlık, belediye, üniversite, KPSS\'li, KPSS\'siz ve mülakatsız alımları doğrudan resmî PDF ve kaynak bağlantısıyla incele.',
    ),
    (
      icon: Icons.devices_outlined,
      title: 'Web, Android ve iOS Tek Kimlik',
      desc:
          'Ücretsiz, reklamsız ve sınırsız. Kayıtlı ilanların, başvuru takibin ve filtre alarmların tüm cihazlarınla uyumlu çalışır.',
    ),
  ];

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish({required int targetTab}) async {
    await widget.controller.completeOnboarding(targetTab: targetTab);
  }

  @override
  Widget build(BuildContext context) {
    final sem = context.sem;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _finish(targetTab: 0),
                    child: const Text('Atla'),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageCtrl,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _page = i),
                    itemBuilder: (context, index) {
                      final s = _slides[index];
                      return Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 108,
                              height: 108,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [sem.heroStart, sem.heroEnd],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(s.icon, size: 50, color: Colors.white),
                            ),
                            const SizedBox(height: 32),
                            Text(
                              s.title,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              s.desc,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(height: 1.5),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _slides.length,
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _page == i ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _page == i ? cs.primary : sem.cardBorder,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: () {
                            if (_page < _slides.length - 1) {
                              _pageCtrl.nextPage(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeOutCubic,
                              );
                            } else {
                              _finish(targetTab: 3);
                            }
                          },
                          child: Text(
                            _page < _slides.length - 1
                                ? 'Devam Et'
                                : 'Profilimi Kur ve Başla',
                          ),
                        ),
                      ),
                      if (_page == _slides.length - 1) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: () => _finish(targetTab: 0),
                          child: const Text('Şimdi İlanlara Göz At'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
