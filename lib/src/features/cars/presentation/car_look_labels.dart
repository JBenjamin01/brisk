import 'package:brisk/src/features/cars/domain/car_look.dart';
import 'package:brisk/src/l10n/l10n.dart';

/// Name of [type] in the current language.
String carTypeLabel(AppLocalizations l10n, CarType type) => switch (type) {
  CarType.sedan => l10n.carTypeSedan,
  CarType.hatchback => l10n.carTypeHatchback,
  CarType.suv => l10n.carTypeSuv,
  CarType.pickup => l10n.carTypePickup,
  CarType.van => l10n.carTypeVan,
  CarType.motorcycle => l10n.carTypeMotorcycle,
};

/// Name of [color] in the current language.
String carColorLabel(AppLocalizations l10n, CarColor color) => switch (color) {
  CarColor.white => l10n.carColorWhite,
  CarColor.silver => l10n.carColorSilver,
  CarColor.gray => l10n.carColorGray,
  CarColor.black => l10n.carColorBlack,
  CarColor.red => l10n.carColorRed,
  CarColor.wine => l10n.carColorWine,
  CarColor.orange => l10n.carColorOrange,
  CarColor.yellow => l10n.carColorYellow,
  CarColor.green => l10n.carColorGreen,
  CarColor.blue => l10n.carColorBlue,
  CarColor.navy => l10n.carColorNavy,
  CarColor.beige => l10n.carColorBeige,
  CarColor.brown => l10n.carColorBrown,
};
