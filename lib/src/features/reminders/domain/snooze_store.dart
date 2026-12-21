/// Device-local "remind me later" choices: the moment each car should be
/// reminded again.
abstract interface class SnoozeStore {
  /// Snoozes that have not fired yet at [now], by car id.
  Future<Map<String, DateTime>> load(DateTime now);

  /// Reminds about [carId] again at [until], replacing an earlier snooze.
  Future<void> snooze(String carId, DateTime until);
}
