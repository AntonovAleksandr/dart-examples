part of '../garment_art.dart';

// Тренч / пальто (любой цвет, кроме почти чёрного — тот уходит в пуховик):
// лацканы, погоны, карманы с клапаном, ремень `_coatBelt` (спереди — с пряжкой).

/// Рисование тренча.
extension _TrenchDrawing on _Atelier {
  void _trench() {
    contact(const Offset(50, 98), 66, 4);
    final lining = _dim(trim, 0.15);
    final shape = Path()
      ..moveTo(40, 8)
      ..quadraticBezierTo(50, 5, 60, 8)
      ..lineTo(78, 14)
      ..cubicTo(84, 22, 89, 52, 91, 80)
      ..lineTo(91.5, 84.5)
      ..lineTo(83, 86)
      ..cubicTo(82, 64, 80, 46, 77, 36)
      ..lineTo(81, 96)
      ..quadraticBezierTo(50, 98.5, 19, 96)
      ..lineTo(23, 36)
      ..cubicTo(20, 46, 18, 64, 17, 86)
      ..lineTo(8.5, 84.5)
      ..lineTo(9, 80)
      ..cubicTo(11, 52, 16, 22, 22, 14)
      ..close();
    fill(shape, base);
    within(shape, () {
      twill(shape.getBounds(), gap: 0.55, alpha: 0.05);
      spot(const Offset(38, 40), 26, 30, _glow(0.06));
      for (final s in [1.0, -1.0]) {
        double sx(double x) => s > 0 ? x : _x(x);
        seam(
          Path()
            ..moveTo(sx(78), 14)
            ..quadraticBezierTo(sx(79), 26, sx(77), 36),
        );
        fold(
          Path()
            ..moveTo(sx(77.5), 37)
            ..quadraticBezierTo(sx(73), 48, sx(72), 54),
          a: 0.2,
        );
        fold(
          Path()
            ..moveTo(sx(83), 50)
            ..quadraticBezierTo(sx(85.5), 62, sx(86), 76),
          a: 0.16,
        );
        fold(
          Path()
            ..moveTo(sx(70), 60)
            ..quadraticBezierTo(sx(72.5), 78, sx(74), 95),
          a: 0.18,
          w: 1.8,
        );
        fold(
          Path()
            ..moveTo(sx(60), 61)
            ..quadraticBezierTo(sx(61), 80, sx(63), 96),
          a: 0.12,
          w: 1.6,
        );
        // Хлястик на рукаве с пряжкой.
        final strap = Path()
          ..moveTo(sx(83.4), 76.5)
          ..lineTo(sx(90.6), 75.5)
          ..lineTo(sx(90.9), 78.6)
          ..lineTo(sx(83.6), 79.6)
          ..close();
        fill(strap, base, drop: 0.6);
        edge(strap, base);
        metal(Offset(sx(85.4), 78), 0.9, tint: _brass, hole: true);
        stitch(
          Path()
            ..moveTo(sx(83.2), 83.6)
            ..lineTo(sx(91.2), 82.4),
        );
      }
      stitch(
        Path()
          ..moveTo(19.6, 94.2)
          ..quadraticBezierTo(50, 96.7, 80.4, 94.2),
      );
      if (back) {
        // Шлица по центру спинки и средний шов.
        seam(
          Path()
            ..moveTo(50, 16)
            ..lineTo(50, 74),
          a: 0.35,
        );
        final vent = Path()
          ..moveTo(50, 74)
          ..lineTo(50, 97.5);
        c.drawPath(vent, _stroke(_ink(0.55), 0.8, blur: 0.3));
        stitch(
          Path()
            ..moveTo(51.6, 97)
            ..lineTo(51.6, 74)
            ..lineTo(50.2, 72.4),
        );
        fold(
          Path()
            ..moveTo(48, 76)
            ..lineTo(47, 96),
          a: 0.15,
          w: 1.8,
        );
      } else {
        // Борт двубортного пальто.
        c.drawPath(
          Path()
            ..moveTo(51, 38)
            ..lineTo(52.4, 97.6),
          _stroke(_ink(0.45), 0.9, blur: 0.4),
        );
        stitch(
          Path()
            ..moveTo(53.4, 38.5)
            ..lineTo(54.8, 96.5),
        );
      }
    });
    edge(shape, base);

    if (back) {
      // Воротник со спины и кокетка-накидка.
      final yoke = Path()
        ..moveTo(23.4, 14.5)
        ..lineTo(40, 8.5)
        ..lineTo(60, 8.5)
        ..lineTo(76.6, 14.5)
        ..quadraticBezierTo(78.3, 22, 78.4, 30)
        ..lineTo(50, 36)
        ..lineTo(21.6, 30)
        ..quadraticBezierTo(21.7, 22, 23.4, 14.5)
        ..close();
      fill(yoke, base, drop: 0.8, shade: 0.8);
      within(yoke, () => twill(yoke.getBounds(), gap: 0.55, alpha: 0.05));
      edge(yoke, base);
      stitch(
        Path()
          ..moveTo(22, 28.8)
          ..lineTo(50, 34.7)
          ..lineTo(78, 28.8),
      );
      final collar = Path()
        ..moveTo(39.5, 7.5)
        ..quadraticBezierTo(50, 4.2, 60.5, 7.5)
        ..lineTo(66, 13)
        ..quadraticBezierTo(50, 17.5, 34, 13)
        ..close();
      fill(collar, base, drop: 0.8);
      within(collar, () => twill(collar.getBounds(), gap: 0.55, alpha: 0.05));
      edge(collar, base);
      stitch(
        Path()
          ..moveTo(35.4, 12.2)
          ..quadraticBezierTo(50, 16.2, 64.6, 12.2),
      );
      _coatBelt(buckle: false);
      return;
    }

    // Вырез с подкладкой цвета отделки, лацканы с вырезом-«нотчем».
    final opening = Path()
      ..moveTo(40, 8)
      ..quadraticBezierTo(50, 5, 60, 8)
      ..lineTo(51.5, 38)
      ..lineTo(48.5, 38)
      ..close();
    inside(opening, lining);
    within(opening, () => grain(opening.getBounds(), count: 60, alpha: 0.1));
    for (final s in [1.0, -1.0]) {
      double sx(double x) => s > 0 ? x : _x(x);
      final lapel = Path()
        ..moveTo(sx(59.5), 8)
        ..lineTo(sx(65), 10)
        ..lineTo(sx(66.8), 15.6)
        ..lineTo(sx(64), 17.2)
        ..lineTo(sx(69.5), 20)
        ..lineTo(sx(s > 0 ? 51 : 49), 39)
        ..close();
      fill(lapel, base, drop: 1);
      within(lapel, () {
        twill(lapel.getBounds(), gap: 0.55, alpha: 0.05);
        seam(
          Path()
            ..moveTo(sx(64), 17.2)
            ..lineTo(sx(60.6), 12.6),
          a: 0.3,
        );
        // Перегиб лацкана — светлая кромка.
        c.drawPath(
          Path()
            ..moveTo(sx(59.5), 8.4)
            ..lineTo(sx(s > 0 ? 51.2 : 48.8), 38.4),
          _stroke(_glow(0.14), 0.7),
        );
      });
      edge(lapel, base);
      stitch(
        Path()
          ..moveTo(sx(65.3), 11)
          ..lineTo(sx(66), 15.2)
          ..moveTo(sx(68.2), 20.4)
          ..lineTo(sx(s > 0 ? 52.6 : 47.4), 37.2),
      );
      // Погон с пуговицей.
      final epaulet = Path()
        ..moveTo(sx(66), 11.2)
        ..lineTo(sx(77.4), 14.6)
        ..lineTo(sx(76.8), 17.6)
        ..lineTo(sx(65.6), 14.2)
        ..close();
      fill(epaulet, base, drop: 0.7);
      edge(epaulet, base);
      button(Offset(sx(67.6), 12.9), 0.9, trim);
      // Карман с клапаном.
      final flap = Path()
        ..moveTo(sx(64), 66)
        ..lineTo(sx(75.6), 65)
        ..lineTo(sx(76), 70)
        ..lineTo(sx(64.4), 71)
        ..close();
      fill(flap, base, drop: 0.8);
      edge(flap, base);
      stitch(
        Path()
          ..moveTo(sx(64.8), 69.9)
          ..lineTo(sx(75.4), 69),
      );
    }
    _coatBelt(buckle: true);
    for (final y in [44.0, 68.0, 78.0]) {
      button(Offset(43.5, y), 1.4, trim);
      button(Offset(58.5, y), 1.4, trim);
    }
  }

  void _coatBelt({required bool buckle}) {
    final belt = Path()
      ..moveTo(21.4, 53.6)
      ..quadraticBezierTo(50, 54.4, 78.6, 53.6)
      ..lineTo(78.9, 59.4)
      ..quadraticBezierTo(50, 60.2, 21.1, 59.4)
      ..close();
    fill(belt, base, drop: 1);
    within(belt, () {
      twill(belt.getBounds(), gap: 0.55, alpha: 0.05);
      stitch(
        Path()
          ..moveTo(21.4, 54.6)
          ..quadraticBezierTo(50, 55.4, 78.6, 54.6),
      );
      stitch(
        Path()
          ..moveTo(21.4, 58.4)
          ..quadraticBezierTo(50, 59.2, 78.6, 58.4),
      );
    });
    edge(belt, base);
    for (final x in [24.0, 76.0]) {
      final loop = Path()..addRect(Rect.fromLTWH(x - 1, 52.6, 2, 7.8));
      fill(loop, base, drop: 0.6);
      edge(loop, base);
    }
    if (!buckle) return;
    // Хвост ремня свисает, пряжка — металл.
    final tail = Path()
      ..moveTo(40, 54.5)
      ..quadraticBezierTo(37, 62, 35.4, 72)
      ..lineTo(36.8, 74.4)
      ..lineTo(39.4, 72.6)
      ..quadraticBezierTo(41, 63, 43.4, 58.8)
      ..close();
    fill(tail, base, drop: 1);
    within(tail, () => twill(tail.getBounds(), gap: 0.55, alpha: 0.05));
    edge(tail, base);
    stitch(
      Path()
        ..moveTo(41.3, 57)
        ..quadraticBezierTo(39, 64, 37.4, 72),
    );
    final frame = RRect.fromRectAndRadius(
      const Rect.fromLTWH(40.6, 52.4, 6.6, 8.6),
      const Radius.circular(1.2),
    );
    c
      ..drawRRect(frame.shift(const Offset(0.3, 0.6)), _stroke(_ink(0.45), 1.3, blur: 0.5))
      ..drawRRect(
        frame,
        _stroke(_brass, 1.2)
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_brassLight, _brass, Color(0xFF6B5220)],
          ).createShader(frame.outerRect),
      )
      ..drawLine(const Offset(43.9, 53), const Offset(43.9, 60.4), _stroke(_mix(_brass, _white, 0.3), 0.55));
  }
}
