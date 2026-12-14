import 'package:flutter_test/flutter_test.dart';

import 'package:smartexpense_dashboard/models/category_total.dart';
import 'package:smartexpense_dashboard/models/expense.dart';
import 'package:smartexpense_dashboard/models/stats_models.dart';
import 'package:smartexpense_dashboard/services/chart_data.dart';
import 'package:smartexpense_dashboard/services/stats_calculator.dart';

/// Tests des données des graphiques (anneau et évolution d'une catégorie).
void main() {
  Expense e(double amount, String category, DateTime date) => Expense(
    description: 'démo',
    amountMad: amount,
    date: date,
    category: category,
  );

  int sumCents(List<DonutSlice> slices) =>
      slices.fold<int>(0, (int s, DonutSlice d) => s + toCents(d.amountMad));

  group('anneau de répartition', () {
    test('vide : aucune part', () {
      expect(donutSlices(const <CategoryTotal>[]), isEmpty);
    });

    test('peu de catégories : une part chacune, dans l\'ordre', () {
      final List<CategoryTotal> totals = totalsByCategory(<Expense>[
        e(60, 'Transport', DateTime(2026, 12, 1)),
        e(40, 'Alimentation', DateTime(2026, 12, 2)),
      ]);
      final List<DonutSlice> slices = donutSlices(totals);
      expect(slices.map((DonutSlice s) => s.label), <String>[
        'Transport',
        'Alimentation',
      ]);
      expect(slices.first.share, closeTo(0.6, 1e-9));
      expect(slices.any((DonutSlice s) => s.isGroup), isFalse);
    });

    test('trop de catégories : regroupement, somme conservée', () {
      final List<Expense> data = <Expense>[
        for (int i = 1; i <= 9; i++)
          e(i * 10.01, 'Cat $i', DateTime(2026, 12, i)),
      ];
      final List<CategoryTotal> totals = totalsByCategory(data);
      final List<DonutSlice> slices = donutSlices(totals, maxSlices: 6);

      expect(slices, hasLength(6));
      expect(slices.last.isGroup, isTrue);
      expect(slices.last.label, kGroupedSliceLabel);
      // Cat 4 + Cat 3 + Cat 2 + Cat 1 regroupées.
      expect(toCents(slices.last.amountMad), toCents(10.01 * 10));
      expect(sumCents(slices), toCents(totalOf(data)));
      final double shares = slices.fold<double>(
        0,
        (double s, DonutSlice d) => s + d.share,
      );
      expect(shares, closeTo(1, 1e-9));
    });

    test('exactement maxSlices catégories : pas de regroupement', () {
      final List<CategoryTotal> totals = totalsByCategory(<Expense>[
        for (int i = 1; i <= 6; i++) e(i.toDouble(), 'C$i', DateTime(2026, 12)),
      ]);
      expect(
        donutSlices(totals, maxSlices: 6).any((DonutSlice s) => s.isGroup),
        isFalse,
      );
    });
  });

  group('évolution d\'une catégorie', () {
    final StatsPeriod feb = StatsPeriod(2027, 2);

    test('six mois, du plus ancien au plus récent, passage d\'année', () {
      expect(trailingPeriods(feb, 6).map((StatsPeriod p) => p.key), <String>[
        '2026-09',
        '2026-10',
        '2026-11',
        '2026-12',
        '2027-01',
        '2027-02',
      ]);
    });

    test('totaux par mois, 0 pour un mois sans dépense', () {
      final List<Expense> data = <Expense>[
        e(100, 'Transport', DateTime(2026, 12, 5)),
        e(30, 'Transport', DateTime(2026, 12, 20)),
        e(55, 'Transport', DateTime(2027, 2, 1)),
        e(999, 'Alimentation', DateTime(2027, 2, 1)), // autre catégorie
        e(999, 'Transport', DateTime(2027, 3, 1)), // après la fenêtre
        e(999, 'Transport', DateTime(2026, 8, 31)), // avant la fenêtre
      ];
      final List<TrendPoint> trend = categoryTrend(data, 'Transport', feb);
      expect(trend.map((TrendPoint p) => p.totalMad), <double>[
        0,
        0,
        0,
        130,
        0,
        55,
      ]);
      expect(trend.last.period, feb);
    });

    test('catégorie vide regroupée sous « Non classée »', () {
      final List<TrendPoint> trend = categoryTrend(
        <Expense>[e(12, '  ', DateTime(2027, 2, 3))],
        kUnclassifiedCategory,
        feb,
      );
      expect(trend.last.totalMad, 12);
    });

    test(
      'catégories proposées : celles de la fenêtre, plus coûteuse d\'abord',
      () {
        final List<Expense> data = <Expense>[
          e(10, 'Santé', DateTime(2026, 10, 1)),
          e(80, 'Transport', DateTime(2027, 1, 1)),
          e(500, 'Études', DateTime(2026, 8, 1)), // hors fenêtre
        ];
        expect(trendCategories(data, feb), <String>['Transport', 'Santé']);
        expect(trendCategories(<Expense>[], feb), isEmpty);
      },
    );
  });
}
