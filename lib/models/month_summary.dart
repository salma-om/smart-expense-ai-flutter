class MonthSummary {
  final String monthKey;
  final double spent;
  final double budget;
  final double ratio;

  const MonthSummary({
    required this.monthKey,
    required this.spent,
    required this.budget,
    required this.ratio,
  });
}
