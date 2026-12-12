part of '../garment_art.dart';

// Футболка спереди и со спины: трикотаж, рукава-рингер с окантовкой цвета отделки,
// вырез-резинка с изнанкой и ярлыком, маленькая вышивка на груди.

/// Рисование футболки.
extension _TeeDrawing on _Atelier {
  void _tee() {
    contact(const Offset(50, 95.5), 58, 4.5);
    final shape = Path()
      ..moveTo(40, 13)
      ..quadraticBezierTo(50, back ? 15.5 : 10.5, 60, 13)
      ..lineTo(75, 17)
      ..quadraticBezierTo(85, 21.5, 91.5, 36)
      ..lineTo(82, 43)
      ..lineTo(74.5, 36.5)
      ..quadraticBezierTo(72.5, 62, 76, 90)
      ..quadraticBezierTo(50, 92.5, 24, 90)
      ..quadraticBezierTo(27.5, 62, 25.5, 36.5)
      ..lineTo(18, 43)
      ..lineTo(8.5, 36)
      ..quadraticBezierTo(15, 21.5, 25, 17)
      ..close();
    fill(shape, base);
    within(shape, () {
      knit(shape.getBounds());
      spot(const Offset(40, 36), 24, 18, _glow(0.06));
      // Окантовка рукавов — цвет отделки (рингер).
      for (final s in [1.0, -1.0]) {
        double sx(double x) => s > 0 ? x : _x(x);
        ribBand(
          Path()
            ..moveTo(sx(93.6), 34.4)
            ..lineTo(sx(80), 44.4),
          trim,
          4.6,
        );
        stitch(
          Path()
            ..moveTo(sx(93.4), 31.8)
            ..lineTo(sx(78.4), 42.8),
        );
        fold(
          Path()
            ..moveTo(sx(80), 23.5)
            ..quadraticBezierTo(sx(81.5), 31, sx(79), 38.5),
          a: 0.18,
        );
        fold(
          Path()
            ..moveTo(sx(73.5), 38)
            ..quadraticBezierTo(sx(67), 47, sx(65.5), 57),
        );
        seam(
          Path()
            ..moveTo(sx(60), 13)
            ..lineTo(sx(75), 17),
        );
        seam(
          Path()
            ..moveTo(sx(75), 17)
            ..quadraticBezierTo(sx(72), 27, sx(74.5), 36.5),
        );
      }
      fold(
        Path()
          ..moveTo(41, 90)
          ..quadraticBezierTo(43.5, 80, 40.5, 70),
        a: 0.18,
      );
      fold(
        Path()
          ..moveTo(60.5, 90)
          ..quadraticBezierTo(58, 81, 61, 72),
        a: 0.18,
      );
      if (back) {
        fold(
          Path()
            ..moveTo(50, 20)
            ..quadraticBezierTo(51.5, 50, 49.5, 86),
          a: 0.1,
          w: 2.5,
        );
      }
      for (final dy in [0.0, 1.1]) {
        stitch(
          Path()
            ..moveTo(23, 87 + dy)
            ..quadraticBezierTo(50, 89.6 + dy, 77, 87 + dy),
        );
      }
    });
    edge(shape, base);
    if (back) {
      final neck = Path()
        ..moveTo(40, 13)
        ..quadraticBezierTo(50, 15.5, 60, 13);
      ribBand(neck, trim, 2.2);
      stitch(
        Path()
          ..moveTo(39.5, 15)
          ..quadraticBezierTo(50, 17.6, 60.5, 15),
      );
      return;
    }
    // Вырез: видна изнанка спинки с ярлыком.
    final hole = Path()
      ..moveTo(40, 13)
      ..quadraticBezierTo(50, 10.5, 60, 13)
      ..cubicTo(57.5, 22, 42.5, 22, 40, 13)
      ..close();
    inside(hole, base);
    within(hole, () {
      c.drawPath(
        Path()
          ..moveTo(40.5, 13.4)
          ..quadraticBezierTo(50, 11.2, 59.5, 13.4),
        _stroke(_dim(trim, 0.2), 1.2),
      );
      label(const Rect.fromLTWH(47.4, 12.6, 5.2, 3.6), _dim(trim, 0.2));
    });
    ribBand(
      Path()
        ..moveTo(40, 13)
        ..quadraticBezierTo(50, 10.5, 60, 13),
      trim,
      1.6,
    );
    ribBand(
      Path()
        ..moveTo(40, 13)
        ..cubicTo(42.5, 22, 57.5, 22, 60, 13),
      trim,
      2.4,
    );
    stitch(
      Path()
        ..moveTo(39.3, 15.2)
        ..cubicTo(42.3, 24.4, 57.7, 24.4, 60.7, 15.2),
    );
    // Маленькая вышивка на груди.
    final mark = Path()
      ..moveTo(63.5, 28)
      ..lineTo(66.5, 25)
      ..lineTo(68.3, 25)
      ..lineTo(65.3, 28)
      ..lineTo(68.3, 31)
      ..lineTo(66.5, 31)
      ..close();
    c
      ..drawPath(mark.shift(const Offset(0.15, 0.3)), Paint()..color = _ink(0.35))
      ..drawPath(mark, Paint()..color = trim);
    within(
      mark,
      () => hatch(mark.getBounds(), angle: math.pi / 4, gap: 0.35, color: _ink(0.12), width: 0.12),
    );
  }
}
