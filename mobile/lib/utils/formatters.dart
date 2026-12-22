String formatFcfa(num value) {
  final str = value.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0 && str[i - 1] != '-') {
      buf.write(' ');
    }
    buf.write(str[i]);
  }
  return buf.toString();
}

String formatDateFr(String? isoDate, {bool withYear = true}) {
  if (isoDate == null || isoDate.isEmpty) return '';
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(isoDate);
  if (match == null) return isoDate;
  final y = match.group(1)!;
  final m = match.group(2)!;
  final d = match.group(3)!;
  return withYear ? '$d/$m/$y' : '$d/$m';
}

String todayIso() {
  final now = DateTime.now();
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return '${now.year}-$m-$d';
}

String modeLabel(String? mode) {
  switch (mode) {
    case 'especes':
      return 'Espèces';
    case 'wave':
      return 'Wave';
    case 'orange_money':
      return 'Orange Money';
    default:
      return mode ?? '—';
  }
}
