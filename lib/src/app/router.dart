import 'package:brisk/src/app/routes.dart';
import 'package:brisk/src/features/cars/presentation/car_detail_screen.dart';
import 'package:brisk/src/features/cars/presentation/home_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: Routes.carPattern,
        builder: (context, state) =>
            CarDetailScreen(carId: state.pathParameters['carId']!),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
