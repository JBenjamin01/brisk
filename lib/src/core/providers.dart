import 'package:brisk/src/core/clock.dart';
import 'package:brisk/src/core/ids.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Current time source. Override with a `FixedClock` in tests.
final clockProvider = Provider<Clock>((ref) => const SystemClock());

final idGeneratorProvider = Provider<IdGenerator>((ref) => RandomIdGenerator());
