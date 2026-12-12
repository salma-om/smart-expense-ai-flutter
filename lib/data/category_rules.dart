
import '../models/category_rule.dart';

// Dictionnaire local de classification des dépenses étudiantes.
// Chaque mot-clé est associé à une catégorie.

const List<CategoryRule> categoryRules = [

  // 1. ETUDES
  CategoryRule(keyword: 'livre', category: 'Études'),
  CategoryRule(keyword: 'manuel', category: 'Études'),
  CategoryRule(keyword: 'cahier', category: 'Études'),
  CategoryRule(keyword: 'carnet', category: 'Études'),
  CategoryRule(keyword: 'stylo', category: 'Études'),
  CategoryRule(keyword: 'crayon', category: 'Études'),
  CategoryRule(keyword: 'gomme', category: 'Études'),
  CategoryRule(keyword: 'regle', category: 'Études'),
  CategoryRule(keyword: 'calculatrice', category: 'Études'),
  CategoryRule(keyword: 'polycopie', category: 'Études'),
  CategoryRule(keyword: 'photocopie', category: 'Études'),
  CategoryRule(keyword: 'impression', category: 'Études'),
  CategoryRule(keyword: 'reliure', category: 'Études'),
  CategoryRule(keyword: 'frais examen', category: 'Études'),
  CategoryRule(keyword: 'inscription universitaire', category: 'Études'),
  CategoryRule(keyword: 'formation', category: 'Études'),
  CategoryRule(keyword: 'cours particulier', category: 'Études'),
  CategoryRule(keyword: 'soutenance', category: 'Études'),
  CategoryRule(keyword: 'stage', category: 'Études'),
  CategoryRule(keyword: 'fournitures scolaires', category: 'Études'),

  // 2. ALIMENTATION
  CategoryRule(keyword: 'restaurant', category: 'Alimentation'),
  CategoryRule(keyword: 'cafeteria', category: 'Alimentation'),
  CategoryRule(keyword: 'cantine', category: 'Alimentation'),
  CategoryRule(keyword: 'sandwich', category: 'Alimentation'),
  CategoryRule(keyword: 'pizza', category: 'Alimentation'),
  CategoryRule(keyword: 'burger', category: 'Alimentation'),
  CategoryRule(keyword: 'tacos', category: 'Alimentation'),
  CategoryRule(keyword: 'snack', category: 'Alimentation'),
  CategoryRule(keyword: 'petit dejeuner', category: 'Alimentation'),
  CategoryRule(keyword: 'dejeuner', category: 'Alimentation'),
  CategoryRule(keyword: 'diner', category: 'Alimentation'),
  CategoryRule(keyword: 'courses alimentaires', category: 'Alimentation'),
  CategoryRule(keyword: 'epicerie', category: 'Alimentation'),
  CategoryRule(keyword: 'hanout', category: 'Alimentation'),
  CategoryRule(keyword: 'souk', category: 'Alimentation'),
  CategoryRule(keyword: 'supermarche', category: 'Alimentation'),
  CategoryRule(keyword: 'pain', category: 'Alimentation'),
  CategoryRule(keyword: 'khobz', category: 'Alimentation'),
  CategoryRule(keyword: 'lait', category: 'Alimentation'),
  CategoryRule(keyword: 'eau minerale', category: 'Alimentation'),
  CategoryRule(keyword: 'jus', category: 'Alimentation'),
  CategoryRule(keyword: 'cafe', category: 'Alimentation'),
  CategoryRule(keyword: 'the', category: 'Alimentation'),
  CategoryRule(keyword: 'msemen', category: 'Alimentation'),
  CategoryRule(keyword: 'harira', category: 'Alimentation'),
  CategoryRule(keyword: 'tajine', category: 'Alimentation'),
  CategoryRule(keyword: 'couscous', category: 'Alimentation'),
  CategoryRule(keyword: 'fruits', category: 'Alimentation'),
  CategoryRule(keyword: 'legumes', category: 'Alimentation'),
  CategoryRule(keyword: 'viande', category: 'Alimentation'),

  // 3. TRANSPORT
  CategoryRule(keyword: 'taxi', category: 'Transport'),
  CategoryRule(keyword: 'petit taxi', category: 'Transport'),
  CategoryRule(keyword: 'grand taxi', category: 'Transport'),
  CategoryRule(keyword: 'bus', category: 'Transport'),
  CategoryRule(keyword: 'autobus', category: 'Transport'),
  CategoryRule(keyword: 'tramway', category: 'Transport'),
  CategoryRule(keyword: 'tram', category: 'Transport'),
  CategoryRule(keyword: 'train', category: 'Transport'),
  CategoryRule(keyword: 'oncf', category: 'Transport'),
  CategoryRule(keyword: 'ctm', category: 'Transport'),
  CategoryRule(keyword: 'indrive', category: 'Transport'),
  CategoryRule(keyword: 'careem', category: 'Transport'),
  CategoryRule(keyword: 'transport scolaire', category: 'Transport'),
  CategoryRule(keyword: 'abonnement bus', category: 'Transport'),
  CategoryRule(keyword: 'carburant', category: 'Transport'),
  CategoryRule(keyword: 'essence', category: 'Transport'),
  CategoryRule(keyword: 'gasoil', category: 'Transport'),
  CategoryRule(keyword: 'parking', category: 'Transport'),
  CategoryRule(keyword: 'peage', category: 'Transport'),
  CategoryRule(keyword: 'velo', category: 'Transport'),

  // 4. LOGEMENT ET CHARGES
  CategoryRule(keyword: 'loyer', category: 'Logement & charges'),
  CategoryRule(keyword: 'location chambre', category: 'Logement & charges'),
  CategoryRule(keyword: 'residence universitaire', category: 'Logement & charges'),
  CategoryRule(keyword: 'internat', category: 'Logement & charges'),
  CategoryRule(keyword: 'studio', category: 'Logement & charges'),
  CategoryRule(keyword: 'colocation', category: 'Logement & charges'),
  CategoryRule(keyword: 'electricite', category: 'Logement & charges'),
  CategoryRule(keyword: 'eau potable', category: 'Logement & charges'),
  CategoryRule(keyword: 'facture eau', category: 'Logement & charges'),
  CategoryRule(keyword: 'facture electricite', category: 'Logement & charges'),
  CategoryRule(keyword: 'gaz', category: 'Logement & charges'),
  CategoryRule(keyword: 'produits menagers', category: 'Logement & charges'),
  CategoryRule(keyword: 'nettoyage chambre', category: 'Logement & charges'),

  // 5. TELEPHONE ET INTERNET
  CategoryRule(keyword: 'recharge telephone', category: 'Téléphone & Internet'),
  CategoryRule(keyword: 'recharge internet', category: 'Téléphone & Internet'),
  CategoryRule(keyword: 'forfait mobile', category: 'Téléphone & Internet'),
  CategoryRule(keyword: 'forfait internet', category: 'Téléphone & Internet'),
  CategoryRule(keyword: 'data mobile', category: 'Téléphone & Internet'),
  CategoryRule(keyword: 'wifi', category: 'Téléphone & Internet'),
  CategoryRule(keyword: 'fibre', category: 'Téléphone & Internet'),
  CategoryRule(keyword: 'abonnement telephone', category: 'Téléphone & Internet'),

  // 6. SANTE
  CategoryRule(keyword: 'pharmacie', category: 'Santé'),
  CategoryRule(keyword: 'medicament', category: 'Santé'),
  CategoryRule(keyword: 'ordonnance', category: 'Santé'),
  CategoryRule(keyword: 'medecin', category: 'Santé'),
  CategoryRule(keyword: 'consultation', category: 'Santé'),
  CategoryRule(keyword: 'dentiste', category: 'Santé'),
  CategoryRule(keyword: 'hopital', category: 'Santé'),
  CategoryRule(keyword: 'clinique', category: 'Santé'),
  CategoryRule(keyword: 'analyse medicale', category: 'Santé'),
  CategoryRule(keyword: 'radio medicale', category: 'Santé'),
  CategoryRule(keyword: 'lunettes', category: 'Santé'),

  // 7. HYGIENE ET SOINS PERSONNELS
  CategoryRule(keyword: 'shampooing', category: 'Hygiène & soins'),
  CategoryRule(keyword: 'savon', category: 'Hygiène & soins'),
  CategoryRule(keyword: 'dentifrice', category: 'Hygiène & soins'),
  CategoryRule(keyword: 'brosse a dents', category: 'Hygiène & soins'),
  CategoryRule(keyword: 'deodorant', category: 'Hygiène & soins'),
  CategoryRule(keyword: 'creme hydratante', category: 'Hygiène & soins'),
  CategoryRule(keyword: 'coiffeur', category: 'Hygiène & soins'),
  CategoryRule(keyword: 'coupe cheveux', category: 'Hygiène & soins'),
  CategoryRule(keyword: 'lessive', category: 'Hygiène & soins'),
  CategoryRule(keyword: 'pressing', category: 'Hygiène & soins'),

  // 8. VETEMENTS
  CategoryRule(keyword: 'vetement', category: 'Vêtements'),
  CategoryRule(keyword: 'pantalon', category: 'Vêtements'),
  CategoryRule(keyword: 'chemise', category: 'Vêtements'),
  CategoryRule(keyword: 'robe', category: 'Vêtements'),
  CategoryRule(keyword: 'veste', category: 'Vêtements'),
  CategoryRule(keyword: 'chaussures', category: 'Vêtements'),
  CategoryRule(keyword: 'baskets', category: 'Vêtements'),
  CategoryRule(keyword: 'sac a dos', category: 'Vêtements'),
  CategoryRule(keyword: 'accessoires', category: 'Vêtements'),

  // 9. LOISIRS ET SORTIES
  CategoryRule(keyword: 'cinema', category: 'Loisirs & sorties'),
  CategoryRule(keyword: 'concert', category: 'Loisirs & sorties'),
  CategoryRule(keyword: 'sortie', category: 'Loisirs & sorties'),
  CategoryRule(keyword: 'bowling', category: 'Loisirs & sorties'),
  CategoryRule(keyword: 'jeux', category: 'Loisirs & sorties'),
  CategoryRule(keyword: 'jeu video', category: 'Loisirs & sorties'),
  CategoryRule(keyword: 'sport', category: 'Loisirs & sorties'),
  CategoryRule(keyword: 'salle de sport', category: 'Loisirs & sorties'),
  CategoryRule(keyword: 'excursion', category: 'Loisirs & sorties'),

  // 10. ABONNEMENTS NUMERIQUES
  CategoryRule(keyword: 'netflix', category: 'Abonnements numériques'),
  CategoryRule(keyword: 'spotify', category: 'Abonnements numériques'),
  CategoryRule(keyword: 'youtube premium', category: 'Abonnements numériques'),
  CategoryRule(keyword: 'disney plus', category: 'Abonnements numériques'),
  CategoryRule(keyword: 'abonnement application', category: 'Abonnements numériques'),
  CategoryRule(keyword: 'stockage cloud', category: 'Abonnements numériques'),
  CategoryRule(keyword: 'google one', category: 'Abonnements numériques'),

  // 11. EQUIPEMENT ET REPARATION
  CategoryRule(keyword: 'ordinateur', category: 'Équipement & réparation'),
  CategoryRule(keyword: 'pc portable', category: 'Équipement & réparation'),
  CategoryRule(keyword: 'telephone', category: 'Équipement & réparation'),
  CategoryRule(keyword: 'souris', category: 'Équipement & réparation'),
  CategoryRule(keyword: 'clavier', category: 'Équipement & réparation'),
  CategoryRule(keyword: 'chargeur', category: 'Équipement & réparation'),
  CategoryRule(keyword: 'ecouteurs', category: 'Équipement & réparation'),
  CategoryRule(keyword: 'cle usb', category: 'Équipement & réparation'),
  CategoryRule(keyword: 'reparation ordinateur', category: 'Équipement & réparation'),
  CategoryRule(keyword: 'reparation telephone', category: 'Équipement & réparation'),

  // 12. FRAIS ADMINISTRATIFS
  CategoryRule(keyword: 'frais inscription', category: 'Frais administratifs'),
  CategoryRule(keyword: 'frais dossier', category: 'Frais administratifs'),
  CategoryRule(keyword: 'certificat', category: 'Frais administratifs'),
  CategoryRule(keyword: 'legalisation', category: 'Frais administratifs'),
  CategoryRule(keyword: 'timbre', category: 'Frais administratifs'),
  CategoryRule(keyword: 'document administratif', category: 'Frais administratifs'),

  // 13. CADEAUX ET SOLIDARITE
  CategoryRule(keyword: 'cadeau', category: 'Cadeaux & solidarité'),
  CategoryRule(keyword: 'anniversaire', category: 'Cadeaux & solidarité'),
  CategoryRule(keyword: 'don', category: 'Cadeaux & solidarité'),
  CategoryRule(keyword: 'cotisation', category: 'Cadeaux & solidarité'),
];


/// Supprime les accents pour faciliter la reconnaissance.
String normalizeText(String text) {
  return text.toLowerCase()
      .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
      .replaceAll('à', 'a')
      .replaceAll('â', 'a')
      .replaceAll('ä', 'a')
      .replaceAll('é', 'e')
      .replaceAll('è', 'e')
      .replaceAll('ê', 'e')
      .replaceAll('ë', 'e')
      .replaceAll('î', 'i')
      .replaceAll('ï', 'i')
      .replaceAll('ô', 'o')
      .replaceAll('ö', 'o')
      .replaceAll('ù', 'u')
      .replaceAll('û', 'u')
      .replaceAll('ü', 'u')
      .replaceAll('ç', 'c');
}

/// Le mot-clé entier le plus long gagne. À égalité, la première règle prime.
String? suggestCategory(
  String description, {
  Iterable<CategoryRule> rules = categoryRules,
}) {
  final normalizedDescription = normalizeText(description);
  String? category;
  var longest = 0;

  for (final rule in rules) {
    final keyword = normalizeText(rule.keyword);
    if (keyword.length <= longest || !normalizedDescription.contains(keyword)) {
      continue;
    }

    // Recherche le mot entier ou l'expression entière.
    final pattern = RegExp(
      '(^|[^a-z0-9])${RegExp.escape(keyword)}' r'([^a-z0-9]|$)',
    );

    if (pattern.hasMatch(normalizedDescription)) {
      category = rule.category;
      longest = keyword.length;
    }
  }

  return category;
}
