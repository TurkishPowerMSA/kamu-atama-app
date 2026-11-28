import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'app_state.dart';
import '../features/admin/admin_screen.dart';
import '../features/auth/auth_sheet.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/home/home_screen.dart';
import '../features/jobs/jobs_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/profile/profile_wizard_screen.dart';

/// Mobil (NavigationBar + Onboarding) ve Web (doğrudan ilan akışı + NavigationRail) kabuğu.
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

        // Web ziyaretçileri giriş animasyonu/sihirbazı görmeden doğrudan ilanları görür.
        if (!kIsWeb && !controller.profile.onboardingDone) {
          return OnboardingScreen(controller: controller);
        }

        final isAdmin = controller.session?.isAdmin ?? false;
        final safeTab = (!isAdmin && controller.currentTab > 3)
            ? (kIsWeb ? 1 : 0)
            : controller.currentTab;

        final currentPage = switch (safeTab) {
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
          3 => KeyedSubtree(
              key: const ValueKey(3),
              child: ProfileWizardScreen(controller: controller),
            ),
          _ => KeyedSubtree(
              key: const ValueKey(4),
              child: AdminScreen(controller: controller),
            ),
        };

        final body = kIsWeb
            ? currentPage
            : AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: currentPage,
              );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktopWeb = constraints.maxWidth >= 900;
            if (isDesktopWeb) {
              final extended = constraints.maxWidth >= 1150;
              final isDark = Theme.of(context).brightness == Brightness.dark;
              return Scaffold(
                body: SafeArea(
                  child: Row(
                    children: [
                      NavigationRail(
                        extended: extended,
                        selectedIndex: safeTab,
                        onDestinationSelected: controller.setTab,
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.account_balance,
                                color: Theme.of(context).colorScheme.primary,
                                size: 28,
                              ),
                              if (extended) ...[
                                const SizedBox(width: 8),
                                const Text(
                                  'Kamu Atama',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        trailing: Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: isDark ? 'Açık Tema' : 'Koyu Tema',
                                    onPressed: () => controller.toggleDarkMode(
                                      Theme.of(context).brightness,
                                    ),
                                    icon: Icon(
                                      isDark ? Icons.light_mode : Icons.dark_mode,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  extended
                                      ? FilledButton.tonalIcon(
                                          onPressed: () =>
                                              showAuthSheet(context, controller),
                                          icon: Icon(
                                            controller.isSignedIn
                                                ? Icons.verified_user
                                                : Icons.login,
                                            size: 18,
                                          ),
                                          label: Text(
                                            controller.isSignedIn
                                                ? 'Hesabım'
                                                : 'Giriş Yap',
                                          ),
                                        )
                                      : IconButton(
                                          tooltip: controller.isSignedIn
                                              ? controller.session!.email
                                              : 'Giriş Yap',
                                          onPressed: () =>
                                              showAuthSheet(context, controller),
                                          icon: Icon(
                                            controller.isSignedIn
                                                ? Icons.verified_user
                                                : Icons.login,
                                          ),
                                        ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        destinations: [
                          const NavigationRailDestination(
                            icon: Icon(Icons.home_outlined),
                            selectedIcon: Icon(Icons.home),
                            label: Text('Ana Sayfa'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.work_outline),
                            selectedIcon: Icon(Icons.work),
                            label: Text('İlanlar'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.calendar_month_outlined),
                            selectedIcon: Icon(Icons.calendar_month),
                            label: Text('Takvim'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.person_outline),
                            selectedIcon: Icon(Icons.person),
                            label: Text('Profil'),
                          ),
                          if (isAdmin)
                            const NavigationRailDestination(
                              icon: Icon(Icons.admin_panel_settings_outlined),
                              selectedIcon: Icon(Icons.admin_panel_settings),
                              label: Text('Yönetim'),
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
                selectedIndex: safeTab,
                onDestinationSelected: controller.setTab,
                destinations: [
                  const NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Ana Sayfa',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.work_outline),
                    selectedIcon: Icon(Icons.work),
                    label: 'İlanlar',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month),
                    label: 'Takvim',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Profil',
                  ),
                  if (isAdmin)
                    const NavigationDestination(
                      icon: Icon(Icons.admin_panel_settings_outlined),
                      selectedIcon: Icon(Icons.admin_panel_settings),
                      label: 'Yönetim',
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
