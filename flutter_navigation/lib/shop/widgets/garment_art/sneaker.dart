part of '../garment_art.dart';

// Кеды: спереди — профиль носком вправо, сзади — `_sneakerHeel` (задник и петля).
//   • накладки со строчкой, шнуровка с люверсами, подошва — пена + резина с протектором.

/// Рисование кед.
extension _SneakerDrawing on _Atelier {
  Color get _lace => trim;
  static const _foam = Color(0xFFEEEAE2);
  static const _rubber = Color(0xFF4A4642);

  void _sneaker() {
    contact(const Offset(52, 84.5), 92, 4.5, a: 0.65);
    final upper = Path()
      ..moveTo(8, 69)
      ..cubicTo(5, 58, 6, 46, 10, 40)
      ..quadraticBezierTo(12, 37, 17, 37.5)
      ..cubicTo(24, 38.5, 28, 40, 33, 41)
      ..quadraticBezierTo(37, 41.5, 39, 38)
      ..lineTo(41.5, 30.5)
      ..quadraticBezierTo(43.5, 28, 47, 29.5)
      ..lineTo(49.5, 30.5)
      ..cubicTo(56, 33.5, 66, 40, 76, 48.5)
      ..cubicTo(79.5, 52, 81.5, 56, 84, 59)
      ..cubicTo(91, 63.5, 94.5, 67, 93.5, 72)
      ..lineTo(16, 74)
      ..quadraticBezierTo(9, 73.5, 8, 69)
      ..close();
    fill(upper, base, shade: 1.1);
    within(upper, () {
      grain(upper.getBounds(), count: 200, dot: 0.45, alpha: 0.07);
      spot(const Offset(55, 58), 30, 12, _glow(0.07));
      // Язычок над шнуровкой — мягкий, чуть темнее.
      final tongue = Path()
        ..moveTo(41.5, 30.5)
        ..quadraticBezierTo(43.5, 28, 47, 29.5)
        ..lineTo(49.5, 30.5)
        ..cubicTo(56, 33.5, 66, 40, 76, 48.5)
        ..lineTo(74, 56)
        ..lineTo(44, 40)
        ..close();
      fill(tongue, _dim(base, 0.08), drop: 0, shade: 0.8);
      grain(tongue.getBounds(), count: 80, dot: 0.6, alpha: 0.1);
      // Носок-«мадгард», задник, боковая полоса — накладки со строчкой.
      final toe = Path()
        ..moveTo(75.5, 55.5)
        ..cubicTo(79, 61, 79.5, 68, 77.5, 75)
        ..lineTo(96, 75)
        ..lineTo(96, 60)
        ..close();
      fill(toe, _dim(base, 0.03), drop: 0.6);
      stitch(
        Path()
          ..moveTo(74.3, 56.2)
          ..cubicTo(77.6, 61.6, 78.1, 68.2, 76.2, 74.5),
        color: thread,
      );
      final heel = Path()
        ..moveTo(4, 74)
        ..lineTo(4, 44)
        ..lineTo(12, 40.5)
        ..cubicTo(18, 47, 22, 57, 24.5, 74.5)
        ..close();
      fill(heel, _mix(base, trim, 0.85), drop: 0.7);
      within(heel, () => grain(heel.getBounds(), count: 60, alpha: 0.1));
      stitch(
        Path()
          ..moveTo(13.4, 41.6)
          ..cubicTo(19.2, 48, 23, 58, 25.6, 73.6),
        color: _dim(trim, 0.2),
      );
      final stripe = Path()
        ..moveTo(27, 71.5)
        ..cubicTo(38, 62, 50, 54.5, 66, 50.5)
        ..lineTo(67.8, 54)
        ..cubicTo(54, 57.5, 42, 64, 32, 72)
        ..close();
      fill(stripe, trim, drop: 0.7);
      stitch(
        Path()
          ..moveTo(28.6, 71)
          ..cubicTo(39, 62.4, 51, 55.6, 66.2, 51.6),
        color: _dim(trim, 0.25),
        dash: 0.7,
        gap: 0.5,
        width: 0.22,
      );
      // Перфорация на носке.
      final holes = <Offset>[];
      for (var row = 0; row < 3; row++) {
        for (var col = 0; col < 4; col++) {
          holes.add(Offset(82 + col * 2.6 + row * 0.8, 63.5 + row * 2.2 - col * 0.2));
        }
      }
      c.drawPoints(
        ui.PointMode.points,
        holes,
        Paint()
          ..strokeWidth = 0.7
          ..strokeCap = StrokeCap.round
          ..color = _ink(0.35),
      );
      fold(
        Path()
          ..moveTo(70, 58)
          ..quadraticBezierTo(73, 62, 72, 68),
        a: 0.14,
        w: 1,
      );
      // Обрез у подошвы — тень.
      spot(const Offset(50, 74), 90, 2.5, _ink(0.3));
    });
    edge(upper, base);
    // Язычок с ярлычком.
    final tongueTag = RRect.fromRectAndRadius(
      const Rect.fromLTWH(43, 30.2, 4.2, 3.2),
      const Radius.circular(0.4),
    );
    c.drawRRect(tongueTag, Paint()..color = trim);
    // Мягкий кант по краю задника и пяточная петля.
    c
      ..drawPath(
        Path()
          ..moveTo(10.5, 40)
          ..quadraticBezierTo(12.5, 37.5, 17, 38)
          ..cubicTo(24, 39, 28, 40.5, 33, 41.5)
          ..quadraticBezierTo(37, 42, 39, 38.5),
        _stroke(_dim(base, 0.15), 2),
      )
      ..drawPath(
        Path()
          ..moveTo(10.5, 39.4)
          ..quadraticBezierTo(12.5, 36.9, 17, 37.4)
          ..cubicTo(24, 38.4, 28, 39.9, 33, 40.9),
        _stroke(_glow(0.18), 0.5),
      );
    final tab = Path()
      ..moveTo(8.4, 41)
      ..quadraticBezierTo(6.5, 37, 9, 34)
      ..lineTo(11.6, 34.6)
      ..quadraticBezierTo(10.2, 37.5, 11.6, 40)
      ..close();
    fill(tab, trim, drop: 0.5);
    edge(tab, trim);
    // Шнуровка: накладка с люверсами, перекрёстные шнурки.
    final eyestay = Path()
      ..moveTo(49, 32.5)
      ..cubicTo(57, 41, 66, 48.5, 75.5, 54.5)
      ..lineTo(73.5, 58)
      ..cubicTo(64, 52, 55, 45, 46.8, 37)
      ..close();
    fill(eyestay, _dim(base, 0.06), drop: 0.6);
    edge(eyestay, base);
    stitch(
      Path()
        ..moveTo(47.6, 36.6)
        ..cubicTo(55.6, 44.4, 64.4, 51.4, 73.6, 57.2),
      color: thread,
      dash: 0.6,
      gap: 0.5,
      width: 0.22,
    );
    const eyelets = [
      Offset(50, 36.2),
      Offset(54.6, 40.6),
      Offset(59.4, 44.8),
      Offset(64.2, 48.6),
      Offset(69.2, 52.2),
    ];
    for (final e in eyelets) {
      metal(e, 0.95, hole: true);
    }
    for (final e in eyelets) {
      final bar = Path()
        ..moveTo(e.dx, e.dy)
        ..quadraticBezierTo(e.dx + 0.6, e.dy - 2.6, e.dx + 2.6, e.dy - 4);
      c
        ..drawPath(bar.shift(const Offset(0.3, 0.5)), _stroke(_ink(0.35), 1.2, blur: 0.3))
        ..drawPath(bar, _stroke(_lace, 1.1))
        ..drawPath(
          bar.shift(const Offset(-0.15, -0.2)),
          _stroke(_lit(_lace, 0.4).withValues(alpha: 0.6), 0.35),
        );
    }
    // Бантик.
    final bow = Path()
      ..moveTo(50, 33)
      ..cubicTo(46, 27, 40, 28.5, 42.5, 32)
      ..cubicTo(44, 34, 47.5, 34, 50, 33)
      ..moveTo(50, 33)
      ..cubicTo(52, 26.5, 58.5, 26, 56.5, 30.5)
      ..cubicTo(55, 33, 52, 33.6, 50, 33)
      ..moveTo(50, 33)
      ..cubicTo(47, 39, 44.5, 43, 43.5, 47.5)
      ..moveTo(50, 33)
      ..cubicTo(50, 39, 50.4, 43, 51.6, 47);
    c
      ..drawPath(bow.shift(const Offset(0.3, 0.6)), _stroke(_ink(0.35), 1.1, blur: 0.4))
      ..drawPath(bow, _stroke(_lace, 1))
      ..drawPath(bow.shift(const Offset(-0.15, -0.2)), _stroke(_lit(_lace, 0.4).withValues(alpha: 0.5), 0.3));
    for (final tip in const [Offset(43.5, 47.5), Offset(51.6, 47)]) {
      c.drawLine(tip, tip.translate(0, 1.6), _stroke(_dim(_lace, 0.4), 1)..strokeCap = StrokeCap.butt);
    }
    // Подошва: вспененная средняя часть, резина с протектором.
    final sole = Path()
      ..moveTo(7, 67)
      ..quadraticBezierTo(6, 75, 7, 79)
      ..quadraticBezierTo(8, 84, 13, 84)
      ..lineTo(76, 84)
      ..cubicTo(87, 84, 93.5, 80.5, 96, 74)
      ..cubicTo(96.8, 71.5, 95, 70, 93, 71)
      ..cubicTo(86, 74, 78, 74.5, 70, 74.3)
      ..lineTo(16, 73)
      ..quadraticBezierTo(9, 72.6, 7, 67)
      ..close();
    fill(sole, _foam, drop: 0, shade: 0.7);
    within(sole, () {
      grain(sole.getBounds(), count: 120, dot: 0.4, alpha: 0.06);
      c.drawRect(const Rect.fromLTRB(0, 80.6, 100, 86), Paint()..color = _rubber);
      final treads = Path();
      for (var x = 9.0; x < 92; x += 2.2) {
        treads
          ..moveTo(x, 81.6)
          ..lineTo(x, 86);
      }
      c
        ..drawPath(treads, _stroke(_ink(0.5), 0.6)..strokeCap = StrokeCap.butt)
        ..drawLine(const Offset(0, 80.8), const Offset(100, 80.8), _stroke(_glow(0.18), 0.4))
        ..drawPath(
          Path()
            ..moveTo(8, 77.5)
            ..lineTo(93, 77.8),
          _stroke(_ink(0.12), 0.6),
        );
      stitch(
        Path()
          ..moveTo(14, 74.6)
          ..lineTo(70, 75.8)
          ..cubicTo(80, 75.8, 88, 75, 94, 72.6),
        color: _ink(0.35),
        dash: 0.8,
        gap: 0.6,
        width: 0.25,
      );
      spot(const Offset(40, 76), 60, 2, _glow(0.4));
    });
    edge(sole, _foam);
  }

  /// Кеды со спины: задник, пяточная петля, протектор.
  void _sneakerHeel() {
    contact(const Offset(50, 91), 62, 4.5, a: 0.65);
    // Язычок и шнурки выглядывают из-за проёма.
    final tongue = Path()..addRRect(RRect.fromLTRBR(37, 31, 63, 46, const Radius.circular(8)));
    fill(tongue, _dim(base, 0.06), drop: 0.5);
    within(tongue, () => grain(tongue.getBounds(), count: 60, dot: 0.6, alpha: 0.1));
    for (var i = 0; i < 2; i++) {
      final y = 36.5 + i * 3.2;
      c
        ..drawLine(Offset(39, y + 0.8), Offset(61, y), _stroke(_ink(0.3), 1.4, blur: 0.3))
        ..drawLine(Offset(39, y + 0.4), Offset(61, y - 0.4), _stroke(_lace, 1.2));
    }
    final opening = Path()..addOval(const Rect.fromLTRB(32.5, 36, 67.5, 48));
    inside(opening, base);
    final heel = Path()
      ..moveTo(28, 82)
      ..cubicTo(26, 66, 28, 52, 32.5, 41)
      ..quadraticBezierTo(41, 45.5, 50, 46)
      ..quadraticBezierTo(59, 45.5, 67.5, 41)
      ..cubicTo(72, 52, 74, 66, 72, 82)
      ..close();
    fill(heel, base, shade: 1.1);
    within(heel, () {
      grain(heel.getBounds(), count: 140, dot: 0.45, alpha: 0.07);
      final counter = Path()
        ..moveTo(27, 84)
        ..cubicTo(27.5, 70, 30, 63, 34, 60)
        ..quadraticBezierTo(50, 52, 66, 60)
        ..cubicTo(70, 63, 72.5, 70, 73, 84)
        ..close();
      fill(counter, _mix(base, trim, 0.85), drop: 0.7);
      stitch(
        Path()
          ..moveTo(28.4, 82)
          ..cubicTo(29, 70, 31.4, 64, 35, 61.4)
          ..quadraticBezierTo(50, 53.6, 65, 61.4)
          ..cubicTo(68.6, 64, 71, 70, 71.6, 82),
        color: _dim(trim, 0.2),
      );
      // Скругление задника: светлый левый бок, тёмный правый.
      const r = Rect.fromLTRB(26, 38, 74, 84);
      c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            colors: [_glow(0.14), _glow(0), _ink(0.3)],
            stops: const [0, 0.45, 1],
          ).createShader(r),
      );
      seam(
        Path()
          ..moveTo(50, 46)
          ..lineTo(50, 54),
        a: 0.3,
      );
    });
    edge(heel, base);
    // Мягкий кант по краю проёма.
    final collar = Path()
      ..moveTo(32.5, 41)
      ..quadraticBezierTo(41, 45.5, 50, 46)
      ..quadraticBezierTo(59, 45.5, 67.5, 41);
    c
      ..drawPath(collar, _stroke(_dim(base, 0.12), 2.6))
      ..drawPath(collar.shift(const Offset(0, -0.7)), _stroke(_glow(0.2), 0.6));
    // Пяточная петля.
    final tab = Path()..addRRect(RRect.fromLTRBR(47, 37, 53, 57, const Radius.circular(1.4)));
    fill(tab, trim, drop: 0.7);
    within(tab, () => hatch(tab.getBounds(), angle: 0, gap: 0.5, color: _ink(0.1), width: 0.15));
    edge(tab, trim);
    stitch(
      Path()
        ..moveTo(48, 41)
        ..lineTo(48, 56)
        ..moveTo(52, 41)
        ..lineTo(52, 56),
      color: _dim(trim, 0.35),
      dash: 0.5,
      gap: 0.4,
      width: 0.2,
    );
    // Подошва: пена + резина с протектором.
    final sole = Path()
      ..moveTo(27, 78)
      ..lineTo(73, 78)
      ..quadraticBezierTo(75.5, 82, 75, 86)
      ..quadraticBezierTo(74.5, 91, 69, 91)
      ..lineTo(31, 91)
      ..quadraticBezierTo(25.5, 91, 25, 86)
      ..quadraticBezierTo(24.5, 82, 27, 78)
      ..close();
    fill(sole, _foam, drop: 0, shade: 0.7);
    within(sole, () {
      c.drawRect(const Rect.fromLTRB(0, 87.5, 100, 92), Paint()..color = _rubber);
      final treads = Path();
      for (var x = 27.0; x < 74; x += 2) {
        treads
          ..moveTo(x, 88.5)
          ..lineTo(x, 91);
      }
      c
        ..drawPath(treads, _stroke(_ink(0.5), 0.6)..strokeCap = StrokeCap.butt)
        ..drawLine(const Offset(0, 87.7), const Offset(100, 87.7), _stroke(_glow(0.18), 0.4));
      stitch(
        Path()
          ..moveTo(27.5, 80.4)
          ..lineTo(72.5, 80.4),
        color: _ink(0.3),
        dash: 0.8,
        gap: 0.6,
        width: 0.25,
      );
      const r = Rect.fromLTRB(24, 78, 76, 92);
      c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            colors: [_glow(0.1), _glow(0), _ink(0.2)],
            stops: const [0, 0.45, 1],
          ).createShader(r),
      );
    });
    edge(sole, _foam);
  }
}
