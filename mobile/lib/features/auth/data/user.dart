import 'package:equatable/equatable.dart';

class User extends Equatable {
  const User({
    required this.id,
    required this.name,
    required this.email,
    this.currency = 'MAD',
    this.monthlyBudget,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as int,
    name: json['name'] as String,
    email: json['email'] as String,
    currency: json['currency'] as String,
    monthlyBudget: (json['monthly_budget'] as num?)?.toDouble(),
  );

  final int id;
  final String name;
  final String email;
  final String currency;
  final double? monthlyBudget;

  @override
  List<Object?> get props => [id, name, email, currency, monthlyBudget];
}
