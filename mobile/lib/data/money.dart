import 'package:intl/intl.dart';

// All currencies in the current FareShare launch catalog have two minor digits.
// Keep the currency code visible because symbols such as $ and kr are ambiguous.
String money(int minor, String currency) {
  final locale = Intl.getCurrentLocale();
  final absolute = minor.abs();
  final whole = NumberFormat.decimalPattern(locale).format(absolute ~/ 100);
  final decimal = NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP;
  final fraction = (absolute % 100).toString().padLeft(2, '0');
  return '$currency ${minor < 0 ? '-' : ''}$whole$decimal$fraction';
}

int? parseMoney(String text) {
  final decimal =
      NumberFormat.decimalPattern(Intl.getCurrentLocale()).symbols.DECIMAL_SEP;
  if (decimal != '.' && text.contains('.')) return null;
  final normalized = text.trim().replaceAll(decimal, '.');
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(normalized)) return null;
  final parts = normalized.split('.');
  final major = int.tryParse(parts[0]);
  if (major == null || major > 9000000000000000) return null;
  final fraction = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
  return major * 100 + fraction;
}

String inputMoney(int minor) {
  final decimal =
      NumberFormat.decimalPattern(Intl.getCurrentLocale()).symbols.DECIMAL_SEP;
  return '${minor ~/ 100}$decimal${(minor % 100).toString().padLeft(2, '0')}';
}

String get decimalSeparator =>
    NumberFormat.decimalPattern(Intl.getCurrentLocale()).symbols.DECIMAL_SEP;

String eventTime(DateTime utc) =>
    DateFormat.yMMMd().add_jm().format(utc.toLocal());

String calendarDate(DateTime date) => DateFormat.yMMMd().format(date);
