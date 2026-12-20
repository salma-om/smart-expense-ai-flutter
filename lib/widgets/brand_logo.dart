import 'package:flutter/material.dart';


class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 32, this.showShadow = false});

  final double size;

  final bool showShadow;

  static const String asset = 'assets/branding/logo_app.png';

  @override
  Widget build(BuildContext context) {
    final Widget logo = ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        semanticLabel: 'Logo SmartExpense IA',
      ),
    );
    if (!showShadow) return logo;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.26),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF244681).withAlpha(28),
            blurRadius: size * 0.28,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: logo,
    );
  }
}
