part of '../garment_art.dart';

// Кепка: спереди — три четверти с козырьком (`_cap`), сзади — ремешок с пряжкой (`_capBack`).
//   • общие детали: шов клина `_capSeam`, вентиляционный люверс `_eyelet`, пуговица `_crownButton`.

/// Рисование кепки.
extension _CapDrawing on _Atelier {
  void _eyelet(Offset o) {
    c
      ..drawCircle(o, 1.1, _stroke(thread, 0.6))
      ..drawCircle(o, 0.5, Paint()..color = _dim(base, 0.6));
  }

  void _capSeam(Path p) {
    seam(p, a: 0.42);
    stitch(p.shift(const Offset(-1, 0)), dash: 0.8, gap: 0.55, width: 0.25);
    stitch(p.shift(const Offset(1, 0)), dash: 0.8, gap: 0.55, width: 0.25);
  }

  void _crownButton(Offset o) {
    final top = Rect.fromCenter(center: o, width: 6, height: 2.8);
    c
      ..drawOval(
        top.shift(const Offset(0.2, 0.6)),
        Paint()
          ..color = _ink(0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.5),
      )
      ..drawOval(
        top,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_lit(trim, 0.35), trim, _dim(trim, 0.35)],
          ).createShader(top),
      );
  }

  void _cap() {
    contact(const Offset(54, 80), 84, 5);
    final crown = Path()
      ..moveTo(11, 66)
      ..cubicTo(9, 40, 26, 22, 46, 21)
      ..cubicTo(66, 21, 80, 35, 81, 56)
      ..lineTo(81, 60)
      ..quadraticBezierTo(46, 74, 11, 66)
      ..close();
    fill(crown, base, shade: 1.1);
    within(crown, () {
      twill(crown.getBounds(), gap: 0.6, alpha: 0.05);
      spot(const Offset(34, 34), 22, 16, _glow(0.09));
      _capSeam(
        Path()
          ..moveTo(46, 21.5)
          ..cubicTo(34, 26, 26, 42, 26, 69),
      );
      _capSeam(
        Path()
          ..moveTo(46, 21.5)
          ..cubicTo(55, 28, 60, 44, 60.5, 71),
      );
      _capSeam(
        Path()
          ..moveTo(46, 21.5)
          ..cubicTo(64, 24, 76, 38, 80, 60),
      );
      _eyelet(const Offset(33, 33));
      _eyelet(const Offset(63, 32));
      // Тень от козырька на передних клиньях.
      spot(const Offset(64, 68), 44, 6, _ink(0.45));
    });
    edge(crown, base);
    _crownButton(const Offset(46, 21.2));
    // Вышитая нашивка на переднем клине, слегка в ракурсе.
    c
      ..save()
      ..translate(61, 46)
      ..transform((Matrix4.identity()..setEntry(1, 0, -0.18)).storage);
    final patch = Path()..addRRect(RRect.fromLTRBR(-6.5, -5, 6.5, 5, const Radius.circular(1.2)));
    fill(patch, trim, drop: 0.5);
    within(
      patch,
      () => hatch(patch.getBounds(), angle: math.pi / 4, gap: 0.4, color: _ink(0.1), width: 0.15),
    );
    edge(patch, trim);
    stitch(
      Path()..addRRect(RRect.fromLTRBR(-5.7, -4.2, 5.7, 4.2, const Radius.circular(0.9))),
      color: _dim(trim, 0.4),
      dash: 0.4,
      gap: 0.3,
      width: 0.18,
    );
    c
      ..drawPath(
        Path()
          ..moveTo(-1, -2.4)
          ..lineTo(-3.6, 0)
          ..lineTo(-1, 2.4)
          ..moveTo(1, -2.4)
          ..lineTo(3.6, 0)
          ..lineTo(1, 2.4),
        _stroke(_lit(trim, 0.7), 0.7),
      )
      ..restore();
    // Козырёк: выходит вперёд-вправо, верх освещён, кромка — толщина и тень.
    final brimEdge = Path()
      ..moveTo(81, 58)
      ..cubicTo(88, 56, 96, 58, 97, 63)
      ..cubicTo(97, 70, 82, 79, 62, 80)
      ..cubicTo(52, 80.5, 44, 76, 40, 69);
    final brim = Path()
      ..moveTo(40, 69)
      ..cubicTo(54, 68, 72, 62, 81, 58)
      ..addPath(brimEdge, Offset.zero)
      ..close();
    c.drawPath(brimEdge.shift(const Offset(0, 1.6)), _stroke(_dim(base, 0.55), 2.2));
    fill(brim, base, drop: 1.4, shade: 1.1);
    within(brim, () {
      twill(brim.getBounds(), gap: 0.6, alpha: 0.05);
      const r = Rect.fromLTRB(40, 56, 98, 81);
      c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_glow(0.12), _glow(0), _ink(0.22)],
          ).createShader(r),
      );
      for (var k = 1; k <= 4; k++) {
        stitch(brimEdge.shift(Offset(-k * 0.55, -k * 1.5)), dash: 0.8, gap: 0.55, width: 0.25);
      }
    });
    edge(brim, base);
  }

  void _capBack() {
    contact(const Offset(50, 72), 80, 4);
    // Кончики козырька выглядывают по бокам.
    final brim = Path()..addOval(const Rect.fromLTRB(13, 61, 87, 68));
    fill(brim, _dim(base, 0.25), drop: 0.6);
    final crown = Path()
      ..moveTo(16, 64)
      ..cubicTo(15, 36, 30, 19.5, 50, 19)
      ..cubicTo(70, 19.5, 85, 36, 84, 64)
      ..quadraticBezierTo(50, 68, 16, 64)
      ..close();
    fill(crown, base, shade: 1.1);
    within(crown, () {
      twill(crown.getBounds(), gap: 0.6, alpha: 0.05);
      spot(const Offset(38, 34), 20, 16, _glow(0.09));
      _capSeam(
        Path()
          ..moveTo(50, 19.5)
          ..cubicTo(38, 24, 29, 40, 27, 66),
      );
      _capSeam(
        Path()
          ..moveTo(50, 19.5)
          ..cubicTo(62, 24, 71, 40, 73, 66),
      );
      _capSeam(
        Path()
          ..moveTo(50, 19.5)
          ..quadraticBezierTo(50.5, 34, 50, 46),
      );
      _eyelet(const Offset(36, 31));
      _eyelet(const Offset(64, 31));
    });
    edge(crown, base);
    _crownButton(const Offset(50, 19.4));
    // Вырез с регулировкой: изнанка-лента, ремешок с металлической пряжкой.
    final arch = Path()
      ..moveTo(40, 66.6)
      ..lineTo(40, 56)
      ..quadraticBezierTo(40, 46.5, 50, 46)
      ..quadraticBezierTo(60, 46.5, 60, 56)
      ..lineTo(60, 66.6)
      ..close();
    inside(arch, base);
    within(arch, () => spot(const Offset(50, 65), 18, 4, _dim(trim, 0.3).withValues(alpha: 0.6)));
    c.drawPath(
      Path()
        ..moveTo(40, 66.6)
        ..lineTo(40, 56)
        ..quadraticBezierTo(40, 46.5, 50, 46)
        ..quadraticBezierTo(60, 46.5, 60, 56)
        ..lineTo(60, 66.6),
      _stroke(_dim(base, 0.2), 1.4),
    );
    stitch(
      Path()
        ..moveTo(38.4, 66.2)
        ..lineTo(38.4, 56)
        ..quadraticBezierTo(38.4, 45, 50, 44.4)
        ..quadraticBezierTo(61.6, 45, 61.6, 56)
        ..lineTo(61.6, 66.2),
      dash: 0.8,
      gap: 0.55,
      width: 0.25,
    );
    final strap = Path()
      ..moveTo(37.5, 57.5)
      ..lineTo(62.5, 57.5)
      ..lineTo(62.5, 61.5)
      ..lineTo(37.5, 61.5)
      ..close();
    fill(strap, trim, drop: 0.8);
    within(strap, () => hatch(strap.getBounds(), angle: 0, gap: 0.5, color: _ink(0.1), width: 0.15));
    edge(strap, trim);
    stitch(
      Path()
        ..moveTo(38, 58.3)
        ..lineTo(62, 58.3)
        ..moveTo(38, 60.7)
        ..lineTo(62, 60.7),
      color: _dim(trim, 0.35),
      dash: 0.6,
      gap: 0.4,
      width: 0.18,
    );
    final buckle = RRect.fromLTRBR(52, 56.3, 56.4, 62.7, const Radius.circular(0.6));
    c
      ..drawRRect(buckle.shift(const Offset(0.3, 0.5)), _stroke(_ink(0.45), 0.9, blur: 0.4))
      ..drawRRect(
        buckle,
        _stroke(_silver, 0.85)
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_white, _silver, _steel],
          ).createShader(buckle.outerRect),
      );
  }
}
