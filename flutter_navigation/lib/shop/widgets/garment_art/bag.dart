part of '../garment_art.dart';

// Сумка: зернистая кожа с бликом софтбокса, боковина-гармошка, кант цвета отделки,
// ручки с заклёпками и металлическая табличка.

/// Рисование сумки.
extension _BagDrawing on _Atelier {
  void _bag() {
    contact(const Offset(52, 93), 80, 4.5, a: 0.6);
    final handle = trim;
    // Дальняя ручка.
    c.drawPath(
      Path()
        ..moveTo(38.5, 38.5)
        ..cubicTo(38.5, 22, 44, 16, 54, 16)
        ..cubicTo(64, 16, 70, 22, 70, 38),
      _stroke(_dim(handle, 0.35), 3.2),
    );
    // Боковина (складка-гармошка), видна справа.
    final gusset = Path()
      ..moveTo(78, 40)
      ..lineTo(84.5, 37.5)
      ..lineTo(90.5, 86)
      ..quadraticBezierTo(90.6, 88.6, 88.5, 89.6)
      ..lineTo(85, 92)
      ..close();
    fill(gusset, _dim(base, 0.22), drop: 0.6);
    within(gusset, () {
      grain(gusset.getBounds(), count: 100, dot: 0.6, alpha: 0.12);
      c.drawPath(
        Path()
          ..moveTo(81.2, 38.8)
          ..lineTo(87.6, 89.5),
        _stroke(_ink(0.35), 0.9, blur: 0.4),
      );
    });
    edge(gusset, base);
    // Изнанка сверху.
    final rim = Path()
      ..moveTo(22, 40)
      ..lineTo(26, 37.6)
      ..lineTo(84.5, 37.5)
      ..lineTo(78, 40)
      ..close();
    inside(rim, base);
    final body = Path()
      ..moveTo(22, 40)
      ..lineTo(78, 40)
      ..quadraticBezierTo(80, 40, 80.3, 42)
      ..lineTo(85, 88)
      ..quadraticBezierTo(85.3, 92, 81, 92)
      ..lineTo(19, 92)
      ..quadraticBezierTo(14.7, 92, 15, 88)
      ..lineTo(19.7, 42)
      ..quadraticBezierTo(20, 40, 22, 40)
      ..close();
    fill(body, base, shade: 1.1);
    within(body, () {
      final b = body.getBounds();
      // Зернистая кожа: крупные «пупырышки» + мелкий шум.
      grain(b, count: 520, dot: 0.9, alpha: 0.06);
      grain(b, count: 300, dot: 0.4, alpha: 0.08);
      // Вертикальный блик, как от софтбокса.
      spot(const Offset(31, 62), 8, 44, _glow(0.12));
      spot(const Offset(50, 91), 70, 5, _ink(0.3));
      fold(
        Path()
          ..moveTo(26, 44)
          ..quadraticBezierTo(28, 48, 27, 52),
        a: 0.12,
        w: 1,
      );
      fold(
        Path()
          ..moveTo(73, 45)
          ..quadraticBezierTo(71.5, 50, 72.5, 55),
        a: 0.12,
        w: 1,
      );
      stitch(
        Path()
          ..moveTo(22, 41.6)
          ..lineTo(78, 41.6)
          ..moveTo(21.4, 43)
          ..lineTo(16.6, 88.6)
          ..moveTo(78.6, 43)
          ..lineTo(83.4, 88.6)
          ..moveTo(17.5, 90.4)
          ..lineTo(82.5, 90.4),
        dash: 0.9,
        gap: 0.6,
        width: 0.3,
      );
      if (back) {
        // Накладной карман на спинке.
        final pocket = Path()
          ..moveTo(18.6, 54)
          ..lineTo(81.4, 54)
          ..lineTo(85, 88)
          ..lineTo(15, 88)
          ..close();
        c.drawPath(pocket.shift(const Offset(0, -0.6)), _stroke(_ink(0.4), 1.2, blur: 0.6));
        fill(pocket, base, drop: 0, shade: 0.8);
        grain(pocket.getBounds(), count: 260, dot: 0.9, alpha: 0.05);
        c.drawLine(const Offset(18.6, 54), const Offset(81.4, 54), _stroke(_glow(0.14), 0.5));
        stitch(
          Path()
            ..moveTo(18.8, 55.4)
            ..lineTo(81.2, 55.4),
          dash: 0.9,
          gap: 0.6,
          width: 0.3,
        );
      }
    });
    edge(body, base);
    // Кант по кромке в цвет отделки.
    c.drawPath(
      Path()
        ..moveTo(15.2, 88)
        ..lineTo(19.7, 42)
        ..quadraticBezierTo(20, 40, 22, 40)
        ..lineTo(78, 40)
        ..quadraticBezierTo(80, 40, 80.3, 42)
        ..lineTo(84.8, 88),
      _stroke(_dim(trim, 0.1), 0.9),
    );
    // Ручка: объёмный ремень, строчка по центру, крепления с заклёпками.
    final front = Path()
      ..moveTo(32, 40.5)
      ..cubicTo(32, 20, 38, 13, 50, 13)
      ..cubicTo(62, 13, 68, 20, 68, 40.5);
    c
      ..drawPath(front.shift(const Offset(0.6, 1.2)), _stroke(_ink(0.4), 3.6, blur: 1))
      ..drawPath(front, _stroke(handle, 3.6))
      ..drawPath(
        front,
        _stroke(_dim(handle, 0.3), 3.6)
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_glow(0), _ink(0.35)],
          ).createShader(const Rect.fromLTRB(32, 13, 68, 41)),
      )
      ..drawPath(
        front.shift(const Offset(-0.5, -0.5)),
        _stroke(_lit(handle, 0.35).withValues(alpha: 0.45), 0.7),
      );
    stitch(front, color: _lit(handle, 0.3), dash: 0.8, gap: 0.6, width: 0.22);
    if (back) return;
    for (final x in [32.0, 68.0]) {
      final tab = Path()..addRRect(RRect.fromLTRBR(x - 3, 38.5, x + 3, 49, const Radius.circular(1)));
      fill(tab, handle, drop: 0.7);
      edge(tab, handle);
      stitch(
        Path()..addRRect(RRect.fromLTRBR(x - 2.3, 39.2, x + 2.3, 48.3, const Radius.circular(0.8))),
        color: _lit(handle, 0.3),
        dash: 0.6,
        gap: 0.45,
        width: 0.2,
      );
      metal(Offset(x, 44.6), 1.1, tint: _brass);
    }
    // Металлическая табличка-логотип.
    final plate = RRect.fromLTRBR(43.5, 51, 56.5, 54.4, const Radius.circular(0.8));
    c
      ..drawRRect(
        plate.shift(const Offset(0.3, 0.6)),
        Paint()
          ..color = _ink(0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.5),
      )
      ..drawRRect(
        plate,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_brassLight, _brass, Color(0xFF7A5E26)],
          ).createShader(plate.outerRect),
      )
      ..drawLine(const Offset(45.5, 52.7), const Offset(54.5, 52.7), _stroke(const Color(0x667A5E26), 0.5));
  }
}
