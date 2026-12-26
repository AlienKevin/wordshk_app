import 'dart:async';

/// One native query at a time. While it runs, keep only the latest keystroke.
/// Clearing a search also prevents a late completion from restoring results.
class LatestSearch<T> {
  bool _running = false;
  int _generation = 0;
  Future<void> Function()? _next;

  void cancel() {
    ++_generation;
    _next = null;
  }

  void run(
    Future<T> Function() search,
    void Function(T result) display,
    void Function(Object error, StackTrace stack) onError,
  ) {
    final generation = ++_generation;
    _next = () async {
      final T result;
      try {
        result = await search();
      } catch (error, stack) {
        if (generation == _generation) onError(error, stack);
        return;
      }
      if (generation == _generation) display(result);
    };
    if (!_running) unawaited(_drain());
  }

  Future<void> _drain() async {
    _running = true;
    try {
      while (_next != null) {
        final search = _next!;
        _next = null;
        await search();
      }
    } finally {
      _running = false;
    }
  }
}
