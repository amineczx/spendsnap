import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

/// Loads the French date symbols; call once before formatting.
Future<void> initFormats() => initializeDateFormatting('fr_FR');

final _decimal = NumberFormat('#,##0.00', 'fr_FR');

/// 1234.5 -> "1 234,50 MAD"
String formatMoney(num value, [String currency = 'MAD']) =>
    '${_decimal.format(value)} $currency';

/// Value of an amount field: "1234,50".
String formatAmountInput(num? value) =>
    value == null ? '' : value.toStringAsFixed(2).replaceAll('.', ',');

/// Reads "1 234,50" or "1234.5"; null when it is not a number.
double? parseAmount(String text) {
  final cleaned = text.replaceAll(RegExp(r'\s'), '').replaceAll(',', '.');
  if (!RegExp(r'^\d+(\.\d*)?$|^\.\d+$').hasMatch(cleaned)) return null;
  return double.parse(cleaned);
}

/// "13 déc. 2026"
String formatDate(DateTime date) => DateFormat('d MMM y', 'fr_FR').format(date);

/// "Aujourd'hui", "Hier" or "vendredi 11 déc. 2026".
String formatDayHeader(DateTime date, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  if (date == today) return "Aujourd'hui";
  if (date == DateTime(today.year, today.month, today.day - 1)) return 'Hier';
  return _capitalize(DateFormat('EEEE d MMM y', 'fr_FR').format(date));
}

/// "Décembre 2026"
String formatMonth(DateTime month) =>
    _capitalize(DateFormat('MMMM y', 'fr_FR').format(month));

/// "déc."
String formatMonthShort(DateTime month) =>
    DateFormat('MMM', 'fr_FR').format(month);

/// Date format of the API: "2026-12-13".
String apiDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

/// Month format of the API: "2026-12".
String apiMonth(DateTime month) => DateFormat('yyyy-MM').format(month);

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

String _capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
