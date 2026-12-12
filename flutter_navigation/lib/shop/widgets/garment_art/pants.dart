part of '../garment_art.dart';

// Брюки — три вида по цвету товара:
//   • джинсы (тёмно-синие): твил, потёртости, медные заклёпки;
//   • карго (зелёные): накладные карманы на бёдрах; широкие (светлые): стрелки и ремень `_beltOverBand`.

/// Рисование брюк.
extension _PantsDrawing on _Atelier {
  void _pants() {
    final hsl = HSLColor.fromColor(base);
    final jeans = hsl.hue > 190 && hsl.hue < 250 && hsl.lightness < 0.45;
    final cargo = !jeans && hsl.hue > 50 && hsl.hue < 150 && hsl.saturation > 0.2;
    final wide = !jeans && !cargo;
    final hemOut = wide ? 83.0 : 76.0;
    final hemIn = wide ? 54.5 : 53.0;
    final denimThread = _mix(trim, const Color(0xFFE08A2E), 0.55);
    final topThread = jeans ? denimThread : thread;
    contact(const Offset(50, 97.5), wide ? 74 : 62, 4);

    final shape = Path()
      ..moveTo(27, back ? 6 : 7)
      ..quadraticBezierTo(50, back ? 4.5 : 7.6, 73, back ? 6 : 7)
      ..cubicTo(75, 14, 76.6, 24, 76.6, 34)
      ..lineTo(hemOut, 95)
      ..quadraticBezierTo((hemOut + hemIn) / 2, 96, hemIn, 95)
      ..lineTo(51.2, 42)
      ..quadraticBezierTo(50, 39.5, 48.8, 42)
      ..lineTo(_x(hemIn), 95)
      ..quadraticBezierTo((_x(hemOut) + _x(hemIn)) / 2, 96, _x(hemOut), 95)
      ..lineTo(23.4, 34)
      ..cubicTo(23.4, 24, 25, 14, 27, back ? 6 : 7)
      ..close();
    fill(shape, base);
    within(shape, () {
      final b = shape.getBounds();
      if (jeans) {
        twill(b, gap: 0.75, alpha: 0.13);
        // Потёртости денима: светлые бёдра и «усы» у ширинки.
        spot(const Offset(37, 48), 12, 30, _glow(0.12));
        spot(const Offset(63, 48), 12, 30, _glow(0.1));
        spot(const Offset(37, 80), 9, 16, _glow(0.06));
        spot(const Offset(63, 80), 9, 16, _glow(0.05));
        if (!back) {
          for (var i = 0; i < 4; i++) {
            final y = 32.0 + i * 2.4;
            c
              ..drawPath(
                Path()
                  ..moveTo(47.5, y)
                  ..quadraticBezierTo(43, y + 0.5, 39, y + 2.5),
                _stroke(_glow(0.16), 0.6, blur: 0.35),
              )
              ..drawPath(
                Path()
                  ..moveTo(52.5, y)
                  ..quadraticBezierTo(57, y + 0.5, 61, y + 2.5),
                _stroke(_glow(0.14), 0.6, blur: 0.35),
              );
          }
        }
      } else if (cargo) {
        twill(b, gap: 0.6, alpha: 0.05);
      } else {
        grain(b, count: 220, alpha: 0.07);
        hatch(b, angle: -math.pi / 3, gap: 0.65, color: _ink(0.03), width: 0.25);
      }
      for (final s in [1.0, -1.0]) {
        double sx(double x) => s > 0 ? x : _x(x);
        final mid = (hemOut + hemIn) / 2;
        // Стрелка/залом по центру штанины, гармошка над подолом.
        fold(
          Path()
            ..moveTo(sx(63), 30)
            ..lineTo(sx(mid), 93),
          a: wide ? 0.22 : 0.12,
          w: wide ? 1.6 : 2.2,
        );
        fold(
          Path()
            ..moveTo(sx(hemIn + 2), 86)
            ..quadraticBezierTo(sx(mid), 84, sx(hemOut - 2), 87),
          a: 0.16,
          w: 1.2,
        );
        fold(
          Path()
            ..moveTo(sx(hemIn + 1.5), 74)
            ..quadraticBezierTo(sx(mid), 72.5, sx(hemOut - 3), 75),
          a: 0.12,
          w: 1.1,
        );
        fold(
          Path()
            ..moveTo(sx(52), 44)
            ..quadraticBezierTo(sx(56), 48, sx(57), 54),
          a: 0.2,
        );
        // Боковой шов и подол.
        seam(
          Path()
            ..moveTo(sx(76.2), 30)
            ..lineTo(sx(hemOut - 0.6), 95),
          a: 0.3,
        );
        stitch(
          Path()
            ..moveTo(sx(hemIn + 0.5), 92.6)
            ..lineTo(sx(hemOut - 0.4), 92.6),
          color: topThread,
        );
        stitch(
          Path()
            ..moveTo(sx(hemIn + 0.5), 93.6)
            ..lineTo(sx(hemOut - 0.4), 93.6),
          color: topThread,
        );
      }
      if (back) {
        // Кокетка, средний шов, накладные карманы.
        final yoke = Path()
          ..moveTo(23.6, 20)
          ..lineTo(50, 26)
          ..lineTo(76.4, 20);
        seam(yoke, a: 0.45);
        stitch(yoke.shift(const Offset(0, 1.2)), color: topThread);
        if (jeans) stitch(yoke.shift(const Offset(0, 2.2)), color: topThread);
        seam(
          Path()
            ..moveTo(50, 12)
            ..lineTo(50, 41),
          a: 0.45,
        );
        stitch(
          Path()
            ..moveTo(51.2, 13)
            ..lineTo(51.2, 40),
          color: topThread,
        );
      } else {
        // Ширинка (J-строчка), передние карманы.
        seam(
          Path()
            ..moveTo(50, 13)
            ..lineTo(50, 38),
          a: 0.42,
        );
        stitch(
          Path()
            ..moveTo(54, 13.6)
            ..lineTo(54, 31)
            ..quadraticBezierTo(54, 36, 50.4, 37.6),
          color: topThread,
        );
        for (final s in [1.0, -1.0]) {
          double sx(double x) => s > 0 ? x : _x(x);
          final mouth = Path()
            ..moveTo(sx(65.5), 13)
            ..quadraticBezierTo(sx(66.5), 23, sx(76.4), 26);
          c.drawPath(mouth, _stroke(_ink(0.45), 1.3, blur: 0.5));
          c.drawPath(mouth.shift(Offset(s * -0.6, -0.3)), _stroke(_glow(0.12), 0.5));
          stitch(mouth.shift(Offset(s * -1.3, 0.3)), color: topThread);
          if (jeans) stitch(mouth.shift(Offset(s * -2.3, 0.6)), color: topThread);
        }
        if (jeans) {
          stitch(
            Path()
              ..moveTo(30, 13.6)
              ..lineTo(30.4, 20)
              ..lineTo(36.6, 19.6)
              ..lineTo(36.4, 13.6),
            color: topThread,
          );
        }
      }
    });
    edge(shape, base);
    // Пояс с петлями.
    final band = Path()
      ..moveTo(27, back ? 6 : 7)
      ..quadraticBezierTo(50, back ? 4.5 : 7.6, 73, back ? 6 : 7)
      ..lineTo(73.5, 13)
      ..quadraticBezierTo(50, back ? 11.5 : 13.6, 26.5, 13)
      ..close();
    fill(band, _dim(base, 0.04), drop: 0.5);
    within(band, () {
      if (jeans) twill(band.getBounds(), gap: 0.75, alpha: 0.13);
      stitch(
        Path()
          ..moveTo(27, 8.3)
          ..quadraticBezierTo(50, back ? 6.8 : 8.9, 73, 8.3),
        color: topThread,
      );
      stitch(
        Path()
          ..moveTo(26.8, 11.8)
          ..quadraticBezierTo(50, back ? 10.3 : 12.4, 73.2, 11.8),
        color: topThread,
      );
    });
    edge(band, base);
    final loops = back ? [29.5, 41.0, 50.0, 59.0, 70.5] : [30.0, 41.5, 58.5, 70.0];
    for (final x in loops) {
      final loop = Path()
        ..addRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x - 0.9, 6.2, 1.8, 8.4), const Radius.circular(0.4)),
        );
      fill(loop, base, drop: 0.5);
      edge(loop, base);
      stitch(
        Path()
          ..moveTo(x - 0.9, 7.2)
          ..lineTo(x + 0.9, 7.2),
        color: topThread,
        dash: 0.5,
        gap: 0.2,
      );
      stitch(
        Path()
          ..moveTo(x - 0.9, 13.6)
          ..lineTo(x + 0.9, 13.6),
        color: topThread,
        dash: 0.5,
        gap: 0.2,
      );
    }
    if (!back) {
      if (jeans) {
        metal(const Offset(50, 10), 1.8, tint: _copper);
        metal(const Offset(65.6, 13.8), 0.7, tint: _copper);
        metal(const Offset(34.4, 13.8), 0.7, tint: _copper);
        metal(const Offset(76.2, 26), 0.7, tint: _copper);
        metal(const Offset(23.8, 26), 0.7, tint: _copper);
      } else {
        button(const Offset(50, 10), 1.5, wide ? trim : _dim(base, 0.2));
      }
      if (wide) _beltOverBand();
    }
    if (cargo) {
      for (final s in [1.0, -1.0]) {
        double sx(double x) => s > 0 ? x : _x(x);
        final x0 = sx(back ? 56 : 66.5), x1 = sx(back ? 70 : 77.4);
        final l = math.min(x0, x1), r = math.max(x0, x1);
        final y0 = back ? 28.0 : 46.0;
        final pocket = Path()..addRRect(RRect.fromLTRBR(l, y0, r, y0 + 16, const Radius.circular(0.8)));
        fill(pocket, base, drop: 0.7, shade: 0.8);
        within(pocket, () {
          twill(pocket.getBounds(), gap: 0.6, alpha: 0.05);
          fold(
            Path()
              ..moveTo(l + 1.4, y0 + 4)
              ..lineTo(l + 1.4, y0 + 15),
            a: 0.2,
            w: 0.9,
          );
        });
        edge(pocket, base);
        stitch(
          Path()
            ..addRRect(RRect.fromLTRBR(l + 0.8, y0 + 0.8, r - 0.8, y0 + 15.2, const Radius.circular(0.6))),
        );
        final flap = Path()
          ..moveTo(l - 0.5, y0 - 1.2)
          ..lineTo(r + 0.5, y0 - 1.2)
          ..lineTo(r + 0.5, y0 + 3.8)
          ..lineTo(l - 0.5, y0 + 3.8)
          ..close();
        fill(flap, base, drop: 0.8);
        within(flap, () => twill(flap.getBounds(), gap: 0.6, alpha: 0.05));
        edge(flap, base);
        stitch(
          Path()
            ..moveTo(l + 0.2, y0 + 3)
            ..lineTo(r - 0.2, y0 + 3),
        );
        metal(Offset((l + r) / 2, y0 + 2), 0.9, tint: _mix(trim, _silver, 0.3));
      }
    } else if (back) {
      for (final s in [1.0, -1.0]) {
        double sx(double x) => s > 0 ? x : _x(x);
        if (jeans) {
          final pocket = Path()
            ..moveTo(sx(55), 29)
            ..lineTo(sx(70), 28)
            ..lineTo(sx(69.4), 43)
            ..lineTo(sx(62.6), 46.5)
            ..lineTo(sx(56), 43.5)
            ..close();
          fill(pocket, base, drop: 0.5, shade: 0.6);
          within(pocket, () => twill(pocket.getBounds(), gap: 0.75, alpha: 0.13));
          edge(pocket, base);
          stitch(
            Path()
              ..moveTo(sx(55.8), 29.8)
              ..lineTo(sx(56.6), 42.9)
              ..lineTo(sx(62.6), 45.5)
              ..lineTo(sx(68.6), 42.5)
              ..lineTo(sx(69.2), 28.8),
            color: topThread,
          );
          // «Дуга» на кармане.
          stitch(
            Path()
              ..moveTo(sx(57), 36)
              ..quadraticBezierTo(sx(60), 33, sx(62.6), 37)
              ..quadraticBezierTo(sx(65), 33, sx(68.2), 35.5),
            color: topThread,
          );
          metal(Offset(sx(55.4), 29.4), 0.6, tint: _copper);
          metal(Offset(sx(69.6), 28.4), 0.6, tint: _copper);
        } else {
          final welt = Path()
            ..moveTo(sx(57), 26)
            ..lineTo(sx(69), 25.6);
          c.drawPath(welt, _stroke(_ink(0.5), 1, blur: 0.3));
          stitch(welt.shift(const Offset(0, -0.9)));
          stitch(welt.shift(const Offset(0, 0.9)));
          button(Offset(sx(63), 27.8), 0.9, trim);
        }
      }
      if (jeans) {
        // Кожаная нашивка на поясе — цвет отделки.
        final patch = Path()..addRRect(RRect.fromLTRBR(57.5, 6.8, 67.5, 13, const Radius.circular(0.4)));
        fill(patch, trim, drop: 0.5);
        within(patch, () => grain(patch.getBounds(), count: 60, alpha: 0.15));
        stitch(
          Path()..addRect(const Rect.fromLTRB(58.1, 7.4, 66.9, 12.4)),
          color: _dim(trim, 0.4),
          dash: 0.5,
          gap: 0.3,
          width: 0.2,
        );
        c.drawLine(const Offset(59.5, 9.9), const Offset(65.5, 9.9), _stroke(_dim(trim, 0.35), 0.5));
      }
    }
  }

  /// Тонкий ремень в цвет отделки поверх пояса брюк, пряжка — металл.
  void _beltOverBand() {
    final belt = Path()
      ..moveTo(26.8, 8.4)
      ..quadraticBezierTo(50, 9, 73.2, 8.4)
      ..lineTo(73.4, 11.6)
      ..quadraticBezierTo(50, 12.2, 26.6, 11.6)
      ..close();
    fill(belt, trim, drop: 0.6);
    within(belt, () => grain(belt.getBounds(), count: 80, alpha: 0.12));
    edge(belt, trim);
    final frame = RRect.fromRectAndRadius(const Rect.fromLTWH(46.4, 7.5, 5.4, 5), const Radius.circular(0.8));
    c
      ..drawRRect(frame.shift(const Offset(0.3, 0.5)), _stroke(_ink(0.4), 1, blur: 0.4))
      ..drawRRect(
        frame,
        _stroke(_silver, 0.95)
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_white, _silver, _steel],
          ).createShader(frame.outerRect),
      )
      ..drawLine(const Offset(48, 10), const Offset(51.4, 10), _stroke(_silver, 0.5));
  }
}
