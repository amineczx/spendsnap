import 'package:equatable/equatable.dart';

import '../../../core/format/formatters.dart';

class CategoryTotal extends Equatable {
  const CategoryTotal(this.category, this.total, this.count);

  factory CategoryTotal.fromJson(Map<String, dynamic> json) => CategoryTotal(
    json['category'] as String,
    (json['total'] as num).toDouble(),
    json['count'] as int,
  );

  final String category;
  final double total;
  final int count;

  Map<String, dynamic> toJson() => {
    'category': category,
    'total': total,
    'count': count,
  };

  @override
  List<Object?> get props => [category, total, count];
}

class MonthTotal extends Equatable {
  const MonthTotal(this.month, this.total);

  factory MonthTotal.fromJson(Map<String, dynamic> json) => MonthTotal(
    DateTime.parse('${json['month']}-01'),
    (json['total'] as num).toDouble(),
  );

  final DateTime month;
  final double total;

  Map<String, dynamic> toJson() => {'month': apiMonth(month), 'total': total};

  @override
  List<Object?> get props => [month, total];
}

class MerchantTotal extends Equatable {
  const MerchantTotal(this.merchant, this.total, this.count);

  factory MerchantTotal.fromJson(Map<String, dynamic> json) => MerchantTotal(
    json['merchant'] as String,
    (json['total'] as num).toDouble(),
    json['count'] as int,
  );

  final String merchant;
  final double total;
  final int count;

  Map<String, dynamic> toJson() => {
    'merchant': merchant,
    'total': total,
    'count': count,
  };

  @override
  List<Object?> get props => [merchant, total, count];
}

class MonthlyStats extends Equatable {
  const MonthlyStats({
    required this.month,
    required this.total,
    required this.count,
    this.currency = 'MAD',
    this.budget,
    this.byCategory = const [],
    this.trend = const [],
    this.topMerchants = const [],
  });

  factory MonthlyStats.fromJson(Map<String, dynamic> json) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) parse) => [
      for (final item in json[key] as List) parse(item as Map<String, dynamic>),
    ];

    return MonthlyStats(
      month: DateTime.parse('${json['month']}-01'),
      currency: json['currency'] as String,
      total: (json['total'] as num).toDouble(),
      count: json['count'] as int,
      budget: (json['budget'] as num?)?.toDouble(),
      byCategory: list('by_category', CategoryTotal.fromJson),
      trend: list('trend', MonthTotal.fromJson),
      topMerchants: list('top_merchants', MerchantTotal.fromJson),
    );
  }

  final DateTime month;
  final String currency;
  final double total;
  final int count;
  final double? budget;
  final List<CategoryTotal> byCategory;
  final List<MonthTotal> trend;
  final List<MerchantTotal> topMerchants;

  Map<String, dynamic> toJson() => {
    'month': apiMonth(month),
    'currency': currency,
    'total': total,
    'count': count,
    'budget': budget,
    'remaining': budget == null ? null : budget! - total,
    'by_category': [for (final item in byCategory) item.toJson()],
    'trend': [for (final item in trend) item.toJson()],
    'top_merchants': [for (final item in topMerchants) item.toJson()],
  };

  @override
  List<Object?> get props => [
    month, currency, total, count, budget, byCategory, trend, topMerchants, //
  ];
}
