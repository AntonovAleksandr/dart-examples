// Части карточки товара — каждая отвечает за одно.
//   • галерея ракурсов, выбор цвета и размера, кнопка «В корзину», раскрывающиеся разделы;
//   • всё локальное состояние — в своих StatefulWidget, наверх отдаём только колбэки;
//   • таблица размеров — pageless-шторка: её нет в адресе, новых маршрутов не нужно.
import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';

import '../../core/async/future_loader.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../model/product.dart';
import '../app_scope.dart';
import 'common.dart';

/// Галерея: PageView ракурсов, точки-«таблетки» снизу. Первый кадр — Hero с тегом плитки.
/// `thumbnails: true` — миниатюры слева (широкий экран). Заполняет отведённое место.
class ProductGallery extends StatefulWidget {
  const ProductGallery({super.key, required this.product, this.radius = 0, this.thumbnails = false});

  final Product product;
  final double radius;
  final bool thumbnails;

  static const thumbnailSize = 64.0;

  @override
  State<ProductGallery> createState() => _ProductGalleryState();
}

class _ProductGalleryState extends State<ProductGallery> {
  // keepPage: false — номер кадра не пишем в PageStorage страницы (там уже лежит её прокрутка).
  final _controller = PageController(keepPage: false);
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showPage(int page) {
    _controller.animateToPage(page, duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic);
  }

  Widget _image(int index) {
    final image = ProductImage(
      product: widget.product,
      view: GarmentView.values[index],
      radius: widget.radius,
    );
    if (index != 0) return image;
    return Hero(tag: 'art-${widget.product.id}', child: image);
  }

  @override
  Widget build(BuildContext context) {
    final pager = Stack(
      fit: StackFit.expand,
      children: [
        HorizontalScroll(
          child: PageView.builder(
            controller: _controller,
            itemCount: GarmentView.values.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => _image(index),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: Space.m,
          child: PageDots(count: GarmentView.values.length, current: _page, onTap: _showPage),
        ),
      ],
    );
    if (!widget.thumbnails) return pager;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            for (var i = 0; i < GarmentView.values.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _Thumbnail(
                  product: widget.product,
                  view: GarmentView.values[i],
                  selected: i == _page,
                  onTap: () => _showPage(i),
                ),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(child: pager),
      ],
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.product, required this.view, required this.selected, required this.onTap});

  final Product product;
  final GarmentView view;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: ProductGallery.thumbnailSize,
        height: ProductGallery.thumbnailSize * 5 / 4,
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: selected ? context.palette.ink : context.palette.line, width: selected ? 1.5 : 0.5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: ProductImage(product: product, view: view, radius: 10),
      ),
    );
  }
}

/// Точки страниц: текущая — вытянутая «таблетка».
class PageDots extends StatelessWidget {
  const PageDots({super.key, required this.count, required this.current, required this.onTap});

  final int count;
  final int current;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(i),
            child: Padding(
              padding: const EdgeInsets.all(Space.xs),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: i == current ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == current ? context.palette.ink : context.palette.ink.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Подпись над выбором: «Цвет: Голубой», справа — необязательная ссылка.
class OptionHeader extends StatelessWidget {
  const OptionHeader({super.key, required this.title, this.value, this.trailing});

  final String title;
  final String? value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(value == null ? title : '$title: ', style: context.text.body.copyWith(fontWeight: FontWeight.w600)),
          if (value != null)
            Flexible(
              child: Text(value!, style: context.text.body, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

/// Цвета — кружки; выбранный обведён кольцом.
class ColorPicker extends StatelessWidget {
  const ColorPicker({super.key, required this.colors, required this.selected, required this.onSelect});

  final List<ProductColor> colors;
  final ProductColor selected;
  final ValueChanged<ProductColor> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      children: [
        for (final color in colors)
          _ColorSwatch(color: color, selected: color == selected, onTap: () => onSelect(color)),
      ],
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({required this.color, required this.selected, required this.onTap});

  final ProductColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: color.name,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: selected ? context.palette.ink : const Color(0x00000000), width: 1.5),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color.color,
              shape: BoxShape.circle,
              border: Border.all(color: context.palette.ink.withValues(alpha: 0.15)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Размеры — «таблетки». Выбранный залит белым, распроданный зачёркнут и не нажимается.
/// Локальное состояние — StatefulWidget: выбранный размер нужен только этому экрану.
class SizePicker extends StatefulWidget {
  const SizePicker({super.key, required this.sizes, this.soldOut = const [], this.initial, this.onChanged});

  final List<String> sizes;
  final List<String> soldOut;
  final String? initial;
  final ValueChanged<String>? onChanged;

  @override
  State<SizePicker> createState() => _SizePickerState();
}

class _SizePickerState extends State<SizePicker> {
  late String? _selected = widget.initial;

  void _select(String size) {
    setState(() => _selected = size);
    widget.onChanged?.call(size);
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Space.s,
      runSpacing: Space.s,
      children: [
        for (final size in widget.sizes)
          _SizePill(
            size: size,
            selected: size == _selected,
            soldOut: widget.soldOut.contains(size),
            onTap: () => _select(size),
          ),
      ],
    );
  }
}

class _SizePill extends StatelessWidget {
  const _SizePill({required this.size, required this.selected, required this.soldOut, required this.onTap});

  final String size;
  final bool selected;
  final bool soldOut;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = soldOut
        ? context.palette.muted.withValues(alpha: 0.6)
        : (selected ? context.palette.bg : context.palette.ink);
    return GestureDetector(
      onTap: soldOut ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 40,
        constraints: const BoxConstraints(minWidth: 56),
        padding: const EdgeInsets.symmetric(horizontal: Space.m),
        decoration: BoxDecoration(
          color: selected ? context.palette.ink : const Color(0x00000000),
          border: Border.all(color: selected ? context.palette.ink : context.palette.line),
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        // widthFactor: 1 — «таблетка» по ширине текста, а не на всю строку.
        child: Center(
          widthFactor: 1,
          child: Text(
            size,
            style: context.text.body.copyWith(
              fontSize: 15,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: textColor,
              decoration: soldOut ? TextDecoration.lineThrough : null,
              decorationColor: textColor,
            ),
          ),
        ),
      ),
    );
  }
}

enum _CartState { idle, needSize, added }

/// Панель покупки: цена, «В корзину», сердечко. Прилипает к низу экрана, фон — под размытием.
///   • корзины-вкладки нет — подтверждаем на месте зелёным «Добавлено ✓» и через 2 с возвращаем кнопку;
///   • на широком экране рядом с ценой — название, кнопка не шире 320.
class AddToCartBar extends StatefulWidget {
  const AddToCartBar({super.key, required this.product, required this.selectedSize, this.showTitle = false});

  final Product product;

  /// Размер спрашиваем в момент нажатия — выбор размера не перестраивает панель.
  final String? Function() selectedSize;
  final bool showTitle;

  @override
  State<AddToCartBar> createState() => _AddToCartBarState();
}

class _AddToCartBarState extends State<AddToCartBar> {
  _CartState _state = _CartState.idle;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel(); // экран закрыли раньше 2 с — таймер не должен звать setState
    super.dispose();
  }

  void _addToCart() {
    final needsSize = widget.product.sizes.length > 1 && widget.selectedSize() == null;
    setState(() => _state = needsSize ? _CartState.needSize : _CartState.added);
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _state = _CartState.idle);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return GlassBar(
      top: true,
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gutter = contentGutter(constraints.maxWidth);
          return Padding(
            padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 12 + bottomInset),
            child: Row(
              children: [
                Expanded(
                  child: _PriceColumn(product: widget.product, showTitle: widget.showTitle),
                ),
                const SizedBox(width: Space.m),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: widget.showTitle ? 320 : constraints.maxWidth * 0.5),
                  child: SizedBox(width: double.infinity, child: _cartButton()),
                ),
                const SizedBox(width: Space.s),
                Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border.all(color: context.palette.line),
                    borderRadius: BorderRadius.circular(Radii.tile),
                  ),
                  child: HeartButton(productId: widget.product.id, size: 24),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _cartButton() {
    return SizedBox(
      height: 50,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: switch (_state) {
          _CartState.added => _CartMessage(
            key: const ValueKey('added'),
            text: 'Добавлено ✓',
            color: context.palette.success,
          ),
          _CartState.needSize => _CartMessage(
            key: const ValueKey('size'),
            text: 'Выберите размер',
            color: context.palette.danger,
          ),
          _CartState.idle => SizedBox.expand(
            key: const ValueKey('idle'),
            child: CupertinoButton.filled(
              padding: EdgeInsets.zero,
              borderRadius: BorderRadius.circular(Radii.tile),
              onPressed: _addToCart,
              child: const Text('В корзину', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        },
      ),
    );
  }
}

class _PriceColumn extends StatelessWidget {
  const _PriceColumn({required this.product, required this.showTitle});

  final Product product;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final old = product.oldPriceText;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle)
          Text(
            product.title,
            style: context.text.body.copyWith(fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(product.priceText, style: context.text.price.copyWith(fontSize: 18)),
            if (old != null) ...[
              const SizedBox(width: Space.s),
              Flexible(
                child: Text(old, style: context.text.strike.copyWith(fontSize: 13), maxLines: 1, softWrap: false),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _CartMessage extends StatelessWidget {
  const _CartMessage({super.key, required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(Radii.tile),
      ),
      child: Text(
        text,
        style: context.text.body.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Раскрывающийся раздел: заголовок, шеврон поворачивается, тонкая линия снизу.
class ExpandableSection extends StatefulWidget {
  const ExpandableSection({super.key, required this.title, required this.child, this.initiallyOpen = false});

  final String title;
  final Widget child;
  final bool initiallyOpen;

  @override
  State<ExpandableSection> createState() => _ExpandableSectionState();
}

class _ExpandableSectionState extends State<ExpandableSection> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              children: [
                Expanded(
                  child: Text(widget.title, style: context.text.body.copyWith(fontWeight: FontWeight.w600)),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(CupertinoIcons.chevron_down, size: 16, color: context.palette.muted),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(padding: const EdgeInsets.only(bottom: 20), child: widget.child)
              : const SizedBox(width: double.infinity),
        ),
        const ThinDivider(),
      ],
    );
  }
}

/// «Сейчас смотрят» — Stream: число приходит, пока экран открыт. Закрыли — подписка отменена.
class WatchersCounter extends StatelessWidget {
  const WatchersCounter({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    return StreamValueBuilder<int>(
      stream: () => AppScope.repositoryOf(context).watchers(productId),
      builder: (context, count) => Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: context.palette.accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: Space.s),
          Flexible(
            child: Text(
              count == null ? 'подключаемся…' : 'сейчас смотрят: $count',
              style: context.text.caption,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Строка с иконкой: доставка, возврат.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: context.palette.muted),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: context.text.muted)),
        ],
      ),
    );
  }
}

/// «Похожие» — лента во всю ширину. Ещё один Future; тап по плитке — push через контракт навигации.
class SimilarProductsRail extends StatelessWidget {
  const SimilarProductsRail({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.repositoryOf(context);
    return FutureLoader<List<Product>>(
      reloadKey: product.id,
      loadData: () => repository.similar(product),
      builder: (context, state, retry) => LoadView(
        state: state,
        retry: retry,
        loading: const ProductRail.skeleton(),
        data: (items) => ProductRail(products: items),
      ),
    );
  }
}

/// «С этим носят» — вещи из соседних разделов.
/// Без Hero: товар может оказаться и в «Похожих», а тег на странице должен быть один.
class CompleteLookRail extends StatelessWidget {
  const CompleteLookRail({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.repositoryOf(context);
    return FutureLoader<List<Product>>(
      reloadKey: product.id,
      loadData: () => repository.completeLook(product),
      builder: (context, state, retry) => LoadView(
        state: state,
        retry: retry,
        loading: const ProductRail.skeleton(),
        data: (items) => ProductRail(products: items, hero: false),
      ),
    );
  }
}

/// Таблица размеров по разделу. Аксессуарам («один размер») не нужна.
class SizeChartSheet extends StatelessWidget {
  const SizeChartSheet({super.key, required this.product, required this.scrollController});

  final Product product;
  final ScrollController scrollController;

  static bool availableFor(Product product) => product.category != Category.accessories;

  /// Pageless-шторка: в адресе её нет, закрывается свайпом вниз, «Готово» или системной «назад».
  static void show(BuildContext context, Product product) {
    Navigator.of(context).push(
      CupertinoSheetRoute<void>(
        scrollableBuilder: (context, controller) =>
            SizeChartSheet(product: product, scrollController: controller),
      ),
    );
  }

  static const _clothes = [
    ['XS', '42', '82–86', '64–68', '88–92'],
    ['S', '44', '86–90', '68–72', '92–96'],
    ['M', '46', '90–94', '72–76', '96–100'],
    ['L', '48', '94–98', '76–80', '100–104'],
    ['XL', '50', '98–102', '80–84', '104–108'],
  ];
  static const _pants = [
    ['XS', '42', '64–68', '88–92', '78'],
    ['S', '44', '68–72', '92–96', '79'],
    ['M', '46', '72–76', '96–100', '80'],
    ['L', '48', '76–80', '100–104', '81'],
    ['XL', '50', '80–84', '104–108', '82'],
  ];
  static const _shoes = [
    ['38', '39', '24,5'],
    ['39', '40', '25,0'],
    ['40', '41', '25,5'],
    ['41', '42', '26,5'],
    ['42', '43', '27,0'],
    ['43', '44', '28,0'],
    ['44', '45', '28,5'],
  ];

  List<String> get _headerCells => switch (product.category) {
    Category.pants => const ['Размер', 'RU', 'Талия', 'Бёдра', 'Шаг'],
    Category.shoes => const ['RU', 'EU', 'Стопа'],
    _ => const ['Размер', 'RU', 'Грудь', 'Талия', 'Бёдра'],
  };

  List<List<String>> get _rows => switch (product.category) {
    Category.pants => _pants,
    Category.shoes => _shoes,
    _ => _clothes,
  };

  TableRow _row(List<String> cells, TextStyle style) {
    return TableRow(
      children: [
        for (final cell in cells)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(cell, style: style),
          ),
      ],
    );
  }

  static const _sheetMaxWidth = 640.0;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.bg,
      child: ListView(
        controller: scrollController,
        padding: EdgeInsets.fromLTRB(
          Space.l,
          Space.l,
          Space.l,
          MediaQuery.paddingOf(context).bottom + Space.xl,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _sheetMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _header(context),
                  Text('Таблица размеров', style: context.text.headline),
                  const SizedBox(height: Space.l),
                  _table(context),
                  const SizedBox(height: Space.m),
                  Text(_unitsNote, style: context.text.caption),
                  const SizedBox(height: Space.l),
                  Text('Как вам подойдёт', style: context.text.lead),
                  const SizedBox(height: Space.s),
                  Text(product.fit, style: context.text.muted),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Раздел и кнопка «Готово».
  Widget _header(BuildContext context) {
    return Row(
      children: [
        Expanded(child: SectionLabel(product.category.title)),
        CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size(44, 32),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Готово', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _table(BuildContext context) {
    final cellStyle = context.text.body.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final line = BorderSide(color: context.palette.line, width: 0.5);
    return Table(
      border: TableBorder(top: line, bottom: line, horizontalInside: line),
      children: [
        _row(_headerCells, context.text.label),
        for (final row in _rows) _row(row, cellStyle),
      ],
    );
  }

  String get _unitsNote =>
      product.category == Category.shoes ? 'Длина стопы — в сантиметрах.' : 'Обхваты — в сантиметрах.';
}
