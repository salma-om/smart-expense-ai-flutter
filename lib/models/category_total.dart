class CategoryTotal {
  final String category;
  final double amountMad;
  final double share;
  final int percent;

  const CategoryTotal({
    required this.category,
    required this.amountMad,
    required this.share,
    this.percent = 0,
  });

  String get percentText {
    if (percent == 0 && amountMad > 0) return '<1 %';
    return '$percent %';
  }
}
