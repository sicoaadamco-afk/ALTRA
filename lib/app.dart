import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/reminders.dart';
import 'core/theme.dart';
import 'data/models.dart';
import 'state/app_cubit.dart';
import 'state/app_data.dart';
import 'ui/screens/dashboard_screen.dart';
import 'ui/screens/exercise_detail_screen.dart';
import 'ui/screens/fuel_screen.dart';
import 'ui/screens/library_screen.dart';
import 'ui/screens/muay_thai_screen.dart';
import 'ui/screens/onboarding_screen.dart';
import 'ui/screens/plan_screen.dart';
import 'ui/screens/prepare_screen.dart';
import 'ui/screens/progress_screen.dart';
import 'ui/screens/routine_screen.dart';
import 'ui/screens/settings_screen.dart';
import 'ui/workout/workout_flow.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();

class StrongerApp extends StatefulWidget {
  const StrongerApp({super.key});

  @override
  State<StrongerApp> createState() => _StrongerAppState();
}

class _StrongerAppState extends State<StrongerApp> {
  late final AppCubit _cubit = context.read<AppCubit>();
  late final _refresh = _StreamListenable(_cubit.stream);
  late final GoRouter _router = buildRouter(_cubit, _refresh);
  late final Reminders _reminders = Reminders(_cubit, messengerKey)..start();

  @override
  void dispose() {
    _reminders.stop();
    _refresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocSelector<AppCubit, AppData, bool>(
    selector: (d) => d.settings.dark,
    builder: (context, dark) => MaterialApp.router(
      title: 'STRONGER',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      routerConfig: _router,
    ),
  );
}

class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> s) {
    _sub = s.listen((_) => notifyListeners());
  }
  late final StreamSubscription<Object?> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}

class Dest {
  const Dest(this.path, this.label, this.icon, this.selectedIcon);
  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const destinations = [
  Dest('/', 'Dashboard', Icons.space_dashboard_outlined, Icons.space_dashboard),
  Dest('/plan', 'My Workout Plan', Icons.calendar_month_outlined, Icons.calendar_month),
  Dest('/library', 'Exercise Library', Icons.fitness_center_outlined, Icons.fitness_center),
  Dest('/muay-thai', 'Muay Thai Basics', Icons.sports_mma_outlined, Icons.sports_mma),
  Dest('/prepare', 'Prepare & Recover', Icons.self_improvement_outlined, Icons.self_improvement),
  Dest('/fuel', 'Fuel & Hydrate', Icons.water_drop_outlined, Icons.water_drop),
  Dest('/progress', 'Progress Tracker', Icons.insights_outlined, Icons.insights),
  Dest('/settings', 'Settings', Icons.settings_outlined, Icons.settings),
];

GoRouter buildRouter(AppCubit cubit, Listenable refresh, {String initial = '/'}) => GoRouter(
  initialLocation: initial,
  refreshListenable: refresh,
  redirect: (context, state) {
    final onboarded = cubit.state.profile.onboarded;
    final atOnboarding = state.matchedLocation == '/onboarding';
    if (!onboarded && !atOnboarding) return '/onboarding';
    if (onboarded && atOnboarding) return '/';
    return null;
  },
  routes: [
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
    GoRoute(
      path: '/workout',
      builder: (_, s) => WorkoutFlow(
        type: switch (s.uri.queryParameters['type']) {
          final t? => DayType.values.where((d) => d.name == t).firstOrNull,
          null => null,
        },
        checkInOnly: s.uri.queryParameters['checkin'] == '1',
      ),
    ),
    GoRoute(
      path: '/routine/:kind',
      builder: (_, s) => RoutineScreen(kind: s.pathParameters['kind']!, focus: s.uri.queryParameters['focus']),
    ),
    GoRoute(
      path: '/exercise/:id',
      builder: (_, s) => ExerciseDetailScreen(id: s.pathParameters['id']!),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/', builder: (_, _) => const DashboardScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/plan', builder: (_, _) => const PlanScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/library', builder: (_, _) => const LibraryScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/muay-thai', builder: (_, _) => const MuayThaiScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/prepare', builder: (_, _) => const PrepareScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/fuel', builder: (_, _) => const FuelScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/progress', builder: (_, _) => const ProgressScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen())],
        ),
      ],
    ),
  ],
);

/// Navigation: a side rail with all sections on wide screens, a bottom bar
/// with the most-used sections plus "More" on phones.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _bottom = [0, 1, 2, 5, 6];

  void _go(int index) => shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final scheme = Theme.of(context).colorScheme;
    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              extended: MediaQuery.sizeOf(context).width >= 1180,
              minExtendedWidth: 230,
              selectedIndex: shell.currentIndex,
              onDestinationSelected: _go,
              leading: Padding(
                padding: const EdgeInsets.fromLTRB(8, 18, 8, 18),
                child: Text(
                  'STRONGER',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(letterSpacing: 3, fontWeight: FontWeight.w900),
                ),
              ),
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(icon: Icon(d.icon), selectedIcon: Icon(d.selectedIcon), label: Text(d.label)),
              ],
            ),
            VerticalDivider(width: 1, color: scheme.outlineVariant),
            Expanded(child: shell),
          ],
        ),
      );
    }
    final inBottom = _bottom.indexOf(shell.currentIndex);
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: inBottom >= 0 ? inBottom : 5,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (i) {
          if (i < 5) {
            _go(_bottom[i]);
          } else {
            _more(context);
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.space_dashboard_outlined),
            selectedIcon: Icon(Icons.space_dashboard),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Plan',
          ),
          const NavigationDestination(
            icon: Icon(Icons.fitness_center_outlined),
            selectedIcon: Icon(Icons.fitness_center),
            label: 'Library',
          ),
          const NavigationDestination(icon: Icon(Icons.water_drop_outlined), selectedIcon: Icon(Icons.water_drop), label: 'Fuel'),
          const NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Progress'),
          const NavigationDestination(icon: Icon(Icons.menu), label: 'More'),
        ],
      ),
    );
  }

  void _more(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final i in [3, 4, 7])
              ListTile(
                leading: Icon(destinations[i].icon),
                title: Text(destinations[i].label),
                selected: shell.currentIndex == i,
                onTap: () {
                  Navigator.pop(c);
                  _go(i);
                },
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
