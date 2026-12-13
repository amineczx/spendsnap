import 'package:equatable/equatable.dart';

import '../../../core/format/formatters.dart';

/// Fields read by the OCR; a null field was not found on the receipt.
class ScanResult extends Equatable {
  const ScanResult({
    this.merchant,
    this.date,
    this.amount,
    this.vat,
    this.currency = 'MAD',
    this.category = 'Autre',
    this.confidence = const {},
    this.ocrText = '',
  });

  factory ScanResult.fromJson(Map<String, dynamic> json) => ScanResult(
    merchant: json['merchant'] as String?,
    date: json['date'] == null ? null : DateTime.parse(json['date'] as String),
    amount: (json['amount'] as num?)?.toDouble(),
    vat: (json['vat'] as num?)?.toDouble(),
    currency: json['currency'] as String,
    category: json['category'] as String,
    confidence: (json['confidence'] as Map<String, dynamic>).map(
      (key, value) => MapEntry(key, (value as num).toDouble()),
    ),
    ocrText: json['ocr_text'] as String,
  );

  final String? merchant;
  final DateTime? date;
  final double? amount;
  final double? vat;
  final String currency;
  final String category;
  final Map<String, double> confidence;
  final String ocrText;

  /// Neither the shop nor the total could be read.
  bool get isUnreadable => merchant == null && amount == null;

  Map<String, dynamic> toJson() => {
    'merchant': merchant,
    'date': date == null ? null : apiDate(date!),
    'amount': amount,
    'vat': vat,
    'currency': currency,
    'category': category,
    'confidence': confidence,
    'ocr_text': ocrText,
  };

  @override
  List<Object?> get props => [
    merchant, date, amount, vat, currency, category, confidence, ocrText, //
  ];
}
