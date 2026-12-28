import 'package:intl/intl.dart';

const weekdayLabels = ['一', '二', '三', '四', '五', '六', '日'];

DateTime dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String formatDayTitle(DateTime date) {
  final weekday = weekdayLabels[date.weekday - 1];
  return '${date.month}月${date.day}日 周$weekday';
}

String formatShortDate(DateTime date) => '${date.month}/${date.day}';

String formatDateTime(DateTime value) {
  final hh = value.hour.toString().padLeft(2, '0');
  final mm = value.minute.toString().padLeft(2, '0');
  return '${formatShortDate(value)} $hh:$mm';
}

String formatDuration(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final h = safe ~/ 3600;
  final m = (safe % 3600) ~/ 60;
  final s = safe % 60;
  if (h > 0) {
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

String formatMinutes(int seconds) {
  if (seconds > 0 && seconds < 60) return '$seconds 秒';
  final minutes = (seconds / 60).round();
  return '$minutes 分钟';
}

String formatKcal(num? value) {
  if (value == null) return '—';
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(0);
}

String formatKg(num? value) {
  if (value == null) return '—';
  return value.toStringAsFixed(1);
}

String formatNumber(num? value, {int digits = 1}) {
  if (value == null) return '—';
  if (value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(digits);
}

String kcalLabel(num? value) => '${formatKcal(value)} 千卡';

String formatAxisNumber(double value, {int? decimals}) {
  if (decimals != null) return value.toStringAsFixed(decimals);
  if (value.abs() >= 100 || value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1);
}

final dayKeyFormat = DateFormat('yyyy-MM-dd');
