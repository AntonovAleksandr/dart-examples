// Карточка товара.
//   • id — из адреса, товар — через FutureLoader; пока грузится — скелетон той же раскладки;
//   • мобилка: галерея-шапка тянется и уходит с параллаксом; широкий — галерея слева, описание справа;
//   • ниже — ленты «Похожие» и «С этим носят» во всю ширину; панель «В корзину» прилипает к низу;
//   • цвет и размер — локальное состояние экрана: в адрес не попадают.
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart' show OverScrollHeaderStretchConfiguration;

import '../../core/async/future_loader.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../model/product.dart';
import '../navigation.dart';
import '../app_scope.dart';
import '../widgets/common.dart';
import '../widgets/product_widgets.dart';

/// Ширина, с которой карточка раскладывается в две колонки.
const _twoColumnWidth = 720.0;

/// Карточка товара: id из адреса, данные — через свой FutureBuilder.
class ProductScreen extends StatelessWidget {
  // Превью — объект из списка, id — для диплинка.
  const ProductScreen({super.key, required this.id, this.preview});

  final String id;

  /// Товар, который уже есть у плитки: показываем сразу, без скелетона, пока грузится карточка.
  final Product? preview;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.repositoryOf(context);
    return FutureLoader<Product>(
      reloadKey: id,
      loadData: () => repository.byId(id),
      builder: (context, state, retry) {
        final product = switch (state) {
          AsyncData(:final value) => value,
          _ => preview,
        };
        return CupertinoPageScaffold(
          navigationBar: CupertinoNavigationBar(
            // Непрозрачный навбар: галерея начинается под ним и может тянуться при overscroll.
            backgroundColor: context.palette.bg,
            middle: Text(
              state is AsyncError ? 'Нет такого товара' : (product?.title ?? ''),
              overflow: TextOverflow.ellipsis,
            ),
            border: Border(bottom: BorderSide(color: context.palette.line, width: 0.5)),
          ),
          // Один пульс на экран — для скелетона карточки и лент «Похожие».
          child: SkeletonPulse(
            child: switch (state) {
              AsyncError(:final error) => Center(
                child: ErrorState(error: error, retry: retry),
              ),
              _ when product != null => ProductView(product: product),
              _ => const ProductSkeleton(),
            },
          ),
        );
      },
    );
  }
}

/// Загруженный товар. Хранит выбранный цвет (перекрашивает галерею) и размер.
class ProductView extends StatefulWidget {
  const ProductView({super.key, required this.product});

  final Product product;

  @override
  State<ProductView> createState() => _ProductViewState();
}

class _ProductViewState extends State<ProductView> with RestorationMixin {
  // Выбор переживает смерть процесса: Restorable-значения пишутся в bucket маршрута.
  // Цвет — индексом, размер — строкой: в bucket кладут только простые значения.
  final _colorIndex = RestorableInt(0);
  late final _size = RestorableStringN(_defaultSize);

  String? get _defaultSize => widget.product.sizes.length == 1 ? widget.product.sizes.first : null;

  /// Свой id у каждого товара: восстановится выбор именно этой карточки.
  @override
  String get restorationId => 'product-${widget.product.id}';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_colorIndex, 'color');
    registerForRestoration(_size, 'size');
  }

  /// Выбранный размер — для тестов восстановления.
  @visibleForTesting
  String? get selectedSize => _size.value;

  ProductColor get _color {
    final colors = widget.product.colors;
    return colors[_colorIndex.value.clamp(0, colors.length - 1)];
  }

  @override
  void didUpdateWidget(ProductView old) {
    super.didUpdateWidget(old);
    if (old.product.id != widget.product.id) {
      _colorIndex.value = 0;
      _size.value = _defaultSize;
    }
  }

  @override
  void dispose() {
    _colorIndex.dispose();
    _size.dispose();
    super.dispose();
  }

  /// Перекрашенная копия — только для картинки; id, цена и остальное те же.
  Product get _tinted {
    final product = widget.product;
    return _color == product.colors.first ? product : product.withColor(_color);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _twoColumnWidth;
        return Stack(
          children: [
            CustomScrollView(
              // Позиция прокрутки — в PageStorage вкладки: карточку пересобрали — offset на месте.
              key: PageStorageKey<String>('product-${widget.product.id}'),
              slivers: [
                if (!wide)
                  SliverPersistentHeader(
                    delegate: _GalleryHeader(product: _tinted, height: _galleryHeight(constraints)),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.only(top: Space.l),
                  sliver: wide ? _twoColumns(constraints) : _oneColumn(),
                ),
                // Ленты — во всю ширину, под обеими колонками.
                ContentBox(
                  child: SectionHeader(
                    'Похожие',
                    onAll: () => context.navigation.openCategory(widget.product.category),
                  ),
                ),
                SliverToBoxAdapter(child: SimilarProductsRail(product: widget.product)),
                const ContentBox(child: SectionHeader('С этим носят')),
                SliverToBoxAdapter(child: CompleteLookRail(product: widget.product)),
                SliverToBoxAdapter(child: SizedBox(height: 120 + bottomInset)),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AddToCartBar(product: widget.product, selectedSize: () => _size.value, showTitle: wide),
            ),
          ],
        );
      },
    );
  }

  Widget _details() => ProductDetails(
    product: widget.product,
    color: _color,
    onColorChanged: (color) => setState(() => _colorIndex.value = widget.product.colors.indexOf(color)),
    initialSize: _size.value,
    // Размер нужен только кнопке в момент нажатия — без setState, лишних перестроек нет.
    onSizeChanged: (size) => _size.value = size,
  );

  /// Мобилка: галерея-шапка выше, здесь — только описание.
  Widget _oneColumn() {
    return ContentBox(
      child: Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: _details()),
      ),
    );
  }

  /// Широкий экран: галерея слева, описание справа — две колонки одного слайвера.
  Widget _twoColumns(BoxConstraints constraints) {
    return ContentWidth(
      sliver: SliverCrossAxisGroup(
        slivers: [
          SliverCrossAxisExpanded(
            flex: 11,
            sliver: SliverToBoxAdapter(
              child: LayoutBuilder(
                builder: (context, box) => _galleryWithThumbnails(box.maxWidth, constraints.maxHeight),
              ),
            ),
          ),
          const SliverConstrainedCrossAxis(maxExtent: Space.xxl, sliver: SliverToBoxAdapter()),
          SliverCrossAxisExpanded(flex: 9, sliver: SliverToBoxAdapter(child: _details())),
        ],
      ),
    );
  }

  static double _galleryHeight(BoxConstraints constraints) =>
      math.min(constraints.maxWidth * 5 / 4, constraints.maxHeight * 0.68);

  /// Галерея 4:5 + миниатюры; по высоте — не больше экрана, чтобы фото было видно целиком.
  Widget _galleryWithThumbnails(double width, double viewportHeight) {
    const thumbnails = ProductGallery.thumbnailSize + 12;
    final imageWidth = math.min(width - thumbnails, (viewportHeight - 140) * 4 / 5);
    return Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: imageWidth + thumbnails,
        height: imageWidth * 5 / 4,
        child: ProductGallery(product: _tinted, radius: Radii.card, thumbnails: true),
      ),
    );
  }
}

/// Шапка-галерея: при прокрутке уходит медленнее контента (параллакс), при оттягивании — растёт.
class _GalleryHeader extends SliverPersistentHeaderDelegate {
  const _GalleryHeader({required this.product, required this.height});

  final Product product;
  final double height;

  @override
  double get maxExtent => height;

  @override
  double get minExtent => 0;

  @override
  OverScrollHeaderStretchConfiguration get stretchConfiguration => OverScrollHeaderStretchConfiguration();

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return LayoutBuilder(
      builder: (context, box) {
        final imageHeight = math.max(box.maxHeight, height);
        return ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minHeight: imageHeight,
            maxHeight: imageHeight,
            child: Transform.translate(
              offset: Offset(0, -shrinkOffset * 0.5),
              child: ProductGallery(product: product),
            ),
          ),
        );
      },
    );
  }

  @override
  bool shouldRebuild(_GalleryHeader old) => old.product != product || old.height != height;
}

/// Описание товара: заголовок, цена, выбор цвета и размера, описание и разделы.
class ProductDetails extends StatelessWidget {
  const ProductDetails({
    super.key,
    required this.product,
    required this.color,
    required this.onColorChanged,
    required this.initialSize,
    required this.onSizeChanged,
  });

  final Product product;
  final ProductColor color;
  final ValueChanged<ProductColor> onColorChanged;
  final String? initialSize;
  final ValueChanged<String> onSizeChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductHeading(product: product),
        const SizedBox(height: Space.l),
        // Фото не перекрасить — цвет остаётся выбором; у вещи одного цвета выбора нет.
        if (product.colors.length > 1) ...[
          OptionHeader(title: 'Цвет', value: color.name),
          ColorPicker(colors: product.colors, selected: color, onSelect: onColorChanged),
          const SizedBox(height: Space.l),
        ],
        OptionHeader(
          title: 'Размер',
          trailing: SizeChartSheet.availableFor(product)
              ? CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 28),
                  onPressed: () => SizeChartSheet.show(context, product),
                  child: Text('Таблица размеров', style: context.text.muted.copyWith(color: context.palette.accent)),
                )
              : null,
        ),
        SizePicker(
          sizes: product.sizes,
          soldOut: product.soldOut,
          initial: initialSize,
          onChanged: onSizeChanged,
        ),
        const SizedBox(height: Space.l),
        const InfoRow(icon: CupertinoIcons.cube_box, text: 'Доставка 1–3 дня · бесплатно от 5 000 ₽'),
        const InfoRow(icon: CupertinoIcons.arrow_uturn_left, text: 'Примерка перед оплатой, возврат 14 дней'),
        const SizedBox(height: Space.m),
        const ThinDivider(),
        ProductSections(product: product),
      ],
    );
  }
}

/// Раздел, артикул, название, рейтинг, цена и «сейчас смотрят».
class ProductHeading extends StatelessWidget {
  const ProductHeading({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final discount = product.discount;
    final oldPrice = product.oldPriceText;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(child: SectionLabel(product.category.title)),
            const SizedBox(width: 12),
            Text(product.sku, style: context.text.label),
          ],
        ),
        const SizedBox(height: Space.s),
        Text(product.title, style: context.text.headline),
        const SizedBox(height: 12),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            RatingStars(rating: product.rating),
            Text(product.ratingText, style: context.text.body.copyWith(fontWeight: FontWeight.w600)),
            Text(product.reviewsText, style: context.text.muted),
          ],
        ),
        const SizedBox(height: Space.m),
        Wrap(
          spacing: 12,
          runSpacing: Space.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(product.priceText, style: context.text.priceLarge),
            if (oldPrice != null) Text(oldPrice, style: context.text.strike.copyWith(fontSize: 17)),
            if (discount != null) DiscountBadge(percent: discount, large: true),
          ],
        ),
        if (product.savingText != null) ...[
          const SizedBox(height: Space.xs),
          Text(product.savingText!, style: context.text.muted.copyWith(color: context.palette.accent)),
        ],
        const SizedBox(height: 12),
        WatchersCounter(productId: product.id),
      ],
    );
  }
}

/// Описание открыто сразу; состав, уход и доставка — раскрывающиеся разделы через тонкие линии.
class ProductSections extends StatelessWidget {
  const ProductSections({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProductDescription(product: product),
        const ThinDivider(),
        ExpandableSection(
          title: 'Состав и уход',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product.composition, style: context.text.body),
              const SizedBox(height: Space.s),
              for (final line in product.care) BulletLine(line),
            ],
          ),
        ),
        ExpandableSection(
          title: 'Доставка и возврат',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Курьером или в пункт выдачи за 1–3 дня. Бесплатно от 5 000 ₽.', style: context.text.body),
              const SizedBox(height: Space.s),
              Text(
                'Примерка перед оплатой. Вернуть можно в течение 14 дней, если вещь не носили и бирки на месте.',
                style: context.text.muted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Описание, «Детали» пунктами и посадка — видно сразу, без раскрытия.
class ProductDescription extends StatelessWidget {
  const ProductDescription({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Описание', style: context.text.body.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Text(
            product.description,
            style: context.text.body.copyWith(height: 1.55, color: context.palette.ink.withValues(alpha: 0.87)),
          ),
          if (product.details.isNotEmpty) ...[
            const SizedBox(height: Space.l),
            Text('Детали', style: context.text.body.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: Space.s),
            for (final line in product.details) BulletLine(line),
          ],
          const SizedBox(height: Space.l),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(CupertinoIcons.person, size: 18, color: context.palette.muted),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(product.fit, style: context.text.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Пункт списка: короткое тире и текст с переносом.
class BulletLine extends StatelessWidget {
  const BulletLine(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('—  ', style: context.text.muted),
          Expanded(child: Text(text, style: context.text.muted)),
        ],
      ),
    );
  }
}

/// Скелетон карточки — та же раскладка, что у загруженной: ничего не прыгает.
class ProductSkeleton extends StatelessWidget {
  const ProductSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < _twoColumnWidth) return _NarrowSkeleton(constraints: constraints);
          return _WideSkeleton(constraints: constraints);
        },
      ),
    );
  }
}

/// Строки-заглушки текста: раздел, название, рейтинг, цена, кнопка.
class _SkeletonLines extends StatelessWidget {
  const _SkeletonLines({required this.maxWidth});

  final double maxWidth;

  static const _titleWidthShare = 0.7;
  static const _maxTitleWidth = 320.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SkeletonBox(width: 120, height: 12),
        const SizedBox(height: Space.m),
        SkeletonBox(width: math.min(_maxTitleWidth, maxWidth * _titleWidthShare), height: 28),
        const SizedBox(height: Space.m),
        const SkeletonBox(width: 160, height: 16),
        const SizedBox(height: Space.l),
        const SkeletonBox(width: 140, height: 28),
        const SizedBox(height: Space.xl),
        const SkeletonBox(width: 200, height: 40, radius: Radii.pill),
      ],
    );
  }
}

/// Узкий экран: картинка во всю ширину, под ней строки.
class _NarrowSkeleton extends StatelessWidget {
  const _NarrowSkeleton({required this.constraints});

  final BoxConstraints constraints;

  /// Картинка 4:5, но не выше этой доли экрана.
  static const _maxImageHeightShare = 0.68;

  @override
  Widget build(BuildContext context) {
    final imageHeight = math.min(
      constraints.maxWidth * 5 / 4,
      constraints.maxHeight * _maxImageHeightShare,
    );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      children: [
        SizedBox(height: imageHeight, child: const SkeletonBox(radius: 0)),
        Padding(
          padding: const EdgeInsets.all(Space.m),
          child: _SkeletonLines(maxWidth: constraints.maxWidth),
        ),
      ],
    );
  }
}

/// Широкий экран: картинка слева (11 частей), строки справа (9 частей) — как у загруженной карточки.
class _WideSkeleton extends StatelessWidget {
  const _WideSkeleton({required this.constraints});

  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxContentWidth),
        child: Padding(
          padding: const EdgeInsets.all(Space.l),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 11, child: _imagePlaceholder()),
              const SizedBox(width: Space.xxl),
              Expanded(flex: 9, child: _SkeletonLines(maxWidth: constraints.maxWidth)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder() {
    return AspectRatio(
      aspectRatio: 4 / 5,
      child: Align(
        alignment: Alignment.topLeft,
        child: LayoutBuilder(
          builder: (context, box) => SkeletonBox(
            width: box.maxWidth,
            height: math.min(box.maxHeight, constraints.maxHeight - Space.xxl),
            radius: Radii.card,
          ),
        ),
      ),
    );
  }
}
