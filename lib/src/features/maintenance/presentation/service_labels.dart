import 'package:brisk/src/features/maintenance/domain/service_record.dart';
import 'package:brisk/src/l10n/l10n.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

String serviceKindLabel(AppLocalizations l10n, ServiceKind kind) =>
    switch (kind) {
      ServiceKind.fuel => l10n.serviceFuel,
      ServiceKind.oil => l10n.serviceOil,
      ServiceKind.brakeFluid => l10n.serviceBrakeFluid,
      ServiceKind.coolant => l10n.serviceCoolant,
      ServiceKind.tires => l10n.serviceTires,
      ServiceKind.battery => l10n.serviceBattery,
      ServiceKind.wash => l10n.serviceWash,
      ServiceKind.inspection => l10n.serviceInspection,
      ServiceKind.other => l10n.serviceOther,
    };

IconData serviceKindIcon(ServiceKind kind) => switch (kind) {
  ServiceKind.fuel => Icons.local_gas_station_outlined,
  ServiceKind.oil => Icons.oil_barrel_outlined,
  ServiceKind.brakeFluid => Icons.water_drop_outlined,
  ServiceKind.coolant => Icons.ac_unit,
  ServiceKind.tires => Icons.tire_repair,
  ServiceKind.battery => Icons.battery_charging_full,
  ServiceKind.wash => Icons.local_car_wash_outlined,
  ServiceKind.inspection => Icons.fact_check_outlined,
  ServiceKind.other => Icons.build_outlined,
};

/// "45,300 km" / "45.300 km".
String formatKm(int km, AppLocalizations l10n) =>
    l10n.serviceKm(NumberFormat.decimalPattern(l10n.localeName).format(km));

/// "120", "120.50" / "120,50": no currency, the household knows its own.
String formatCost(double cost, AppLocalizations l10n) =>
    NumberFormat.decimalPatternDigits(
      locale: l10n.localeName,
      decimalDigits: cost == cost.roundToDouble() ? 0 : 2,
    ).format(cost);

/// "Mar 12, 2026".
String formatServiceDate(DateTime date, AppLocalizations l10n) =>
    DateFormat.yMMMd(l10n.localeName).format(date);
