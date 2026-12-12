// Картинки товаров рисуем сами: CustomPainter, сетка 100×100, без сети и файлов.
//   • «студийный кадр»: фон-градиент + контактная тень, объём — градиенты от цвета товара;
//   • реализм дешёвыми средствами: складки, строчка пунктиром, резинки штрихами, шум ткани;
//   • кеш картинок: рисунок растеризуется один раз на размер, дальше выводится готовая текстура.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../core/theme.dart';
import '../model/product.dart';

part 'garment_art/atelier.dart';
part 'garment_art/bag.dart';
part 'garment_art/cap.dart';
part 'garment_art/dress.dart';
part 'garment_art/hoodie.dart';
part 'garment_art/palette.dart';
part 'garment_art/pants.dart';
part 'garment_art/puffer.dart';
part 'garment_art/sneaker.dart';
part 'garment_art/tee.dart';
part 'garment_art/trench.dart';

/// Картинка товара в «студии»: квадратная плитка с фоном и нарисованной вещью.
class GarmentArt extends StatelessWidget {
  const GarmentArt({super.key, required this.product, this.padding = 14, this.view = GarmentView.front});

  final Product product;
  final double padding;
  final GarmentView view;

  @override
  Widget build(BuildContext context) {
    // Деталь — крупный план во всю плитку, без полей.
    final detail = view == GarmentView.detail;
    return AspectRatio(
      aspectRatio: 1,
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: _studioGradient(context.palette),
            borderRadius: const BorderRadius.all(Radius.circular(10)),
          ),
          child: Padding(
            padding: EdgeInsets.all(detail ? 0 : padding),
            child: CustomPaint(
              isComplex: true,
              painter: GarmentPainter(
                kind: product.kind,
                color: product.color,
                trim: product.trim,
                view: view,
                pixelRatio: MediaQuery.maybeDevicePixelRatioOf(context) ?? 2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Студийный фон: мягкое пятно света сверху-слева, края уходят в тень — графит или светло-серый.
RadialGradient _studioGradient(AppPalette palette) {
  final colors = palette.isDark
      ? [const Color(0xFF3A3A3A), palette.raised, const Color(0xFF1E1E1E)]
      : [const Color(0xFFFFFFFF), palette.raisedLow, const Color(0xFFDCDCD8)];
  return RadialGradient(center: const Alignment(-0.2, -0.4), radius: 1.1, colors: colors, stops: const [0, 0.55, 1]);
}

/// Рисует вещь вида [kind] в цветах [color] и [trim]; готовые картинки кеширует.
class GarmentPainter extends CustomPainter {
  const GarmentPainter({
    required this.kind,
    required this.color,
    required this.trim,
    this.view = GarmentView.front,
    this.pixelRatio = 2,
  });

  final GarmentKind kind;
  final Color color;
  final Color trim;
  final GarmentView view;
  final double pixelRatio;

  // Рисунок дорогой (размытые тени и складки), поэтому рисуем его один раз в картинку
  // нужного размера и дальше только выводим готовую текстуру.
  static final _images = <(GarmentKind, Color, Color, GarmentView, int), ui.Image>{};
  static const _maxCachedImages = 120;
  static const _sizeStep = 64;

  static ui.Image _image(GarmentKind kind, Color color, Color trim, GarmentView view, int pixels) {
    final key = (kind, color, trim, view, pixels);
    final cached = _images[key];
    if (cached != null) return cached;
    if (_images.length >= _maxCachedImages) {
      for (final image in _images.values) {
        image.dispose();
      }
      _images.clear();
    }
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixels / 100);
    _Atelier(canvas, kind, color, trim, view).draw();
    final picture = recorder.endRecording();
    final image = picture.toImageSync(pixels, pixels);
    picture.dispose();
    return _images[key] = image;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    if (side <= 0) return;
    if (view == GarmentView.detail) {
      canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)));
    }
    // Размер картинки округляем вверх до шага: соседние плитки делят одну текстуру.
    final wanted = (side * pixelRatio).ceil();
    final pixels = ((wanted + _sizeStep - 1) ~/ _sizeStep) * _sizeStep;
    final image = _image(kind, color, trim, view, pixels);
    final target = Rect.fromLTWH((size.width - side) / 2, (size.height - side) / 2, side, side);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, pixels.toDouble(), pixels.toDouble()),
      target,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  @override
  bool shouldRepaint(GarmentPainter old) =>
      old.kind != kind ||
      old.color != color ||
      old.trim != trim ||
      old.view != view ||
      old.pixelRatio != pixelRatio;
}
