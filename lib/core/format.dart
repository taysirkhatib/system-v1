import 'package:intl/intl.dart';

import 'calc.dart';

/// Formatting for money, LBP, quantities and dates, in the shop's language.
class Fmt {
  final String cur;
  final int rate;
  final bool ar;
  const Fmt({this.cur = '\$', this.rate = 89500, this.ar = false});

  String get _loc => ar ? 'ar' : 'en_GB';

  static String group(int v) {
    final s = v.abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return (v < 0 ? '-' : '') + b.toString();
  }

  /// $1,234.50
  String money(int cents) {
    final a = cents.abs();
    return '${cents < 0 ? '-' : ''}$cur${group(a ~/ 100)}.${(a % 100).toString().padLeft(2, '0')}';
  }

  /// Plain decimal for inputs: 12.5 -> "12.50"
  static String dec(int cents) => '${cents < 0 ? '-' : ''}${cents.abs() ~/ 100}.${(cents.abs() % 100).toString().padLeft(2, '0')}';

  String get lbpUnit => ar ? 'ل.ل' : 'LBP';

  /// USD cents shown in LBP, rounded to 1,000.
  String lbp(int cents) => '${group(centsToLbp(cents, rate))} $lbpUnit';

  /// An LBP amount as entered.
  String lbpRaw(int lbp) => '${group(lbp)} $lbpUnit';

  String unit(String u) => u == 'pc' ? (ar ? 'قطعة' : 'pc') : (ar ? 'كغ' : 'kg');

  static String trimNum(int milli) {
    if (milli % 1000 == 0) return group(milli ~/ 1000);
    var s = (milli / 1000).toStringAsFixed(3);
    s = s.replaceFirst(RegExp(r'0+$'), '');
    return s;
  }

  /// 1500, 'kg' -> "1.5 kg"
  String qty(int milli, String u) => '${trimNum(milli)} ${unit(u)}';

  String date(DateTime d) => DateFormat('d MMM', _loc).format(d);
  String time(DateTime d) => DateFormat(ar ? 'h:mm a' : 'HH:mm', _loc).format(d);
  String dateTime(DateTime d) => '${date(d)} ${time(d)}';
  String longDate(DateTime d) => DateFormat('EEEE d MMMM', _loc).format(d);
  String mediumDate(DateTime d) => DateFormat('d MMM y', _loc).format(d);
  String weekday(DateTime d) => DateFormat('EEE', _loc).format(d);

  /// "Today · 17:00", "Tomorrow · 11:00", or "5 Dec · 09:30".
  String rel(DateTime d, {required String today, required String tomorrow, required String yesterday}) {
    final k = dayKey(d), n = DateTime.now();
    final w = k == dayKey(n)
        ? today
        : k == dayKey(n.add(const Duration(days: 1)))
            ? tomorrow
            : k == dayKey(n.subtract(const Duration(days: 1)))
                ? yesterday
                : date(d);
    return '$w · ${time(d)}';
  }
}

String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n, d.hour, d.minute, d.second);

/// "12.5" / "12,5" / "1,250.00" -> cents. Returns null when empty or not a number.
int? parseCents(String s) {
  final v = _parseNum(s);
  return v == null ? null : (v * 100).round();
}

/// "1.25" kg -> 1250 milli.
int? parseMilli(String s) {
  final v = _parseNum(s);
  return v == null ? null : (v * 1000).round();
}

/// "250,000" LBP -> 250000.
int? parseInt(String s) {
  final v = _parseNum(s);
  return v?.round();
}

double? _parseNum(String s) {
  var t = s.trim().replaceAll(' ', '');
  if (t.isEmpty) return null;
  // Arabic-Indic digits typed on an Arabic keyboard.
  const ar = '٠١٢٣٤٥٦٧٨٩';
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(ar[i], '$i');
  }
  t = t.replaceAll('٫', '.');
  if (t.contains(',') && !t.contains('.')) {
    // "12,5" (decimal comma) unless it looks like thousands grouping "1,250"
    final parts = t.split(',');
    if (!(parts.length > 1 && parts.skip(1).every((x) => x.length == 3))) t = t.replaceAll(',', '.');
  }
  t = t.replaceAll(',', '');
  return double.tryParse(t);
}
