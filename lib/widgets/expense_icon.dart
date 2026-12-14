import 'package:flutter/material.dart';

enum ExpenseGlyph { wallet, plus, trash, edit, shield, info, calendar }

class ExpenseIcon extends StatelessWidget {
  const ExpenseIcon(this.glyph, {super.key, this.size = 21, this.color});

  final ExpenseGlyph glyph;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _ExpensePainter(
        glyph,
        color ?? IconTheme.of(context).color ?? Colors.black,
      ),
    );
  }
}

class _ExpensePainter extends CustomPainter {
  const _ExpensePainter(this.glyph, this.color);

  final ExpenseGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Les tracés reprennent le repère 24 × 24 des icônes de la maquette.
    final scale = size.shortestSide / 24;
    canvas.save();
    canvas.translate(
      (size.width - 24 * scale) / 2,
      (size.height - 24 * scale) / 2,
    );
    canvas.scale(scale);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    void line(double x1, double y1, double x2, double y2) {
      path
        ..moveTo(x1, y1)
        ..lineTo(x2, y2);
    }

    switch (glyph) {
      case ExpenseGlyph.wallet:
        const corner = Radius.circular(3);
        path
          ..moveTo(20, 8)
          ..lineTo(20, 6)
          ..arcToPoint(
            const Offset(18, 4),
            radius: const Radius.circular(2),
            clockwise: false,
          )
          ..lineTo(6, 4)
          ..arcToPoint(const Offset(6, 10), radius: corner, clockwise: false)
          ..lineTo(20, 10)
          ..lineTo(20, 20)
          ..lineTo(6, 20)
          ..arcToPoint(const Offset(3, 17), radius: corner)
          ..lineTo(3, 7)
          ..moveTo(20, 12)
          ..lineTo(15, 12)
          ..lineTo(15, 16)
          ..lineTo(20, 16);
      case ExpenseGlyph.plus:
        line(12, 5, 12, 19);
        line(5, 12, 19, 12);
      case ExpenseGlyph.trash:
        line(3, 6, 21, 6);
        path
          ..moveTo(9, 6)
          ..lineTo(9, 3)
          ..lineTo(15, 3)
          ..lineTo(15, 6)
          ..moveTo(5, 6)
          ..lineTo(6, 21)
          ..lineTo(18, 21)
          ..lineTo(19, 6);
        line(10, 10, 10, 17);
        line(14, 10, 14, 17);
      case ExpenseGlyph.edit:
        path
          ..moveTo(15, 3)
          ..lineTo(21, 9)
          ..lineTo(9, 21)
          ..lineTo(3, 21)
          ..lineTo(3, 15)
          ..close();
        line(12, 6, 18, 12);
      case ExpenseGlyph.shield:
        path
          ..moveTo(12, 3)
          ..lineTo(3, 7)
          ..lineTo(3, 12)
          ..cubicTo(3, 18, 12, 22, 12, 22)
          ..cubicTo(12, 22, 21, 18, 21, 12)
          ..lineTo(21, 7)
          ..close()
          ..moveTo(8, 12)
          ..lineTo(11, 15)
          ..lineTo(16, 9);
      case ExpenseGlyph.info:
        path.addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9));
        line(12, 11, 12, 17);
        line(12, 7, 12.01, 7);
      case ExpenseGlyph.calendar:
        path.addRRect(RRect.fromLTRBR(3, 5, 21, 21, const Radius.circular(3)));
        line(3, 10, 21, 10);
        line(7, 3, 7, 7);
        line(17, 3, 17, 7);
    }
    canvas.drawPath(path, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ExpensePainter oldDelegate) =>
      glyph != oldDelegate.glyph || color != oldDelegate.color;
}
