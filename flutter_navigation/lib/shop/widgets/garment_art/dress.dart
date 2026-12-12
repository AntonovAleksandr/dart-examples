part of '../garment_art.dart';

// Платье: лиф с вытачками и юбка-клёш, пояс с узлом.
//   • `_drape` — клин тени или света в юбке, сходится к талии;
//   • спереди — планка с пуговицами, со спины — потайная молния.

/// Рисование платья.
extension _DressDrawing on _Atelier {
  void _dress() {
    contact(const Offset(50, 96.5), 70, 4);
    final shape = Path()
      ..moveTo(39, 8)
      ..cubicTo(41, back ? 11 : 17, 59, back ? 11 : 17, 61, 8)
      ..lineTo(66, 9.5)
      ..cubicTo(67.5, 14, 69.5, 17.5, 71.5, 21)
      ..quadraticBezierTo(68.5, 24.5, 64.5, 25.5)
      ..quadraticBezierTo(62, 35, 60.5, 44)
      ..cubicTo(68, 58, 80, 78, 86, 92)
      ..quadraticBezierTo(81, 95.5, 75, 93)
      ..quadraticBezierTo(69, 96.5, 62, 93.5)
      ..quadraticBezierTo(56, 96.8, 50, 94)
      ..quadraticBezierTo(44, 96.8, 38, 93.5)
      ..quadraticBezierTo(31, 96.5, 25, 93)
      ..quadraticBezierTo(19, 95.5, 14, 92)
      ..cubicTo(20, 78, 32, 58, 39.5, 44)
      ..quadraticBezierTo(38, 35, 35.5, 25.5)
      ..quadraticBezierTo(31.5, 24.5, 28.5, 21)
      ..cubicTo(30.5, 17.5, 32.5, 14, 34, 9.5)
      ..close();
    fill(shape, base);
    within(shape, () {
      grain(shape.getBounds(), count: 220, dot: 0.45, alpha: 0.07);
      hatch(shape.getBounds(), angle: math.pi / 5, gap: 0.9, color: _glow(0.025), width: 0.3);
      // Клёш: клинья тени (впадины) и света (гребни) сходятся к талии.
      for (final xv in [25.0, 38.0, 50.0, 62.0, 75.0]) {
        final xw = 50 + (xv - 50) * 0.32;
        _drape(xw, xv, 3.6, _ink(0.26));
      }
      for (final xr in [19.0, 31.0, 44.0, 56.0, 69.0, 81.0]) {
        final xw = 50 + (xr - 50) * 0.32;
        _drape(xw, xr, 3.0, _glow(0.1));
      }
      // Вертикальный свет: юбка светлее у талии.
      c.drawRect(
        const Rect.fromLTRB(10, 44, 90, 98),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_ink(0.12), _ink(0), _ink(0.12)],
            stops: const [0, 0.35, 1],
          ).createShader(const Rect.fromLTRB(10, 44, 90, 98)),
      );
      // Вытачки лифа и подол.
      fold(
        Path()
          ..moveTo(43.5, 29)
          ..lineTo(44.5, 42),
        a: 0.18,
        w: 1.1,
      );
      fold(
        Path()
          ..moveTo(56.5, 29)
          ..lineTo(55.5, 42),
        a: 0.18,
        w: 1.1,
      );
      stitch(
        Path()
          ..moveTo(14.5, 90.6)
          ..quadraticBezierTo(19, 93.8, 25, 91.4)
          ..quadraticBezierTo(31, 94.8, 38, 91.9)
          ..quadraticBezierTo(44, 95.1, 50, 92.4)
          ..quadraticBezierTo(56, 95.1, 62, 91.9)
          ..quadraticBezierTo(69, 94.8, 75, 91.4)
          ..quadraticBezierTo(81, 93.8, 85.5, 90.6),
      );
      for (final s in [1.0, -1.0]) {
        double sx(double x) => s > 0 ? x : _x(x);
        stitch(
          Path()
            ..moveTo(sx(70.2), 19.4)
            ..quadraticBezierTo(sx(67.6), 22.4, sx(64.4), 23.4),
        );
        seam(
          Path()
            ..moveTo(sx(61), 8)
            ..lineTo(sx(66), 9.5),
        );
      }
      if (back) {
        // Потайная молния по спинке.
        seam(
          Path()
            ..moveTo(50, 11)
            ..lineTo(50, 54),
          a: 0.5,
        );
        stitch(
          Path()
            ..moveTo(48.9, 11.5)
            ..lineTo(48.9, 54),
        );
        stitch(
          Path()
            ..moveTo(51.1, 11.5)
            ..lineTo(51.1, 54),
        );
      } else {
        // Планка с пуговицами.
        stitch(
          Path()
            ..moveTo(48.4, 15.5)
            ..lineTo(48.4, 42),
        );
        stitch(
          Path()
            ..moveTo(51.6, 15.5)
            ..lineTo(51.6, 42),
        );
        seam(
          Path()
            ..moveTo(50, 15.5)
            ..lineTo(50, 42),
          a: 0.2,
        );
      }
    });
    edge(shape, base);
    // Вырез.
    if (!back) {
      final hole = Path()
        ..moveTo(39, 8)
        ..quadraticBezierTo(50, 5.5, 61, 8)
        ..cubicTo(59, 17, 41, 17, 39, 8)
        ..close();
      inside(hole, base);
      within(hole, () => label(const Rect.fromLTWH(47.6, 7.6, 4.8, 3.2), _dim(base, 0.2)));
      c.drawPath(
        Path()
          ..moveTo(39, 8)
          ..cubicTo(41, 17, 59, 17, 61, 8),
        _stroke(_lit(base, 0.1), 0.9),
      );
      stitch(
        Path()
          ..moveTo(38.4, 9.4)
          ..cubicTo(40.6, 18.6, 59.4, 18.6, 61.6, 9.4),
      );
      for (final y in [20.0, 27.0, 34.0]) {
        button(Offset(50, y), 1.3, _lit(trim, 0.15));
      }
    } else {
      c.drawPath(
        Path()
          ..moveTo(39, 8)
          ..cubicTo(41, 11, 59, 11, 61, 8),
        _stroke(_dim(base, 0.25), 0.9),
      );
      stitch(
        Path()
          ..moveTo(38.6, 9.6)
          ..cubicTo(40.8, 12.6, 59.2, 12.6, 61.4, 9.6),
      );
      // Бегунок молнии.
      final pull = RRect.fromRectAndRadius(
        const Rect.fromLTWH(49.2, 10.5, 1.6, 3.6),
        const Radius.circular(0.5),
      );
      c.drawRRect(
        pull,
        Paint()
          ..shader = const LinearGradient(colors: [_white, _silver, Color(0xFF6E737A)])
              .createShader(pull.outerRect),
      );
    }
    // Пояс в цвет отделки, на лицевой — узел с концами.
    final belt = Path()
      ..moveTo(39.6, 42.2)
      ..lineTo(60.4, 42.2)
      ..lineTo(60.9, 46.2)
      ..lineTo(39.1, 46.2)
      ..close();
    fill(belt, trim, drop: 0.7);
    within(belt, () => hatch(belt.getBounds(), angle: 0, gap: 0.6, color: _ink(0.06), width: 0.2));
    edge(belt, trim);
    if (!back) {
      final tails = [
        Path()
          ..moveTo(55, 45)
          ..quadraticBezierTo(56.5, 52, 55.5, 60)
          ..lineTo(58, 59.2)
          ..quadraticBezierTo(58.5, 52, 57.5, 45)
          ..close(),
        Path()
          ..moveTo(56, 45)
          ..quadraticBezierTo(60, 50, 61.5, 56.5)
          ..lineTo(63.5, 55)
          ..quadraticBezierTo(61.5, 49, 58, 44.5)
          ..close(),
      ];
      for (final t in tails) {
        fill(t, trim, drop: 0.6);
        edge(t, trim);
      }
      final knot = Path()
        ..addRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(54.2, 41.4, 4.4, 5.6), const Radius.circular(1.6)),
        );
      fill(knot, trim, drop: 0.6);
      fold(
        Path()
          ..moveTo(55, 42.5)
          ..quadraticBezierTo(56.5, 44, 55.4, 46),
        a: 0.3,
        w: 0.7,
      );
      edge(knot, trim);
    }
  }

  void _drape(double xw, double xh, double half, Color col) {
    final p = Path()
      ..moveTo(xw - 0.6, 44)
      ..quadraticBezierTo(xh - half * 0.7, 72, xh - half, 97)
      ..lineTo(xh + half, 97)
      ..quadraticBezierTo(xh + half * 0.7, 72, xw + 0.6, 44)
      ..close();
    final b = p.getBounds();
    c.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(colors: [col.withValues(alpha: 0), col, col.withValues(alpha: 0)])
            .createShader(Rect.fromLTRB(b.left, b.top, b.right, b.bottom))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8),
    );
  }
}
