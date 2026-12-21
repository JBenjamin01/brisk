/// Route paths used across the app.
abstract final class Routes {
  static const home = '/';
  static const carPattern = '/cars/:carId';

  static String car(String carId) => '/cars/${Uri.encodeComponent(carId)}';
}
