// Картинка товара — одна на всё приложение: плитки, ленты, галерея, баннер, разделы.
//   • фото-пэкшот на светлой подложке: белый фон снимка «умножаем» на цвет подложки — швов нет;
//   • ракурс: спереди — фото 1, сзади — фото 2 (если есть), деталь — фото 1 крупным планом;
//   • фото нет (или не загрузилось) — рисуем GarmentArt.
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../core/theme.dart';
import '../data/product_photos.dart';
import '../model/product.dart';
import 'garment_art.dart';

/// Светлая подложка фото: не белая — на графите не режет глаз.
const _photoBackground = Color(0xFFEDEDEB);

/// Картинка товара: фото, если есть, иначе рисунок GarmentArt.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.product,
    this.view = GarmentView.front,
    this.radius = Radii.tile,
  });

  final Product product;
  final GarmentView view;
  final double radius;

  /// Путь к нужному снимку или `null`, если фото у товара нет.
  String? get _photoPath {
    final photos = productPhotos[product.id];
    if (photos == null || photos.isEmpty) return null;
    final path = view == GarmentView.back && photos.length > 1 ? photos[1] : photos.first;
    return path.startsWith('assets/') ? path : 'assets/products/$path';
  }

  @override
  Widget build(BuildContext context) {
    final path = _photoPath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: path == null
          ? _PaintedImage(product: product, view: view)
          : _Photo(path: path, product: product, view: view),
    );
  }
}

/// Снимок на светлой подложке с тонкой внутренней рамкой.
class _Photo extends StatelessWidget {
  const _Photo({required this.path, required this.product, required this.view});

  final String path;
  final Product product;
  final GarmentView view;

  @override
  Widget build(BuildContext context) {
    final detail = view == GarmentView.detail;
    return DecoratedBox(
      decoration: const BoxDecoration(color: _photoBackground),
      position: DecorationPosition.background,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(border: Border.all(color: const Color(0x14000000), width: 0.5)),
        child: LayoutBuilder(
          builder: (context, box) {
            // Декодируем под размер плитки — в сетке не держим в памяти полноразмерные фото.
            final scale = detail ? 2.2 : 1.0;
            final width = box.maxWidth.isFinite ? box.maxWidth : 400.0;
            final cacheWidth = _bucket(width * scale * MediaQuery.devicePixelRatioOf(context));
            final image = Padding(
              padding: EdgeInsets.all(detail ? 0 : width * 0.08),
              child: Image.asset(
                path,
                fit: BoxFit.contain,
                cacheWidth: cacheWidth,
                gaplessPlayback: true,
                // Белый фон снимка × цвет подложки = цвет подложки: фото «растворяется» в плитке.
                color: _photoBackground,
                colorBlendMode: BlendMode.multiply,
                frameBuilder: _fadeIn,
                errorBuilder: (context, error, stack) => _PaintedImage(product: product, view: view),
              ),
            );
            if (!detail) return SizedBox.expand(child: image);
            // Деталь — тот же снимок крупно: верх-середина, где фактура и отделка.
            return SizedBox.expand(
              child: Transform.scale(scale: scale, alignment: const Alignment(0, -0.35), child: image),
            );
          },
        ),
      ),
    );
  }

  /// Ширина декодирования — ступеньками: плитка и галерея чаще попадают в один кэш.
  static int _bucket(double pixels) {
    for (final step in const [300, 500, 800, 1200, 1800]) {
      if (pixels <= step) return step;
    }
    return 2400;
  }

  static Widget _fadeIn(BuildContext context, Widget child, int? frame, bool wasSynchronouslyLoaded) {
    if (wasSynchronouslyLoaded) return child;
    return AnimatedOpacity(
      opacity: frame == null ? 0 : 1,
      duration: const Duration(milliseconds: 200),
      child: child,
    );
  }
}

/// Запасной вариант — нарисованная вещь, вписанная «cover» в любые пропорции.
class _PaintedImage extends StatelessWidget {
  const _PaintedImage({required this.product, required this.view});

  final Product product;
  final GarmentView view;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.imageGradient),
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox.square(
            dimension: 320,
            child: GarmentArt(product: product, view: view, padding: 48),
          ),
        ),
      ),
    );
  }
}
