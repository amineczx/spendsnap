import 'package:equatable/equatable.dart';

import '../../../core/format/formatters.dart';

class ExpenseFilters extends Equatable {
  const ExpenseFilters({
    this.query = '',
    this.dateFrom,
    this.dateTo,
    this.category,
    this.minAmount,
    this.maxAmount,
  });

  final String query;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String? category;
  final double? minAmount;
  final double? maxAmount;

  /// Number of filters set in the bottom sheet (the search box not included).
  int get sheetCount => [
    dateFrom != null || dateTo != null,
    category != null,
    minAmount != null || maxAmount != null,
  ].where((set) => set).length;

  bool get isEmpty => sheetCount == 0 && query.trim().isEmpty;

  ExpenseFilters withQuery(String value) => ExpenseFilters(
    query: value,
    dateFrom: dateFrom,
    dateTo: dateTo,
    category: category,
    minAmount: minAmount,
    maxAmount: maxAmount,
  );

  Map<String, dynamic> toQuery() => {
    if (query.trim().isNotEmpty) 'q': query.trim(),
    if (dateFrom != null) 'date_from': apiDate(dateFrom!),
    if (dateTo != null) 'date_to': apiDate(dateTo!),
    'category': ?category,
    'min_amount': ?minAmount,
    'max_amount': ?maxAmount,
  };

  @override
  List<Object?> get props => [
    query, dateFrom, dateTo, category, minAmount, maxAmount, //
  ];
}
