/// Route paths used across the app.
abstract final class Routes {
  static const home = '/';
  static const welcome = '/welcome';
  static const household = '/household';
  static const reminders = '/reminders';
  static const settings = '/settings';
  static const carPattern = '/cars/:carId';

  static String car(String carId) => '/cars/${Uri.encodeComponent(carId)}';
}
