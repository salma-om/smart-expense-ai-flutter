import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/models/stats_models.dart';
import 'package:smartexpense_dashboard/services/stats_calculator.dart';
import 'package:smartexpense_dashboard/services/stats_insights.dart';
import 'package:smartexpense_dashboard/utils/dashboard_helpers.dart';
import 'package:smartexpense_dashboard/utils/stats_format.dart';

/// Tests des observations par règles locales (B6).
void main() {
  final StatsPeriod nov = StatsPeriod(2026, 11);
  final StatsPeriod dec = StatsPeriod(2026, 12);

  Expense e(double amount, String category, int month) => Expense(
    description: 'démo',
    amountMad: amount,
    date: DateTime(2026, month, 10),
    category: category,
  );

  /// Observations de décembre (comparé à novembre).
  List<Observation> observe(List<Expense> data) => buildObservations(
    comparePeriods(data, nov, dec),
    totalsByCategory(filterByPeriod(data, dec)),
  );

  List<ObservationRule> rules(List<Observation> list) =>
      list.map((Observation o) => o.rule).toList();

  test('aucune dépense : aucune observation', () {
    expect(observe(<Expense>[]), isEmpty);
  });

  test('exemple de la spec : « Transport a augmenté de 30 % »', () {
    final List<Expense> data = <Expense>[
      e(200, 'Transport', 11),
      e(260, 'Transport', 12),
      e(300, 'Alimentation', 11),
      e(300, 'Alimentation', 12),
    ];
    final List<Observation> list = observe(data);
    final Observation up = list.firstWhere(
      (Observation o) => o.rule == ObservationRule.categoryUp,
    );
    expect(up.category, 'Transport');
    expect(
      observationText(up, referenceLabel: 'Novembre 2026'),
      'Transport a augmenté de 30 % '
      '(+${DashboardHelpers.formatMad(60)}).',
    );
    // Total +12 % : règle « total en hausse » en premier.
    expect(list.first.rule, ObservationRule.totalUp);
  });

  test('sous les seuils : rien n\'est généré', () {
    // +19 % (sous 20 %) et +40 MAD (sous 50 MAD) : aucune règle.
    final List<Expense> data = <Expense>[
      e(100, 'Transport', 11),
      e(119, 'Transport', 12),
      e(100, 'Santé', 11),
      e(140, 'Santé', 12),
      e(1000, 'Logement & charges', 11),
      e(1000, 'Logement & charges', 12),
    ];
    final List<Observation> list = observe(data);
    expect(
      list.where((Observation o) => o.rule != ObservationRule.dominant),
      isEmpty,
    );
  });

  test('nouvelle catégorie et baisse', () {
    final List<Expense> data = <Expense>[
      e(400, 'Loisirs & sorties', 11),
      e(100, 'Loisirs & sorties', 12),
      e(80, 'Santé', 12),
      e(500, 'Logement & charges', 11),
      e(500, 'Logement & charges', 12),
    ];
    final List<Observation> list = observe(data);
    expect(rules(list), contains(ObservationRule.categoryNew));
    expect(rules(list), contains(ObservationRule.categoryDown));
    expect(rules(list), contains(ObservationRule.totalDown));
    final Observation fresh = list.firstWhere(
      (Observation o) => o.rule == ObservationRule.categoryNew,
    );
    expect(fresh.category, 'Santé');
    expect(fresh.amountMad, 80);
  });

  test('catégorie dominante à 50 % ou plus', () {
    final List<Observation> list = observe(<Expense>[
      e(600, 'Logement & charges', 12),
      e(400, 'Alimentation', 12),
    ]);
    final Observation dominant = list.singleWhere(
      (Observation o) => o.rule == ObservationRule.dominant,
    );
    expect(dominant.category, 'Logement & charges');
    expect(
      observationText(dominant, referenceLabel: 'Novembre 2026'),
      'Logement & charges représente 60 % des dépenses du mois.',
    );
  });

  test('ordre de priorité et limite du nombre d\'observations', () {
    final List<Expense> data = <Expense>[
      for (final String c in <String>['A', 'B', 'C', 'D', 'E']) ...<Expense>[
        e(100, c, 11),
        e(200, c, 12),
      ],
    ];
    final List<Observation> list = observe(data);
    expect(list, hasLength(kMaxObservations));
    expect(list.first.rule, ObservationRule.totalUp);
    // À écart égal, ordre alphabétique des catégories.
    expect(list.skip(1).map((Observation o) => o.category), <String>[
      'A',
      'B',
      'C',
    ]);
  });

  test('chaque règle produit une phrase non vide', () {
    for (final ObservationRule rule in ObservationRule.values) {
      final String text = observationText(
        Observation(
          rule: rule,
          category: 'Transport',
          deltaPct: 25,
          amountMad: 60,
          share: 0.6,
        ),
        referenceLabel: 'Novembre 2026',
      );
      expect(text, isNotEmpty);
    }
  });
}
