import 'dart:async';

/// Owns the foreground poll timer, its backoff and the live-stream lifecycle.
/// AppState composes one instead of carrying five timer fields and two methods.
class SyncController {
  SyncController({
    required this.sync,
    required this.canPoll,
    required this.failed,
    this.onStartLive,
    this.onStopLive,
    int intervalSeconds = 30,
  }) : _interval = intervalSeconds.clamp(15, 3600);

  final Future<void> Function() sync;
  final bool Function() canPoll;
  final bool Function() failed;
  final void Function()? onStartLive;
  final void Function()? onStopLive;

  Timer? _timer;
  bool _foreground = true;
  int _interval;
  int _backoff = 30;

  int get intervalSeconds => _interval;

  /// Changes the foreground poll interval. A running timer is re-armed so the
  /// next pass uses the new value; an in-flight sync is not interrupted.
  void setIntervalSeconds(int seconds) {
    final next = seconds.clamp(15, 3600);
    if (next == _interval) return;
    _interval = next;
    _backoff = next;
    if (_foreground) _schedule();
  }

  void start() {
    onStartLive?.call();
    _backoff = _interval;
    _schedule();
  }

  void setForeground(bool value) {
    if (_foreground == value) return;
    _foreground = value;
    if (value) {
      _backoff = _interval;
      onStartLive?.call();
      _schedule();
      unawaited(sync());
    } else {
      _timer?.cancel();
      _timer = null;
      onStopLive?.call();
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    onStopLive?.call();
  }

  void _schedule() {
    _timer?.cancel();
    if (!_foreground || !canPoll()) return;
    _timer = Timer(Duration(seconds: _backoff), () async {
      await sync();
      _backoff = failed() ? (_backoff * 2).clamp(30, 1800) : _interval;
      _schedule();
    });
  }
}
