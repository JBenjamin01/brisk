import 'package:brisk/src/app/routes.dart';
import 'package:brisk/src/features/cars/presentation/car_detail_screen.dart';
import 'package:brisk/src/features/cars/presentation/home_screen.dart';
import 'package:brisk/src/features/household/application/session_controller.dart';
import 'package:brisk/src/features/household/presentation/household_screen.dart';
import 'package:brisk/src/features/household/presentation/onboarding_screen.dart';
import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/features/maintenance/presentation/maintenance_screen.dart';
import 'package:brisk/src/features/reminders/presentation/reminders_screen.dart';
import 'package:brisk/src/features/settings/presentation/settings_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final sessionChanges = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => sessionChanges.value++);

  final router = GoRouter(
    refreshListenable: sessionChanges,
    redirect: (context, state) {
      final inHousehold =
          ref.read(sessionProvider).value?.isInHousehold ?? false;
      final onboarding = state.matchedLocation == Routes.welcome;
      final invitedTo = state.pathParameters['code'];
      if (invitedTo != null) {
        // An invitation link: join with it, or show the household this phone
        // is already in (it has to leave that one first).
        return inHousehold
            ? Routes.household
            : Routes.welcomeWithCode(invitedTo);
      }
      if (!inHousehold) return onboarding ? null : Routes.welcome;
      return onboarding ? Routes.home : null;
    },
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: Routes.welcome,
        builder: (context, state) =>
            OnboardingScreen(initialCode: state.uri.queryParameters['code']),
      ),
      GoRoute(
        path: Routes.joinPattern,
        // Always redirected; see above.
        builder: (context, state) => const SizedBox.shrink(),
      ),
      GoRoute(
        path: Routes.household,
        builder: (context, state) => const HouseholdScreen(),
      ),
      GoRoute(
        path: Routes.reminders,
        builder: (context, state) => const RemindersScreen(),
      ),
      GoRoute(
        path: Routes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: Routes.carPattern,
        builder: (context, state) =>
            CarDetailScreen(carId: state.pathParameters['carId']!),
      ),
      GoRoute(
        path: Routes.carMaintenancePattern,
        builder: (context, state) => MaintenanceScreen(
          carId: state.pathParameters['carId']!,
          kind: ServiceKind.values
              .asNameMap()[state.uri.queryParameters['kind']],
        ),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    sessionChanges.dispose();
  });
  return router;
});
