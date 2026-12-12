import 'package:flutter/material.dart';

/// Catégories disponibles : source UNIQUE du formulaire et du filtre.
/// Elle doit contenir toutes les catégories que `suggestCategory` peut
/// proposer (voir data/category_rules.dart), sinon la liste déroulante
/// planterait sur une valeur inconnue.
const List<String> kCategories = [
  'Alimentation',
  'Transport',
  'Études',
  'Loisirs & sorties',
  'Santé',
  'Logement & charges',
  'Téléphone & Internet',
  'Hygiène & soins',
  'Vêtements',
  'Abonnements numériques',
  'Équipement & réparation',
  'Frais administratifs',
  'Cadeaux & solidarité',
  'Autres',
];

/// Icône associée à chaque catégorie (page « Mes dépenses »).
IconData categoryIcon(String category) {
  switch (category) {
    case 'Transport':
      return Icons.directions_bus;
    case 'Alimentation':
      return Icons.restaurant;
    case 'Études':
      return Icons.menu_book;
    case 'Loisirs & sorties':
      return Icons.sports_esports;
    case 'Santé':
      return Icons.local_hospital;
    case 'Logement & charges':
      return Icons.home;
    case 'Téléphone & Internet':
      return Icons.phone_android;
    case 'Hygiène & soins':
      return Icons.water_drop;
    case 'Vêtements':
      return Icons.checkroom;
    case 'Abonnements numériques':
      return Icons.subscriptions;
    case 'Équipement & réparation':
      return Icons.devices;
    case 'Frais administratifs':
      return Icons.description;
    case 'Cadeaux & solidarité':
      return Icons.card_giftcard;
    default:
      return Icons.category;
  }
}
