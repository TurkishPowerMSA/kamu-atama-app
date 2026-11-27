import 'package:material_ui/material_ui.dart';
import 'app_state.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/home/home_screen.dart';
import '../features/jobs/jobs_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/profile/profile_wizard_screen.dart';

/// Mobil (NavigationBar) ve Web/Masaüstü (NavigationRail + animasyonlu geçiş) uyumlu kabuk.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (controller.errorMessage != null && controller.jobs.isEmpty) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(controller.errorMessage!),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: controller.init,
                      child: const Text('Tekrar Dene'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (!controller.profile.onboardingDone) {
          return OnboardingScreen(controller: controller);
        }

        final currentPage = switch (controller.currentTab) {
          0 => KeyedSubtree(
              key: const ValueKey(0),
              child: HomeScreen(controller: controller),
            ),
          1 => KeyedSubtree(
              key: const ValueKey(1),
              child: JobsScreen(controller: controller),
            ),
          2 => KeyedSubtree(
              key: const ValueKey(2),
              child: CalendarScreen(controller: controller),
            ),
          _ => KeyedSubtree(
              key: const ValueKey(3),
              child: ProfileWizardScreen(controller: controller),
            ),
        };

        final body = AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: currentPage,
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktopWeb = constraints.maxWidth >= 900;
            if (isDesktopWeb) {
              return Scaffold(
                body: SafeArea(
                  child: Row(
                    children: [
                      NavigationRail(
                        extended: constraints.maxWidth >= 1150,
                        selectedIndex: controller.currentTab,
                        onDestinationSelected: controller.setTab,
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Icon(
                            Icons.account_balance,
                            color: Theme.of(context).colorScheme.primary,
                            size: 28,
                          ),
                        ),
                        destinations: const [
                          NavigationRailDestination(
                            icon: Icon(Icons.home_outlined),
                            selectedIcon: Icon(Icons.home),
                            label: Text('Ana Sayfa'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.work_outline),
                            selectedIcon: Icon(Icons.work),
                            label: Text('İlanlar'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.calendar_month_outlined),
                            selectedIcon: Icon(Icons.calendar_month),
                            label: Text('Takvim'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.person_outline),
                            selectedIcon: Icon(Icons.person),
                            label: Text('Profil'),
                          ),
                        ],
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(child: body),
                    ],
                  ),
                ),
              );
            }

            return Scaffold(
              body: SafeArea(child: body),
              bottomNavigationBar: NavigationBar(
                selectedIndex: controller.currentTab,
                onDestinationSelected: controller.setTab,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Ana Sayfa',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.work_outline),
                    selectedIcon: Icon(Icons.work),
                    label: 'İlanlar',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month),
                    label: 'Takvim',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Profil',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
