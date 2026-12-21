import 'package:brisk/src/features/cars/domain/car_schedule.dart';
import 'package:material_ui/material_ui.dart';

/// Brand colors and theme configuration.
abstract final class BriskTheme {
  /// Spark orange: the brand seed color.
  static const seed = Color(0xFFE4572E);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    // Fidelity keeps the primary close to the brand orange instead of the
    // muted tone the default tonal-spot variant derives from it.
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
    final isDark = brightness == Brightness.dark;

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      extensions: [if (isDark) UrgencyColors.dark else UrgencyColors.light],
    );
  }
}

/// Colors that communicate how urgent a car is.
@immutable
final class UrgencyColors extends ThemeExtension<UrgencyColors> {
  const new({
    required this.overdue,
    required this.dueToday,
    required this.upcoming,
  });

  static const light = UrgencyColors(
    overdue: Color(0xFFC62828),
    dueToday: Color(0xFFE65100),
    upcoming: Color(0xFF2E7D32),
  );

  static const dark = UrgencyColors(
    overdue: Color(0xFFFF8A80),
    dueToday: Color(0xFFFFB74D),
    upcoming: Color(0xFF81C784),
  );

  final Color overdue;
  final Color dueToday;
  final Color upcoming;

  Color of(CarUrgency urgency) => switch (urgency) {
    CarUrgency.neverStarted || CarUrgency.overdue => overdue,
    CarUrgency.dueToday => dueToday,
    CarUrgency.upcoming => upcoming,
  };

  @override
  UrgencyColors copyWith({Color? overdue, Color? dueToday, Color? upcoming}) =>
      UrgencyColors(
        overdue: overdue ?? this.overdue,
        dueToday: dueToday ?? this.dueToday,
        upcoming: upcoming ?? this.upcoming,
      );

  @override
  UrgencyColors lerp(UrgencyColors? other, double t) {
    if (other == null) return this;
    return UrgencyColors(
      overdue: Color.lerp(overdue, other.overdue, t)!,
      dueToday: Color.lerp(dueToday, other.dueToday, t)!,
      upcoming: Color.lerp(upcoming, other.upcoming, t)!,
    );
  }
}

extension UrgencyColorsX on BuildContext {
  UrgencyColors get urgencyColors =>
      Theme.of(this).extension<UrgencyColors>() ?? UrgencyColors.light;
}
