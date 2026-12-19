String formatDistance(double meters) => meters < 1000
    ? '${meters.toStringAsFixed(0)} m'
    : '${(meters / 1000).toStringAsFixed(2)} km';

String formatDuration(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

String formatClock(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
}

String formatMoney(double v) => '₹${v.toStringAsFixed(0)}';

String formatEta(int? minutes) => minutes == null
    ? '—'
    : minutes < 60
    ? '$minutes min'
    : '${minutes ~/ 60} h ${minutes % 60} min';
