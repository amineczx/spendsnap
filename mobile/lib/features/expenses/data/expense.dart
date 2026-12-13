import 'package:equatable/equatable.dart';

import '../../../core/format/formatters.dart';

class Expense extends Equatable {
  const Expense({
    required this.id,
    required this.merchant,
    required this.amount,
    required this.date,
    required this.category,
    this.currency = 'MAD',
    this.vat,
    this.note,
    this.source = 'manual',
    this.ocrText,
    this.confidence,
    this.hasReceipt = false,
  });

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: json['id'] as int,
    merchant: json['merchant'] as String,
    amount: (json['amount'] as num).toDouble(),
    vat: (json['vat'] as num?)?.toDouble(),
    currency: json['currency'] as String,
    date: DateTime.parse(json['date'] as String),
    category: json['category'] as String,
    note: json['note'] as String?,
    source: json['source'] as String,
    ocrText: json['ocr_text'] as String?,
    confidence: (json['confidence'] as Map<String, dynamic>?)?.map(
      (key, value) => MapEntry(key, (value as num).toDouble()),
    ),
    hasReceipt: json['has_receipt'] as bool,
  );

  final int id;
  final String merchant;
  final double amount;
  final double? vat;
  final String currency;
  final DateTime date;
  final String category;
  final String? note;
  final String source;
  final String? ocrText;
  final Map<String, double>? confidence;
  final bool hasReceipt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'merchant': merchant,
    'amount': amount,
    'vat': vat,
    'currency': currency,
    'date': apiDate(date),
    'category': category,
    'note': note,
    'source': source,
    'ocr_text': ocrText,
    'confidence': confidence,
    'has_receipt': hasReceipt,
  };

  @override
  List<Object?> get props => [
    id, merchant, amount, vat, currency, date, category, note, source,
    ocrText, confidence, hasReceipt, //
  ];
}

/// Fields typed by the user, to create or update an expense.
class ExpenseDraft extends Equatable {
  const ExpenseDraft({
    required this.merchant,
    required this.amount,
    required this.date,
    required this.category,
    this.currency = 'MAD',
    this.vat,
    this.note,
    this.source = 'manual',
    this.ocrText,
    this.confidence,
  });

  final String merchant;
  final double amount;
  final DateTime date;
  final String category;
  final String currency;
  final double? vat;
  final String? note;
  final String source;
  final String? ocrText;
  final Map<String, double>? confidence;

  /// Body of POST /expenses.
  Map<String, dynamic> toJson() => {
    ...toUpdateJson(),
    'source': source,
    'ocr_text': ocrText,
    'confidence': confidence,
  };

  /// Body of PATCH /expenses/{id}.
  Map<String, dynamic> toUpdateJson() => {
    'merchant': merchant,
    'amount': amount.toStringAsFixed(2),
    'date': apiDate(date),
    'category': category,
    'currency': currency,
    'vat': vat?.toStringAsFixed(2),
    'note': note,
  };

  @override
  List<Object?> get props => [
    merchant, amount, date, category, currency, vat, note, source, ocrText,
    confidence, //
  ];
}

class ExpensePage extends Equatable {
  const ExpensePage({
    required this.items,
    required this.total,
    required this.totalAmount,
    this.page = 1,
  });

  factory ExpensePage.fromJson(Map<String, dynamic> json) => ExpensePage(
    items: [
      for (final item in json['items'] as List)
        Expense.fromJson(item as Map<String, dynamic>),
    ],
    total: json['total'] as int,
    totalAmount: (json['total_amount'] as num).toDouble(),
    page: json['page'] as int,
  );

  final List<Expense> items;
  final int total;
  final double totalAmount;
  final int page;

  Map<String, dynamic> toJson() => {
    'items': [for (final item in items) item.toJson()],
    'total': total,
    'total_amount': totalAmount,
    'page': page,
  };

  @override
  List<Object?> get props => [items, total, totalAmount, page];
}
