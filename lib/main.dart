import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meal_time/core/providers/app_providers.dart';
import 'package:meal_time/core/theme/app_colors.dart';
import 'package:meal_time/core/theme/app_theme.dart';
import 'package:meal_time/features/onboarding/presentation/onboarding_screen.dart';
import 'package:meal_time/features/plan/presentation/routine_screen.dart';
import 'package:meal_time/features/progress/presentation/progress_screen.dart';
import 'package:meal_time/features/today/presentation/today_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MealTimeApp()));
}

class MealTimeApp extends ConsumerWidget {
  const MealTimeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final profile = profileAsync.asData?.value;
    final isDarkMode = profile?.isDarkMode ?? false;

    final Widget home = profileAsync.when(
      loading: () => const _BootstrapLoadingScreen(),
      error: (_, _) => const OnboardingScreen(),
      data: (userProfile) {
        if (userProfile == null || !userProfile.onboardingCompleted) {
          return OnboardingScreen(initialProfile: userProfile);
        }
        return const _HomeShell();
      },
    );

    return MaterialApp(
      title: 'Meal Time',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: home,
    );
  }
}

class _BootstrapLoadingScreen extends StatelessWidget {
  const _BootstrapLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}

class _HomeShell extends ConsumerWidget {
  const _HomeShell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(appBootstrapProvider);

    final currentTab = ref.watch(selectedTabProvider);
    final semantic = context.semanticColors;

    return Scaffold(
      body: IndexedStack(
        index: currentTab,
        children: const [
          TodayScreen(),
          RoutineScreen(),
          ProgressScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: semantic.border, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: currentTab,
          onDestinationSelected: (index) {
            ref.read(selectedTabProvider.notifier).setTab(index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today_rounded),
              label: 'Today',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_note_outlined),
              selectedIcon: Icon(Icons.event_note_rounded),
              label: 'Routine',
            ),
            NavigationDestination(
              icon: Icon(Icons.show_chart_rounded),
              selectedIcon: Icon(Icons.insights_rounded),
              label: 'Progress',
            ),
          ],
        ),
      ),
    );
  }
}
