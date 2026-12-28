/// Workout duration is always derived from timestamps, never from a ticking
/// counter. Returning to the app after lock or process death stays accurate.
class WorkoutClock {
  const WorkoutClock();

  int elapsedSec({
    required DateTime startedAt,
    required DateTime now,
    required int pausedAccumulatedSec,
    DateTime? pauseStartedAt,
    DateTime? endedAt,
  }) {
    final end = endedAt ?? now;
    var paused = pausedAccumulatedSec;
    if (pauseStartedAt != null && endedAt == null) {
      paused += end.difference(pauseStartedAt).inSeconds;
    }
    final raw = end.difference(startedAt).inSeconds - paused;
    return raw < 0 ? 0 : raw;
  }

  int remainingCountdownSec({
    required int targetSec,
    required int elapsedSec,
  }) {
    final left = targetSec - elapsedSec;
    return left < 0 ? 0 : left;
  }

  bool countdownFinished({
    required int targetSec,
    required int elapsedSec,
  }) =>
      elapsedSec >= targetSec;
}
