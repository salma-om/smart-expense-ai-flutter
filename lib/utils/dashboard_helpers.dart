import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Fonctions utilitaires pures du tableau de bord : formatage, couleurs et
/// icônes de catégories. Aucune dépendance externe (seul `provider` est
/// autorisé comme package), tout est fait à la main.
class DashboardHelpers {
  DashboardHelpers._(); // classe non instanciable

  // ---------------------------------------------------------------------------
  // Catégories : couleurs et icônes (présentation uniquement)
  // ---------------------------------------------------------------------------

  /// Liste unique des catégories proposées dans l'application (formulaire,
  /// filtre de la liste). Une seule source évite les fautes de frappe qui
  /// créeraient des catégories fantômes dans les totaux.
  static const List<String> categories = <String>[
    'Alimentation',
    'Transport',
    'Études',
    'Loisirs',
    'Santé',
    'Logement',
  ];

  /// Couleurs d'accent des catégories, issues de la maquette.
  static const Map<String, Color> _categoryColors = <String, Color>{
    'Alimentation': Color(0xFFDE935B),
    'Transport': Color(0xFF4678D6),
    'Études': Color(0xFF9170CD),
    'Loisirs': Color(0xFFC8759B),
    'Santé': Color(0xFF4B9C93),
    'Logement': Color(0xFF6A88AA),
    'Non classée': Color(0xFF8593A8),
  };

  /// Couleur de repli pour une catégorie inconnue.
  static const Color _fallbackCategoryColor = Color(0xFF8593A8);

  /// Couleur d'accent d'une catégorie.
  static Color categoryColor(String category) {
    return _categoryColors[category] ?? _fallbackCategoryColor;
  }

  /// Icône illustrant une catégorie.
  static IconData categoryIcon(String category) {
    switch (category) {
      case 'Alimentation':
        return Icons.restaurant_rounded;
      case 'Transport':
        return Icons.directions_bus_rounded;
      case 'Études':
        return Icons.menu_book_rounded;
      case 'Loisirs':
        return Icons.movie_rounded;
      case 'Santé':
        return Icons.medical_services_rounded;
      case 'Logement':
        return Icons.home_rounded;
      case 'Non classée':
        return Icons.help_outline_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  /// Nom court d'un mois (1 = janvier) : « janv. », « févr. »...
  /// Utilisé par le sélecteur mois / année.
  static String shortMonthName(int month) {
    if (month < 1 || month > 12) return '';
    return _monthShort[month - 1];
  }

  // ---------------------------------------------------------------------------
  // Mois
  // ---------------------------------------------------------------------------

  static const List<String> _monthNames = <String>[
    'Janvier',
    'Février',
    'Mars',
    'Avril',
    'Mai',
    'Juin',
    'Juillet',
    'Août',
    'Septembre',
    'Octobre',
    'Novembre',
    'Décembre',
  ];

  static const List<String> _monthShort = <String>[
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  /// « 2026-12 » -> « Décembre 2026 ».
  static String monthLabel(String monthKey) {
    final List<String> parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    final int year = int.tryParse(parts[0]) ?? 0;
    final int month = int.tryParse(parts[1]) ?? 1;
    if (month < 1 || month > 12) return monthKey;
    return '${_monthNames[month - 1]} $year';
  }

  /// « 2026-12 » -> « déc. 26 » (utilisé dans le graphique).
  static String monthShortLabel(String monthKey) {
    final List<String> parts = monthKey.split('-');
    if (parts.length != 2) return monthKey;
    final int month = int.tryParse(parts[1]) ?? 1;
    final String year =
        parts[0].length >= 2 ? parts[0].substring(parts[0].length - 2) : parts[0];
    if (month < 1 || month > 12) return monthKey;
    return '${_monthShort[month - 1]} $year';
  }

  /// Clé « aaaa-MM » du mois précédent.
  static String previousMonthKey(String monthKey) {
    final DateTime d = _parseMonth(monthKey);
    return _keyOf(DateTime(d.year, d.month - 1, 1));
  }

  /// Clé « aaaa-MM » du mois suivant.
  static String nextMonthKey(String monthKey) {
    final DateTime d = _parseMonth(monthKey);
    return _keyOf(DateTime(d.year, d.month + 1, 1));
  }

  /// Les [count] derniers mois (mois courant inclus), du plus ancien au récent.
  static List<String> lastMonths(int count, {DateTime? now}) {
    final DateTime today = now ?? DateTime.now();
    final List<String> keys = <String>[];
    for (int i = count - 1; i >= 0; i--) {
      keys.add(_keyOf(DateTime(today.year, today.month - i, 1)));
    }
    return keys;
  }

  /// Vrai si la clé correspond au mois en cours.
  static bool isCurrentMonth(String monthKey, {DateTime? now}) {
    return _keyOf(now ?? DateTime.now()) == monthKey;
  }

  // ---------------------------------------------------------------------------
  // Montants et pourcentages
  // ---------------------------------------------------------------------------

  /// « 1365 » -> « 1 365,00 MAD » (deux décimales, virgule française).
  static String formatMad(double amount, {bool withSuffix = true}) {
    final bool negative = amount < -0.004;
    final double abs = amount.abs();
    final List<String> parts = abs.toStringAsFixed(2).split('.');
    final String body = '${_groupThousands(parts[0])},${parts[1]}';
    return '${negative ? '-' : ''}$body${withSuffix ? ' MAD' : ''}';
  }

  /// « 0.854 » -> « 85 % », ou « 85,4 % » avec [decimals] = 1.
  static String percentLabel(double ratio, {int decimals = 0}) {
    final String fixed = (ratio * 100).toStringAsFixed(decimals);
    return '${fixed.replaceAll('.', ',')} %';
  }

  /// Date courte : « 9 déc. ».
  static String shortDate(DateTime date) {
    return '${date.day} ${_monthShort[date.month - 1]}';
  }

  // ---------------------------------------------------------------------------
  // Couleurs de la barre de progression
  // ---------------------------------------------------------------------------

  /// Vert sous 80 %, orange de 80 % à 100 %, rouge au-dessus de 100 %
  /// (sur fond clair).
  static Color budgetColor(double ratio) {
    if (ratio > 1.0) return AppColors.red;
    if (ratio >= 0.8) return AppColors.orange;
    return AppColors.green;
  }

  /// Variante éclaircie pour le fond marine du hero (meilleur contraste).
  static Color budgetColorOnDark(double ratio) {
    if (ratio > 1.0) return const Color(0xFFF49AB0);
    if (ratio >= 0.8) return const Color(0xFFF3B45F);
    return const Color(0xFF5FD0B2);
  }

  /// Borne une valeur entre 0 et 1 (remplissage des barres).
  static double clamp01(double value) {
    if (value < 0) return 0;
    if (value > 1) return 1;
    return value;
  }

  // ---------------------------------------------------------------------------
  // Interne
  // ---------------------------------------------------------------------------

  static DateTime _parseMonth(String monthKey) {
    final List<String> parts = monthKey.split('-');
    final int year = int.tryParse(parts.first) ?? DateTime.now().year;
    final int month = parts.length > 1 ? (int.tryParse(parts[1]) ?? 1) : 1;
    return DateTime(year, month.clamp(1, 12), 1);
  }

  static String _keyOf(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  /// Sépare les milliers par une espace fine insécable.
  static String _groupThousands(String digits) {
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
