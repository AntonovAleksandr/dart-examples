part of '../garment_art.dart';

// Худи: капюшон (спереди — с подкладкой и шнурками, сзади — с центральным швом),
// манжеты и пояс-резинка, карман-кенгуру, люверсы.

/// Рисование худи.
extension _HoodieDrawing on _Atelier {
  void _hoodie() {
    contact(const Offset(50, 94.5), 62, 4.5);
    final hoodBack = Path()
      ..moveTo(31, 27)
      ..cubicTo(28, 10, 40, 2.5, 50, 2.5)
      ..cubicTo(60, 2.5, 72, 10, 69, 27)
      ..close();
    if (!back) {
      fill(hoodBack, _dim(base, 0.12));
      within(hoodBack, () => grain(hoodBack.getBounds()));
      edge(hoodBack, base);
      final opening = Path()
        ..moveTo(37, 30)
        ..cubicTo(35.5, 15, 43, 9, 50, 9)
        ..cubicTo(57, 9, 64.5, 15, 63, 30)
        ..close();
      inside(opening, base);
      // Подкладка капюшона чуть отдаёт цветом отделки.
      within(
        opening,
        () => spot(const Offset(50, 30), 22, 14, _mix(base, trim, 0.4).withValues(alpha: 0.35)),
      );
      c.drawPath(
        Path()
          ..moveTo(37, 30)
          ..cubicTo(35.5, 15, 43, 9, 50, 9)
          ..cubicTo(57, 9, 64.5, 15, 63, 30),
        _stroke(_lit(base, 0.08), 2.2),
      );
      stitch(
        Path()
          ..moveTo(34.8, 29)
          ..cubicTo(33.4, 13.5, 42, 6.8, 50, 6.8)
          ..cubicTo(58, 6.8, 66.6, 13.5, 65.2, 29),
      );
    }
    final shape = Path()
      ..moveTo(35, 22)
      ..quadraticBezierTo(50, back ? 26 : 40, 65, 22)
      ..lineTo(77, 25)
      ..cubicTo(85, 32, 89, 55, 91, 78)
      ..lineTo(92.5, 87.5)
      ..lineTo(84, 88)
      ..lineTo(83, 79)
      ..cubicTo(82, 62, 79, 50, 75, 42)
      ..lineTo(75, 80)
      ..lineTo(74.5, 90)
      ..quadraticBezierTo(50, 91.5, 25.5, 90)
      ..lineTo(25, 80)
      ..lineTo(25, 42)
      ..cubicTo(21, 50, 18, 62, 17, 79)
      ..lineTo(16, 88)
      ..lineTo(7.5, 87.5)
      ..lineTo(9, 78)
      ..cubicTo(11, 55, 15, 32, 23, 25)
      ..close();
    fill(shape, base);
    within(shape, () {
      grain(shape.getBounds(), count: 340, alpha: 0.08);
      spot(const Offset(42, 40), 26, 22, _glow(0.06));
      for (final s in [1.0, -1.0]) {
        double sx(double x) => s > 0 ? x : _x(x);
        seam(
          Path()
            ..moveTo(sx(77), 25)
            ..quadraticBezierTo(sx(78.5), 34, sx(75), 42),
        );
        seam(
          Path()
            ..moveTo(sx(65), 22)
            ..lineTo(sx(77), 25),
        );
        fold(
          Path()
            ..moveTo(sx(75.5), 43)
            ..quadraticBezierTo(sx(70), 50, sx(68), 58),
        );
        fold(
          Path()
            ..moveTo(sx(83), 64)
            ..quadraticBezierTo(sx(86.5), 66, sx(89), 64),
          a: 0.2,
        );
        fold(
          Path()
            ..moveTo(sx(84), 71)
            ..quadraticBezierTo(sx(87.5), 73.5, sx(90.5), 71.5),
          a: 0.2,
        );
        fold(
          Path()
            ..moveTo(sx(80.5), 36)
            ..quadraticBezierTo(sx(84), 48, sx(85), 58),
          a: 0.16,
        );
      }
      for (final x in [33.0, 46.0, 59.0]) {
        fold(
          Path()
            ..moveTo(x, 79.5)
            ..quadraticBezierTo(x + 3, 76.5, x + 6.5, 79.5),
          a: 0.2,
          w: 1.1,
        );
      }
      if (back) {
        fold(
          Path()
            ..moveTo(50, 30)
            ..quadraticBezierTo(48.5, 55, 50.5, 78),
          a: 0.1,
          w: 3,
        );
      }
    });
    edge(shape, base);
    // Манжеты и пояс-резинка.
    ribs(
      Path()
        ..moveTo(91, 78)
        ..lineTo(92.5, 87.5)
        ..lineTo(84, 88)
        ..lineTo(83, 79)
        ..close(),
      base,
    );
    ribs(
      Path()
        ..moveTo(9, 78)
        ..lineTo(7.5, 87.5)
        ..lineTo(16, 88)
        ..lineTo(17, 79)
        ..close(),
      base,
    );
    ribs(
      Path()
        ..moveTo(25, 80)
        ..lineTo(75, 80)
        ..lineTo(74.5, 90)
        ..quadraticBezierTo(50, 91.5, 25.5, 90)
        ..close(),
      base,
    );

    if (back) {
      // Капюшон со спины: стоит над плечами, центральный шов.
      final hood = Path()
        ..moveTo(31.5, 26)
        ..cubicTo(28.5, 8, 40, 2, 50, 2)
        ..cubicTo(60, 2, 71.5, 8, 68.5, 26)
        ..quadraticBezierTo(50, 31, 31.5, 26)
        ..close();
      fill(hood, base);
      within(hood, () {
        grain(hood.getBounds());
        seam(
          Path()
            ..moveTo(50, 2)
            ..quadraticBezierTo(50.8, 15, 50, 29.5),
          a: 0.45,
        );
        stitch(
          Path()
            ..moveTo(48.8, 2.5)
            ..quadraticBezierTo(49.6, 15, 48.8, 29.5),
        );
        stitch(
          Path()
            ..moveTo(51.2, 2.5)
            ..quadraticBezierTo(52, 15, 51.2, 29.5),
        );
        fold(
          Path()
            ..moveTo(38, 22)
            ..quadraticBezierTo(41, 14, 46, 9),
          a: 0.16,
        );
        fold(
          Path()
            ..moveTo(62, 23)
            ..quadraticBezierTo(60, 15, 55, 9),
          a: 0.18,
        );
        spot(const Offset(50, 28), 40, 6, _ink(0.25));
      });
      edge(hood, base);
      return;
    }
    // Карман-кенгуру: прорези по бокам, отстрочка.
    final pocket = Path()
      ..moveTo(34, 58)
      ..lineTo(66, 58)
      ..quadraticBezierTo(70, 64, 73, 72)
      ..lineTo(73, 80)
      ..lineTo(27, 80)
      ..lineTo(27, 72)
      ..quadraticBezierTo(30, 64, 34, 58)
      ..close();
    fill(pocket, base, drop: 0.6, shade: 0.7);
    within(pocket, () {
      grain(pocket.getBounds(), count: 120);
      spot(const Offset(29, 70), 4, 14, _ink(0.35));
      spot(const Offset(71, 70), 4, 14, _ink(0.35));
    });
    edge(pocket, base);
    stitch(
      Path()
        ..moveTo(34.6, 59.2)
        ..lineTo(65.4, 59.2),
    );
    stitch(
      Path()
        ..moveTo(35.6, 59.2)
        ..quadraticBezierTo(31.6, 65, 28.6, 72),
    );
    stitch(
      Path()
        ..moveTo(64.4, 59.2)
        ..quadraticBezierTo(68.4, 65, 71.4, 72),
    );
    // Люверсы и шнурки с металлическими наконечниками.
    for (final (x0, x1, y1) in [(45.5, 44.5, 50.0), (54.5, 56.0, 52.5)]) {
      final cord = Path()
        ..moveTo(x0, 28.5)
        ..cubicTo(x0 - 0.5, 36, x1 - 0.5, 42, x1, y1);
      c
        ..drawPath(cord.shift(const Offset(0.4, 0.8)), _stroke(_ink(0.35), 1.4, blur: 0.5))
        ..drawPath(cord, _stroke(trim, 1.3))
        ..drawPath(cord.shift(const Offset(-0.3, 0)), _stroke(_lit(trim, 0.35).withValues(alpha: 0.5), 0.4));
      final tip = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x1, y1 + 1.6), width: 1.6, height: 3.4),
        const Radius.circular(0.6),
      );
      c.drawRRect(
        tip,
        Paint()
          ..shader = const LinearGradient(
            colors: [_white, _silver, Color(0xFF6E737A)],
            stops: [0, 0.35, 1],
          ).createShader(tip.outerRect),
      );
      metal(Offset(x0, 28.5), 1.25, hole: true);
    }
  }
}
