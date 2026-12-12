import 'package:flutter/material.dart';
/// Catégories disponibles (utilisées par le filtre et par les tuiles).
const List<String> kCategories = [
  'Transport',
  'Alimentation',
  'Études',
  'Loisirs',
  'Santé',
  'Autres',
];
/// Icône associée à chaque catégorie.
IconData categoryIcon(String category) {
  switch (category) {
    case 'Transport':
      return Icons.directions_bus;
    case 'Alimentation':
      return Icons.restaurant;
    case 'Études':
      return Icons.menu_book;
    case 'Loisirs':
      return Icons.sports_esports;
    case 'Santé':
      return Icons.local_hospital;
    default:
      return Icons.category;
  }
}