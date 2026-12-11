import 'dart:math';

/// Shared bandwidth limiter. Concurrent workers reserve capacity before waiting.
class TokenBucket {
  int targetBytesPerSec;
  double _tokens = 0;
  final Stopwatch _clock = Stopwatch()..start();
  int _lastRefill = 0;

  TokenBucket({this.targetBytesPerSec = 0});

  bool get isUnlimited => targetBytesPerSec <= 0;

  void updateRate(int newTargetBytesPerSec) {
    if (newTargetBytesPerSec == targetBytesPerSec) return;
    targetBytesPerSec = newTargetBytesPerSec;
    _tokens = 0;
    _lastRefill = _clock.elapsedMicroseconds;
  }

  Future<void> consume(int bytes) async {
    if (isUnlimited || bytes <= 0) return;
    final now = _clock.elapsedMicroseconds;
    final refill = targetBytesPerSec * (now - _lastRefill) / 1000000;
    _lastRefill = now;

    // Negative tokens reserve future bandwidth. Parallel reservations add to
    // the same debt, so workers cannot all spend the same future tokens.
    _tokens = min(targetBytesPerSec.toDouble(), _tokens + refill) - bytes;
    if (_tokens < 0) {
      await Future<void>.delayed(
        Duration(microseconds: (-_tokens * 1000000 / targetBytesPerSec).ceil()),
      );
    }
  }
}
