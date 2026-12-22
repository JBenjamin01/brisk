import 'package:brisk/src/features/maintenance/domain/service_record.dart';

/// Route paths used across the app.
abstract final class Routes {
  static const home = '/';
  static const welcome = '/welcome';
  static const household = '/household';
  static const reminders = '/reminders';
  static const settings = '/settings';
  static const carPattern = '/cars/:carId';
  static const carMaintenancePattern = '/cars/:carId/maintenance';

  /// Opened from an invitation link (`InviteLink`).
  static const joinPattern = '/join/:code';

  /// Onboarding with the join form filled in with [code].
  static String welcomeWithCode(String code) =>
      Uri(path: welcome, queryParameters: {'code': code}).toString();

  static String car(String carId) => '/cars/${Uri.encodeComponent(carId)}';

  /// Maintenance log of [carId], filtered by [kind] when given.
  static String carMaintenance(String carId, {ServiceKind? kind}) => Uri(
    path: '${car(carId)}/maintenance',
    queryParameters: kind == null ? null : {'kind': kind.name},
  ).toString();
}
