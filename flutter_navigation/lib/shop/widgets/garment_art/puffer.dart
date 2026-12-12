part of '../garment_art.dart';

// Пуховик (почти чёрное пальто): стёганые секции с бликом нейлона,
// эластичная окантовка, воротник-стойка, молния с нашивкой.

/// Рисование пуховика.
extension _PufferDrawing on _Atelier {
  void _puffer() {
    contact(const Offset(50, 97), 68, 4);
    final shape = Path()
      ..moveTo(38, 9)
      ..lineTo(62, 9)
      ..lineTo(80, 16)
      ..cubicTo(88, 24, 92, 52, 93.5, 80)
      ..lineTo(93.5, 86)
      ..lineTo(83, 87.5)
      ..cubicTo(82, 66, 80.5, 50, 78, 38)
      ..lineTo(80, 92)
      ..quadraticBezierTo(50, 96, 20, 92)
      ..lineTo(22, 38)
      ..cubicTo(19.5, 50, 18, 66, 17, 87.5)
      ..lineTo(6.5, 86)
      ..lineTo(6.5, 80)
      ..cubicTo(8, 52, 12, 24, 20, 16)
      ..close();
    fill(shape, base, shade: 1.6);
    within(shape, () {
      for (var y = 14.0; y < 94; y += 8.5) {
        final band = Rect.fromLTRB(0, y, 100, y + 8.5);
        c.drawRect(
          band,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_ink(0.55), _glow(0.13), _glow(0.04), _ink(0.0), _ink(0.6)],
              stops: const [0, 0.28, 0.5, 0.7, 1],
            ).createShader(band),
        );
        // Блик нейлона.
        spot(Offset(36, y + 2.6), 16, 1.6, _glow(0.16));
        spot(Offset(84, y + 2.8), 5, 1.2, _glow(0.1));
        spot(Offset(16, y + 2.8), 5, 1.2, _glow(0.08));
        final line = Path()
          ..moveTo(0, y + 8.5)
          ..quadraticBezierTo(50, y + 9.6, 100, y + 8.5);
        c.drawPath(line, _stroke(_ink(0.6), 0.6));
        stitch(line.shift(const Offset(0, -0.3)), color: _lit(base, 0.2), dash: 0.6, gap: 0.6, width: 0.2);
      }
      for (final s in [1.0, -1.0]) {
        double sx(double x) => s > 0 ? x : _x(x);
        seam(
          Path()
            ..moveTo(sx(80), 16)
            ..quadraticBezierTo(sx(80.5), 28, sx(78), 38),
          a: 0.5,
        );
      }
    });
    edge(shape, base);
    // Эластичная окантовка низа и манжет.
    for (final cuff in [
      Path()
        ..moveTo(83, 85)
        ..lineTo(93.5, 83.5)
        ..lineTo(93.5, 86)
        ..lineTo(83, 87.5)
        ..close(),
      Path()
        ..moveTo(17, 85)
        ..lineTo(6.5, 83.5)
        ..lineTo(6.5, 86)
        ..lineTo(17, 87.5)
        ..close(),
      Path()
        ..moveTo(20.2, 89.6)
        ..quadraticBezierTo(50, 93.4, 79.8, 89.6)
        ..lineTo(80, 92)
        ..quadraticBezierTo(50, 96, 20, 92)
        ..close(),
    ]) {
      ribs(cuff, _dim(base, 0.1));
    }
    // Воротник-стойка.
    final collar = Path()..addRRect(RRect.fromLTRBR(37.5, back ? 5 : 4, 62.5, 14, const Radius.circular(3)));
    fill(collar, base, drop: 1, shade: 1.6);
    within(collar, () {
      spot(const Offset(45, 7), 12, 2, _glow(0.14));
      stitch(
        Path()
          ..moveTo(38, 9.2)
          ..lineTo(62, 9.2),
        color: _lit(base, 0.2),
        dash: 0.6,
        gap: 0.6,
        width: 0.2,
      );
    });
    edge(collar, base);
    if (back) return;
    // Молния: зубцы + бегунок, нашивка цвета отделки.
    final zip = Path()
      ..moveTo(50, 4.5)
      ..lineTo(50, 93.5);
    c
      ..drawPath(zip, _stroke(_dim(base, 0.3), 2.2)..strokeCap = StrokeCap.butt)
      ..drawPath(dashes(zip, 0.35, 0.35), _stroke(const Color(0xFF8A8E94), 1.3)..strokeCap = StrokeCap.butt)
      ..drawPath(zip.shift(const Offset(-0.25, 0)), _stroke(_glow(0.15), 0.25));
    final pull = Path()..addRRect(RRect.fromLTRBR(48.6, 6.5, 51.4, 13.5, const Radius.circular(0.8)));
    c.drawPath(
      pull.shift(const Offset(0.3, 0.6)),
      Paint()
        ..color = _ink(0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.5),
    );
    c.drawPath(
      pull,
      Paint()
        ..shader = const LinearGradient(
          colors: [_white, _silver, _steel],
          stops: [0, 0.3, 1],
        ).createShader(const Rect.fromLTRB(48.6, 6.5, 51.4, 13.5)),
    );
    c.drawRRect(
      RRect.fromLTRBR(49.4, 10.6, 50.6, 12.6, const Radius.circular(0.4)),
      Paint()..color = _dim(trim, 0.2),
    );
    final patch = Path()..addRRect(RRect.fromLTRBR(60, 26.5, 67.5, 30.5, const Radius.circular(0.6)));
    fill(patch, trim, drop: 0.5);
    stitch(
      Path()..addRRect(RRect.fromLTRBR(60.5, 27, 67, 30, const Radius.circular(0.4))),
      color: _dim(trim, 0.35),
      dash: 0.4,
      gap: 0.3,
      width: 0.15,
    );
  }
}
