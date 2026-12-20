/// Source of the current time.
///
/// All date logic reads time through a [Clock] so tests can freeze it.
abstract interface class Clock {
  DateTime now();
}

/// Clock backed by the system time.
final class SystemClock implements Clock {
  const new();

  @override
  DateTime now() => DateTime.now();
}

/// Clock that always returns [current]. Intended for tests.
final class FixedClock implements Clock {
  new(this.current);

  DateTime current;

  @override
  DateTime now() => current;

  void advance(Duration duration) => current = current.add(duration);
}
