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

  static String carMaintenance(String carId) => '${car(carId)}/maintenance';
}
