import 'package:flutter/material.dart';

/// Categories known by the API, with their look in the app.
///
/// The hues are a colorblind-checked categorical set, one step per brightness;
/// "Autre" stays grey.
class Category {
  const Category(this.name, this.icon, this.light, this.dark);

  final String name;
  final IconData icon;
  final Color light;
  final Color dark;

  Color color(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  static const all = [
    Category(
      'Courses',
      Icons.shopping_basket,
      Color(0xFF257DE0),
      Color(0xFF338CED),
    ),
    Category(
      'Restaurant et Café',
      Icons.restaurant,
      Color(0xFFF47230),
      Color(0xFFE76624),
    ),
    Category(
      'Transport et Carburant',
      Icons.local_gas_station,
      Color(0xFF00B894),
      Color(0xFF00A888),
    ),
    Category(
      'Santé',
      Icons.medical_services,
      Color(0xFFF2A600),
      Color(0xFFD28E05),
    ),
    Category('Télécom', Icons.smartphone, Color(0xFFEE7FAC), Color(0xFFE24D8B)),
    Category(
      'Shopping',
      Icons.shopping_bag,
      Color(0xFF008A17),
      Color(0xFF0AAC23),
    ),
    Category('Loisirs', Icons.movie, Color(0xFF6A4CE2), Color(0xFF9887EF)),
    Category('Autre', Icons.category, Color(0xFF7A7A7A), Color(0xFF9C9C9C)),
  ];

  static Category of(String name) =>
      all.firstWhere((c) => c.name == name, orElse: () => all.last);
}

/// Round category icon used in every list.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final category = Category.of(name);
    final color = category.color(context);
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.16),
      child: Icon(category.icon, color: color, semanticLabel: category.name),
    );
  }
}
