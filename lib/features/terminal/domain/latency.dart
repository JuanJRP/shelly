/// `12 ms`, or seconds with one decimal from one second up, where milliseconds stop being easy to read.
String formatLatency(Duration took) =>
    took.inMilliseconds < 1000 ? '${took.inMilliseconds} ms' : '${(took.inMilliseconds / 1000).toStringAsFixed(1)} s';
