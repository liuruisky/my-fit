import 'package:flutter_test/flutter_test.dart';
import 'package:myfit/timing/workout_clock.dart';

void main() {
  const clock = WorkoutClock();
  final started = DateTime(2026, 12, 28, 19, 0, 0);

  test('elapsed time comes from timestamps and pauses', () {
    final elapsed = clock.elapsedSec(
      startedAt: started,
      now: started.add(const Duration(minutes: 10)),
      pausedAccumulatedSec: 60,
    );
    expect(elapsed, 540);
  });

  test('current pause is excluded from elapsed time', () {
    final elapsed = clock.elapsedSec(
      startedAt: started,
      now: started.add(const Duration(minutes: 10)),
      pausedAccumulatedSec: 0,
      pauseStartedAt: started.add(const Duration(minutes: 8)),
    );
    expect(elapsed, 480);
  });

  test('countdown remaining never goes negative', () {
    expect(clock.remainingCountdownSec(targetSec: 60, elapsedSec: 75), 0);
    expect(clock.countdownFinished(targetSec: 60, elapsedSec: 60), isTrue);
  });
}
