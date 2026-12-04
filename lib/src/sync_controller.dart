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
  });

  final Future<void> Function() sync;
  final bool Function() canPoll;
  final bool Function() failed;
  final void Function()? onStartLive;
  final void Function()? onStopLive;

  Timer? _timer;
  bool _foreground = true;
  int _seconds = 30;

  void start() {
    onStartLive?.call();
    _schedule();
  }

  void setForeground(bool value) {
    if (_foreground == value) return;
    _foreground = value;
    if (value) {
      _seconds = 30;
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
    _timer = Timer(Duration(seconds: _seconds), () async {
      await sync();
      _seconds = failed() ? (_seconds * 2).clamp(30, 300) : 30;
      _schedule();
    });
  }
}
