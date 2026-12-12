part of '../garment_art.dart';

// Мастерская: всё рисование в координатах 100×100.
//   • `draw()` — кадр целиком (для крупного плана — зум и виньетка), `_garment()` выбирает вещь;
//   • инструменты: деталь кроя с объёмом, складки, швы, строчка, резинки, фактуры, металл;
//   • сами вещи — в расширениях `_Atelier` в соседних файлах (tee.dart, hoodie.dart…).

/// Холст 100×100 и инструменты закройщика; одна мастерская — одна картинка.
class _Atelier {
  _Atelier(this.c, this.kind, this.base, this.trim, this.view)
    : rnd = math.Random(kind.index * 7919 + base.toARGB32() + view.index * 31),
      fine = view == GarmentView.detail;

  final Canvas c;
  final GarmentKind kind;
  final Color base;
  final Color trim;
  final GarmentView view;
  final math.Random rnd;
  final bool fine; // крупный план: шум ткани мельче и гуще

  bool get back => view == GarmentView.back;
  bool get light => base.computeLuminance() > 0.35;

  /// Нитка строчки: чуть темнее светлой ткани, чуть светлее тёмной.
  Color get thread => light ? _dim(base, 0.32) : _lit(base, 0.28);

  void draw() {
    if (!fine) return _garment();
    final (fx, fy, zoom) = switch (kind) {
      GarmentKind.tee => (52.0, 20.0, 2.6),
      GarmentKind.hoodie => (50.0, 38.0, 2.5),
      GarmentKind.dress => (52.0, 38.0, 2.6),
      GarmentKind.pants => (40.0, 20.0, 2.6),
      GarmentKind.coat => (47.0, 56.0, 2.4),
      GarmentKind.sneaker => (58.0, 47.0, 2.5),
      GarmentKind.bag => (40.0, 46.0, 2.4),
      GarmentKind.cap => (60.0, 46.0, 2.4),
    };
    c
      ..save()
      ..translate(50, 50)
      ..scale(zoom)
      ..translate(-fx, -fy);
    _garment();
    c.restore();
    // Виньетка макрообъектива.
    const tile = Rect.fromLTWH(0, 0, 100, 100);
    c.drawRect(
      tile,
      Paint()
        ..shader = RadialGradient(
          radius: 0.75,
          colors: [_ink(0), _ink(0), _ink(0.38)],
          stops: const [0, 0.55, 1],
        ).createShader(tile),
    );
  }

  void _garment() {
    switch (kind) {
      case GarmentKind.tee:
        _tee();
      case GarmentKind.hoodie:
        _hoodie();
      case GarmentKind.dress:
        _dress();
      case GarmentKind.pants:
        _pants();
      case GarmentKind.coat:
        if (base.computeLuminance() < 0.02) {
          _puffer();
        } else {
          _trench();
        }
      case GarmentKind.sneaker:
        back ? _sneakerHeel() : _sneaker();
      case GarmentKind.bag:
        _bag();
      case GarmentKind.cap:
        back ? _capBack() : _cap();
    }
  }

  // ── Инструменты ───────────────────────────────────────────────────────────

  Paint _stroke(Color color, double width, {double blur = 0}) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    if (blur > 0) p.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    return p;
  }

  void within(Path clip, void Function() body) {
    c
      ..save()
      ..clipPath(clip);
    body();
    c.restore();
  }

  /// Деталь кроя с объёмом: тень на то, что ниже, свет сверху-слева, темнее к краям.
  void fill(Path p, Color col, {double drop = 1, double shade = 1}) {
    final b = p.getBounds();
    if (drop > 0) {
      c.drawPath(
        p.shift(Offset(0.4 * drop, 1.2 * drop)),
        Paint()
          ..color = _ink(0.4)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1.3 * drop),
      );
    }
    c
      ..drawPath(
        p,
        Paint()
          ..shader = LinearGradient(
            begin: const Alignment(-0.8, -1),
            end: const Alignment(0.8, 1),
            colors: [_lit(col, 0.16 * shade), col, _dim(col, 0.26 * shade)],
            stops: const [0, 0.42, 1],
          ).createShader(b),
      )
      ..drawPath(
        p,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.2, -0.3),
            radius: 0.95,
            colors: [_glow(0.07 * shade), _glow(0), _ink(0.2 * shade)],
            stops: const [0, 0.55, 1],
          ).createShader(b),
      );
  }

  /// Край: тонкий тёмный контур + блик сверху-слева (контровой свет на тёмном фоне).
  void edge(Path p, Color col) {
    c
      ..drawPath(p, _stroke(_dim(col, 0.5).withValues(alpha: 0.7), 0.45))
      ..drawPath(p.shift(const Offset(-0.25, -0.3)), _stroke(_glow(light ? 0.1 : 0.12), 0.3));
  }

  /// Параллельные линии под углом — трикотаж, твил, рубчик резинки.
  void hatch(Rect b, {required double angle, required double gap, required Color color, double width = 0.3}) {
    final r = math.sqrt(b.width * b.width + b.height * b.height) / 2;
    final d = Offset(math.cos(angle), math.sin(angle));
    final n = Offset(-d.dy, d.dx);
    final path = Path();
    for (var t = -r; t <= r; t += gap) {
      final o = b.center + n * t;
      path
        ..moveTo((o - d * r).dx, (o - d * r).dy)
        ..lineTo((o + d * r).dx, (o + d * r).dy);
    }
    c.drawPath(path, _stroke(color, width)..strokeCap = StrokeCap.butt);
  }

  /// Шум ткани: пара сотен детерминированных точек, один drawPoints на цвет.
  void grain(Rect b, {int count = 260, double dot = 0.55, double alpha = 0.09}) {
    final n = fine ? count * 3 : count;
    final size = fine ? dot * 0.5 : dot;
    final lit = <Offset>[];
    final dark = <Offset>[];
    for (var i = 0; i < n; i++) {
      final o = Offset(b.left + rnd.nextDouble() * b.width, b.top + rnd.nextDouble() * b.height);
      (i.isEven ? lit : dark).add(o);
    }
    final p = Paint()
      ..strokeWidth = size
      ..strokeCap = StrokeCap.round;
    c
      ..drawPoints(ui.PointMode.points, lit, p..color = _glow(alpha))
      // На светлой ткани тёмные точки заметнее — приглушаем, чтобы не выглядело «грязно».
      ..drawPoints(ui.PointMode.points, dark, p..color = _ink(alpha * (light ? 0.7 : 1.5)));
  }

  /// Трикотаж: вертикальные петли + шум.
  void knit(Rect b) {
    hatch(b, angle: math.pi / 2, gap: 0.7, color: _ink(0.03), width: 0.22);
    grain(b);
  }

  /// Твил (деним, габардин): диагональ, светлые нити по тёмному.
  void twill(Rect b, {double gap = 0.8, double alpha = 0.1}) {
    hatch(b, angle: -math.pi / 3, gap: gap, color: _glow(alpha), width: gap * 0.35);
    hatch(b, angle: -math.pi / 3, gap: gap, color: _ink(alpha * 0.8), width: gap * 0.2);
    grain(b, count: 180);
  }

  /// Складка: размытая тень + сдвинутый блик.
  void fold(Path p, {double w = 1.4, double a = 0.24}) {
    c
      ..drawPath(p, _stroke(_ink(a), w, blur: 0.8))
      ..drawPath(p.shift(const Offset(-0.8, -0.5)), _stroke(_glow(a * 0.45), w * 0.8, blur: 0.7));
  }

  /// Шов: вдавленная линия.
  void seam(Path p, {double a = 0.38}) {
    c
      ..drawPath(p, _stroke(_ink(a), 0.45))
      ..drawPath(p.shift(const Offset(-0.3, -0.25)), _stroke(_glow(a * 0.35), 0.35));
  }

  Path dashes(Path p, double dash, double gap) {
    final out = Path();
    for (final m in p.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += dash + gap) {
        out.addPath(m.extractPath(d, math.min(d + dash, m.length)), Offset.zero);
      }
    }
    return out;
  }

  /// Отстрочка пунктиром.
  void stitch(Path p, {Color? color, double dash = 1.0, double gap = 0.7, double width = 0.32}) {
    c.drawPath(dashes(p, dash, gap), _stroke(color ?? thread, width)..strokeCap = StrokeCap.butt);
  }

  /// Резинка-полоса вдоль кривой: толстый пунктир с плоскими концами = поперечные рубчики.
  void ribBand(Path line, Color col, double width) {
    c
      ..drawPath(line, _stroke(_dim(col, 0.05), width)..strokeCap = StrokeCap.butt)
      ..drawPath(dashes(line, 0.3, 0.45), _stroke(_ink(0.2), width)..strokeCap = StrokeCap.butt)
      ..drawPath(line.shift(const Offset(-0.2, -0.3)), _stroke(_glow(0.08), width * 0.4));
  }

  /// Резинка-область (манжета, пояс): вертикальные рубчики.
  void ribs(Path region, Color col) {
    fill(region, _dim(col, 0.06), drop: 0.5);
    within(region, () {
      final b = region.getBounds();
      hatch(b, angle: math.pi / 2, gap: 0.85, color: _ink(0.24), width: 0.32);
      hatch(b.shift(const Offset(0.4, 0)), angle: math.pi / 2, gap: 0.85, color: _glow(0.07), width: 0.2);
    });
    edge(region, col);
  }

  /// Металл: заклёпка, люверс, кнопка. Радиальный градиент + тень.
  void metal(Offset o, double r, {Color tint = _silver, bool hole = false}) {
    final rect = Rect.fromCircle(center: o, radius: r);
    c
      ..drawCircle(
        o.translate(0.25, 0.4),
        r,
        Paint()
          ..color = _ink(0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.4),
      )
      ..drawCircle(
        o,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.45, -0.5),
            radius: 1.1,
            colors: [_white, tint, _dim(tint, 0.55)],
            stops: const [0, 0.38, 1],
          ).createShader(rect),
      )
      ..drawCircle(o, r, _stroke(_dim(tint, 0.6), r * 0.12));
    if (hole) {
      c
        ..drawCircle(o, r * 0.48, Paint()..color = const Color(0xFF151515))
        ..drawCircle(o, r * 0.48, _stroke(_dim(tint, 0.5), r * 0.1));
    }
  }

  /// Пуговица: диск с фаской и четырьмя дырочками.
  void button(Offset o, double r, Color col) {
    final rect = Rect.fromCircle(center: o, radius: r);
    c
      ..drawCircle(
        o.translate(0.3, 0.5),
        r,
        Paint()
          ..color = _ink(0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.5),
      )
      ..drawCircle(
        o,
        r,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_lit(col, 0.35), col, _dim(col, 0.4)],
          ).createShader(rect),
      )
      ..drawCircle(o, r * 0.72, _stroke(_dim(col, 0.35), r * 0.14))
      ..drawCircle(o.translate(-r * 0.1, -r * 0.1), r * 0.72, _stroke(_glow(0.15), r * 0.08));
    final hole = Paint()..color = _dim(col, 0.65);
    for (final d in const [Offset(-1, -1), Offset(1, -1), Offset(-1, 1), Offset(1, 1)]) {
      c.drawCircle(o + d * (r * 0.24), r * 0.11, hole);
    }
  }

  /// Контактная тень на «полу» студии.
  void contact(Offset center, double w, double h, {double a = 0.5}) {
    c
      ..drawOval(
        Rect.fromCenter(center: center, width: w, height: h),
        Paint()
          ..color = _ink(a)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.6),
      )
      ..drawOval(
        Rect.fromCenter(center: center, width: w * 0.65, height: h * 0.45),
        Paint()
          ..color = _ink(a * 0.8)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.25),
      );
  }

  /// Мягкое пятно света/тени внутри детали.
  void spot(Offset o, double w, double h, Color col) {
    c.drawOval(
      Rect.fromCenter(center: o, width: w, height: h),
      Paint()
        ..color = col
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, math.min(w, h) * 0.35),
    );
  }

  /// Изнанка в вырезе: глубокая тень.
  void inside(Path p, Color col) {
    final b = p.getBounds();
    c.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_dim(col, 0.7), _dim(col, 0.45)],
        ).createShader(b),
    );
  }

  /// Тканевый ярлык с «текстом».
  void label(Rect r, Color text) {
    c
      ..drawRect(
        r.shift(const Offset(0.2, 0.4)),
        Paint()
          ..color = _ink(0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.4),
      )
      ..drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF7F4EE), Color(0xFFD9D4CB)],
          ).createShader(r),
      );
    final lines = _stroke(text, r.height * 0.12)..strokeCap = StrokeCap.butt;
    final w = r.width;
    c
      ..drawLine(
        Offset(r.left + w * 0.2, r.top + r.height * 0.35),
        Offset(r.right - w * 0.2, r.top + r.height * 0.35),
        lines,
      )
      ..drawLine(
        Offset(r.left + w * 0.3, r.top + r.height * 0.62),
        Offset(r.right - w * 0.3, r.top + r.height * 0.62),
        lines..strokeWidth = r.height * 0.07,
      );
    stitch(Path()..addRect(r.deflate(r.height * 0.1)), color: _ink(0.25), dash: 0.3, gap: 0.25, width: 0.12);
  }
}
