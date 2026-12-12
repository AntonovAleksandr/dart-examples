// Общие кирпичики экранов.
//   • ShopPage — CustomScrollView: большой заголовок, pull-to-refresh, закреплённая шапка, слайверы;
//   • плитка товара, сетка (SliverGrid), лента во всю ширину экрана, скелетоны, пустые состояния;
//   • шелл: таб-бар под размытием на мобилке, боковая панель на широком экране.
import 'dart:ui' show ImageFilter, PointerDeviceKind;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../../core/async/future_loader.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../model/product.dart';
import '../navigation.dart';
import '../state/favorites_scope.dart';
import '../state/rebuild_highlighter.dart';
import 'product_image.dart';

export 'product_image.dart';

/// Каркас экрана.
///   • `children` — обычные виджеты в колонке контента (не шире 1100, по центру);
///   • `slivers` — слайверы во всю ширину: сетку оборачивайте в ContentWidth, ленты — нет;
///   • `pinned` — шапка, прилипающая под навбаром; `onRefresh` — потянуть вниз, чтобы обновить;
///   • `navBar: false` — без навбара: заголовок рисует сам экран (главная);
///   • `scrollStorageKey` — позиция прокрутки — в PageStorage вкладки: экран пересоздали — offset вернулся.
class ShopPage extends StatelessWidget {
  const ShopPage({
    super.key,
    required this.title,
    this.children = const [],
    this.slivers = const [],
    this.trailing,
    this.pinned,
    this.onRefresh,
    this.navBar = true,
    this.scrollStorageKey,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> slivers;
  final Widget? trailing;
  final Widget? pinned;
  final Future<void> Function()? onRefresh;
  final bool navBar;

  /// Имя для PageStorageKey прокрутки; уникально в пределах маршрута.
  final String? scrollStorageKey;

  @override
  Widget build(BuildContext context) {
    final refresh = onRefresh;
    final storageKey = scrollStorageKey;
    return CupertinoPageScaffold(
      child: SkeletonPulse(
        child: CustomScrollView(
          // Позиция прокрутки — в PageStorage вкладки (у каждого маршрута своё хранилище).
          key: storageKey == null ? null : PageStorageKey<String>(storageKey),
          slivers: [
            if (navBar)
              CupertinoSliverNavigationBar(
                largeTitle: Text(title),
                trailing: trailing,
                border: Border(bottom: BorderSide(color: context.palette.line, width: 0.5)),
              ),
            ?pinned,
            if (refresh != null) CupertinoSliverRefreshControl(onRefresh: refresh),
            SliverSafeArea(
              top: !navBar && pinned == null,
              left: false,
              right: false,
              sliver: SliverPadding(
                padding: const EdgeInsets.only(top: Space.s, bottom: Space.xxl),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    if (children.isNotEmpty) ContentWidth(sliver: SliverList.list(children: children)),
                    ...slivers,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Наибольшая ширина колонки контента на широком экране.
const maxContentWidth = 1100.0;

/// Поле слева и справа от контента: 16 на телефоне, на широком — столько, чтобы колонка встала по центру.
double contentGutter(double width) => ((width - maxContentWidth) / 2).clamp(Space.m, double.infinity);

/// Колонка контента для слайверов: поля по краям, на широком экране — по центру.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.sliver});

  final Widget sliver;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) => SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: contentGutter(constraints.crossAxisExtent)),
        sliver: sliver,
      ),
    );
  }
}

/// То же для обычного виджета внутри слайвера во всю ширину.
class ContentBox extends StatelessWidget {
  const ContentBox({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ContentWidth(sliver: SliverToBoxAdapter(child: child));
}

/// Полоса под размытием: таб-бар, прилипающие шапки, нижняя панель товара.
class GlassBar extends StatelessWidget {
  const GlassBar({super.key, required this.child, this.top = false, this.bottom = true});

  final Widget child;
  final bool top;
  final bool bottom;

  @override
  Widget build(BuildContext context) {
    final side = BorderSide(color: context.palette.line, width: 0.5);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.palette.glass,
            border: Border(top: top ? side : BorderSide.none, bottom: bottom ? side : BorderSide.none),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ── Загрузка ──

/// `AsyncState<T>` → виджет: `switch` по sealed-классу обязан покрыть все три случая.
class LoadView<T> extends StatelessWidget {
  const LoadView({super.key, required this.state, required this.retry, required this.data, this.loading});

  final AsyncState<T> state;
  final VoidCallback retry;
  final Widget Function(T value) data;

  /// Скелетон на время загрузки; по умолчанию — индикатор.
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      AsyncLoading() =>
        loading ??
            const Padding(
              padding: EdgeInsets.symmetric(vertical: Space.xxl),
              child: CupertinoActivityIndicator(radius: 14),
            ),
      AsyncData(:final value) => data(value),
      AsyncError(:final error) => ErrorState(error: error, retry: retry),
    };
  }
}

/// То же для слайверов: загрузка — скелетон-слайвер, ошибка — блок с «Повторить».
class SliverLoadView<T> extends StatelessWidget {
  const SliverLoadView({
    super.key,
    required this.state,
    required this.retry,
    required this.data,
    required this.loading,
  });

  final AsyncState<T> state;
  final VoidCallback retry;
  final Widget Function(T value) data;
  final Widget loading;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      AsyncLoading() => loading,
      AsyncData(:final value) => data(value),
      AsyncError(:final error) => SliverToBoxAdapter(
        child: ErrorState(error: error, retry: retry),
      ),
    };
  }
}

/// Ошибка загрузки: текст и кнопка «Повторить».
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, required this.retry});

  final Object error;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xxl, horizontal: Space.m),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.exclamationmark_circle, size: 40, color: context.palette.muted),
          const SizedBox(height: Space.m),
          Text('$error', style: context.text.lead, textAlign: TextAlign.center),
          const SizedBox(height: Space.s),
          Text(
            'Проверьте соединение и попробуйте ещё раз',
            style: context.text.muted,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.m),
          CupertinoButton(onPressed: retry, child: const Text('Повторить')),
        ],
      ),
    );
  }
}

/// Пустое состояние: значок, заголовок, пояснение, действие.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xxl, horizontal: Space.l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(color: context.palette.raised, shape: BoxShape.circle),
            child: Icon(icon, size: 36, color: context.palette.muted),
          ),
          const SizedBox(height: Space.l),
          Text(title, style: context.text.lead, textAlign: TextAlign.center),
          const SizedBox(height: Space.s),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(subtitle, style: context.text.muted, textAlign: TextAlign.center),
          ),
          if (action != null) ...[
            const SizedBox(height: Space.l),
            CupertinoButton.filled(
              onPressed: onAction,
              borderRadius: BorderRadius.circular(Radii.pill),
              padding: const EdgeInsets.symmetric(horizontal: Space.xl),
              child: Text(action!, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Общий «пульс» скелетонов экрана: один AnimationController на экран, а не на каждую заглушку.
/// Тикает, только пока на экране есть заглушки; скрытые вкладки останавливает TickerMode.
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  int _boxes = 0;

  void _attach() {
    _boxes++;
    if (_boxes == 1) _controller.repeat(reverse: true);
  }

  void _detach() {
    _boxes--;
    if (_boxes == 0) _controller.stop();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _SkeletonPulseScope(state: this, child: widget.child);
}

class _SkeletonPulseScope extends InheritedWidget {
  const _SkeletonPulseScope({required this.state, required super.child});

  final _SkeletonPulseState state;

  @override
  bool updateShouldNotify(_SkeletonPulseScope old) => false;
}

/// Серая заглушка. Под SkeletonPulse — мягко пульсирует, без него — просто серая.
class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, this.width, this.height, this.radius = 6});

  final double? width;
  final double? height;
  final double radius;

  /// Цвета пульса: от поверхности к чуть более контрастному оттенку.
  static (Color, Color) _pulseColors(AppPalette palette) {
    if (palette.isDark) return (palette.raised, const Color(0xFF363636));
    return (palette.raisedLow, const Color(0xFFE2E2DE));
  }

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> {
  _SkeletonPulseState? _pulse;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final pulse = context.getInheritedWidgetOfExactType<_SkeletonPulseScope>()?.state;
    if (pulse == _pulse) return;
    _pulse?._detach();
    _pulse = pulse?.._attach();
  }

  @override
  void dispose() {
    _pulse?._detach();
    super.dispose();
  }

  Widget _box(Color color) => Container(
    width: widget.width,
    height: widget.height,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(widget.radius)),
  );

  @override
  Widget build(BuildContext context) {
    final pulse = _pulse;
    final (dim, bright) = SkeletonBox._pulseColors(context.palette);
    if (pulse == null) return _box(dim);
    return AnimatedBuilder(
      animation: pulse._controller,
      builder: (context, _) =>
          _box(Color.lerp(dim, bright, pulse._controller.value)!),
    );
  }
}

/// Заглушка плитки — те же размеры, что у ProductTile: при загрузке ничего не прыгает.
class SkeletonTile extends StatelessWidget {
  const SkeletonTile({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AspectRatio(
            aspectRatio: 3 / 4,
            child: SkeletonBox(radius: Radii.tile),
          ),
          const SizedBox(height: 12),
          SkeletonBox(width: c.maxWidth * 0.8, height: 14),
          const SizedBox(height: Space.s),
          SkeletonBox(width: c.maxWidth * 0.45, height: 14),
        ],
      ),
    );
  }
}

// ── Товар ──

/// Нажатие чуть утапливает элемент (0.98) — отклик без лишней анимации.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.98 : 1,
        duration: const Duration(milliseconds: 120),
        child: widget.child,
      ),
    );
  }
}

/// Сердечко подписано на избранное (`of`) — и только оно перестраивается при тапе.
/// `glass: true` — круглая полупрозрачная кнопка поверх картинки.
class HeartButton extends StatelessWidget {
  const HeartButton({super.key, required this.productId, this.size = 22, this.glass = false});

  final String productId;
  final double size;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final liked = FavoritesScope.of(context).contains(productId);
    final icon = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
      child: Icon(
        liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
        key: ValueKey(liked),
        // На фото (glass) — белое сердце на тёмном круге в обеих темах.
        color: liked ? context.palette.accent : (glass ? const Color(0xFFFFFFFF) : context.palette.muted),
        size: size,
      ),
    );
    return RebuildHighlighter(
      label: '♥',
      child: CupertinoButton(
        padding: const EdgeInsets.all(6),
        minimumSize: Size.zero,
        onPressed: () => FavoritesScope.read(context).toggle(productId),
        child: glass
            // Без размытия: BackdropFilter на каждой плитке — дорогой слой, на вебе сетка тормозит.
            ? Container(
                width: size + 16,
                height: size + 16,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: Color(0x99212121), shape: BoxShape.circle),
                child: icon,
              )
            : icon,
      ),
    );
  }
}

/// Плитка товара. Сама — Stateless: ей нечего хранить.
class ProductTile extends StatelessWidget {
  const ProductTile({super.key, required this.product, this.hero = true});

  final Product product;

  /// Hero-тег `art-<id>` должен быть один на странице: во второй ленте с тем же товаром — `false`.
  final bool hero;

  /// Высота подписи под картинкой 3:4 — сетки и ленты считают высоту плитки как ширина·4/3 + это.
  static const captionHeight = 100.0;

  static double heightFor(double width) => width * 4 / 3 + captionHeight;

  Widget _image() {
    final image = ProductImage(product: product);
    if (!hero) return image;
    return Hero(tag: 'art-${product.id}', child: image);
  }

  @override
  Widget build(BuildContext context) {
    return RebuildHighlighter(
      label: 'tile',
      child: Pressable(
        // Объект — для мгновенного превью; id — для адреса (после F5 объекта нет).
        onTap: () => context.navigation.openProduct(product.id, preview: product),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(aspectRatio: 3 / 4, child: _imageWithBadges()),
            const SizedBox(height: 10),
            Text(
              product.title,
              style: context.text.body.copyWith(fontSize: 15, height: 1.3, fontWeight: FontWeight.w500),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: Space.xs),
            PriceLine(product: product),
            const SizedBox(height: Space.xs),
            _rating(context),
          ],
        ),
      ),
    );
  }

  /// Картинка, сердечко справа, скидка и «new» слева.
  Widget _imageWithBadges() {
    final discount = product.discount;
    return Stack(
      children: [
        Positioned.fill(child: _image()),
        Positioned(
          right: 2,
          top: 2,
          child: HeartButton(productId: product.id, size: 18, glass: true),
        ),
        Positioned(
          left: Space.s,
          top: Space.s + 2,
          child: Row(
            children: [
              if (discount != null) DiscountBadge(percent: discount),
              if (discount != null && product.isNew) const SizedBox(width: 6),
              if (product.isNew) const Pill('new'),
            ],
          ),
        ),
      ],
    );
  }

  /// «★ 4,8 · 120».
  Widget _rating(BuildContext context) {
    return Row(
      children: [
        Icon(CupertinoIcons.star_fill, size: 11, color: context.palette.muted),
        const SizedBox(width: Space.xs),
        Flexible(
          child: Text(
            '${product.ratingText} · ${product.reviewsCount}',
            style: context.text.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// Цена; при скидке рядом — старая, зачёркнутая.
class PriceLine extends StatelessWidget {
  const PriceLine({super.key, required this.product, this.style});

  final Product product;

  /// По умолчанию — `context.text.price`.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final old = product.oldPriceText;
    final priceStyle = style ?? context.text.price;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(
          child: Text(
            product.priceText,
            style: priceStyle,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.fade,
          ),
        ),
        if (old != null) ...[
          const SizedBox(width: Space.s),
          Flexible(
            child: Text(
              old,
              style: context.text.strike.copyWith(fontSize: (priceStyle.fontSize ?? 16) * 0.8),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.fade,
            ),
          ),
        ],
      ],
    );
  }
}

/// «Таблетка» — короткая подпись поверх картинки.
class Pill extends StatelessWidget {
  /// Подложка тёмная полупрозрачная и в светлой теме: «таблетка» лежит на фото.
  const Pill(this.text, {super.key, this.color = const Color(0xFFFFFFFF), this.background = const Color(0x8C212121)});

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(Radii.pill)),
      child: Text(
        text.toUpperCase(),
        style: context.text.label.copyWith(color: color, fontSize: 10.5, letterSpacing: 0.8, height: 1.2),
      ),
    );
  }
}

/// Плашка скидки «−20%» — залита акцентом: главный сигнал на плитке.
/// Текст тёмно-синий, а не белый: белый на голубом читается плохо (контраст ~2:1).
class DiscountBadge extends StatelessWidget {
  const DiscountBadge({super.key, required this.percent, this.large = false});

  final int percent;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: large ? 10 : 8, vertical: large ? 4 : 3),
      decoration: BoxDecoration(color: context.palette.accent, borderRadius: BorderRadius.circular(Radii.pill)),
      child: Text(
        '−$percent%',
        style: TextStyle(
          fontSize: large ? 15 : 12,
          height: 1.2,
          fontWeight: FontWeight.w800,
          color: context.palette.onAccent,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Звёзды рейтинга: целые, половинки, пустые.
class RatingStars extends StatelessWidget {
  const RatingStars({super.key, required this.rating, this.size = 14});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 5; i++)
          Icon(
            rating >= i + 0.75
                ? CupertinoIcons.star_fill
                : rating >= i + 0.25
                ? CupertinoIcons.star_lefthalf_fill
                : CupertinoIcons.star,
            size: size,
            color: context.palette.ink,
          ),
      ],
    );
  }
}

/// Сетка товаров — SliverGrid: плитки строятся лениво, по мере прокрутки.
class ProductSliverGrid extends StatelessWidget {
  const ProductSliverGrid({super.key, required this.products}) : skeletons = 0;

  /// Заглушки той же сетки — пока товары грузятся.
  const ProductSliverGrid.skeleton({super.key, this.skeletons = 6}) : products = const [];

  final List<Product> products;
  final int skeletons;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, c) {
        const spacing = Space.m;
        final columns = (c.crossAxisExtent / 220).floor().clamp(2, 5);
        final width = (c.crossAxisExtent - spacing * (columns - 1)) / columns;
        final delegate = SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: Space.l,
          crossAxisSpacing: spacing,
          // Высота = картинка 3:4 + подпись: не зависит от пропорций экрана.
          mainAxisExtent: ProductTile.heightFor(width),
        );
        if (skeletons > 0) {
          return SliverGrid.builder(
            gridDelegate: delegate,
            itemCount: skeletons,
            itemBuilder: (_, _) => const SkeletonTile(),
          );
        }
        return SliverGrid.builder(
          gridDelegate: delegate,
          itemCount: products.length,
          itemBuilder: (context, i) => ProductTile(product: products[i]),
        );
      },
    );
  }
}

/// Горизонтальная лента плиток во всю ширину экрана: новинки, «Похожие», «С этим носят».
///   • первая плитка — на линии контента, остальные уезжают до самого края экрана;
///   • видно ~2.3 плитки на телефоне и ~4.5 на широком — следующая «выглядывает»;
///   • мышью можно тянуть, на широком экране — ещё и стрелки.
class ProductRail extends StatefulWidget {
  const ProductRail({super.key, required this.products, this.hero = true}) : skeleton = false;

  const ProductRail.skeleton({super.key}) : products = const [], hero = false, skeleton = true;

  final List<Product> products;
  final bool hero;
  final bool skeleton;

  /// Сколько плиток видно на экране такой ширины.
  static double visibleTiles(double width) => width < 600 ? 2.3 : (width < 1000 ? 3.5 : 4.5);

  static double tileWidth(double width) {
    final visible = visibleTiles(width);
    final gaps = Space.m * visible.floor();
    return (width - contentGutter(width) - gaps) / visible;
  }

  @override
  State<ProductRail> createState() => _ProductRailState();
}

class _ProductRailState extends State<ProductRail> {
  // keepScrollOffset: false — ленты не пишут offset в PageStorage: ключ у них общий с прокруткой
  // страницы, и без этого лента «вспоминала» бы чужую позицию.
  final _controller = ScrollController(keepScrollOffset: false);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scrollBy(double delta) {
    if (_controller.positions.isEmpty) return;
    final position = _controller.positions.last;
    final target = (position.pixels + delta).clamp(position.minScrollExtent, position.maxScrollExtent);
    position.animateTo(target, duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic);
  }

  /// Сколько плиток-скелетонов показать, пока лента грузится.
  static const _skeletonCount = 5;

  /// Стрелка листает на эту долю ширины ленты.
  static const _arrowScrollShare = 0.7;

  /// Половина размера круглой стрелки: её центр — на краю контента.
  static const _arrowHalfSize = 20.0;

  /// Стрелки — только на широком экране (мышь без тачпада).
  static const _arrowsMinWidth = wideLayoutBreakpoint - 220;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final tileWidth = ProductRail.tileWidth(width);
        final rail = SizedBox(
          height: ProductTile.heightFor(tileWidth),
          child: _buildList(gutter: contentGutter(width), tileWidth: tileWidth),
        );
        // Stack есть всегда: если форма дерева меняется, ListView пересоздаётся и делит контроллер.
        final showArrows = width >= _arrowsMinWidth && !widget.skeleton;
        return Stack(
          children: [
            rail,
            if (showArrows) ..._buildArrows(width: width, tileWidth: tileWidth),
          ],
        );
      },
    );
  }

  Widget _buildList({required double gutter, required double tileWidth}) {
    final isSkeleton = widget.skeleton;
    return HorizontalScroll(
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: EdgeInsets.symmetric(horizontal: gutter),
        physics: isSkeleton
            ? const NeverScrollableScrollPhysics()
            : const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        itemCount: isSkeleton ? _skeletonCount : widget.products.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.m),
        itemBuilder: (_, index) => SizedBox(
          width: tileWidth,
          child: isSkeleton
              ? const SkeletonTile()
              : ProductTile(product: widget.products[index], hero: widget.hero),
        ),
      ),
    );
  }

  /// Две стрелки по краям картинок, по центру высоты картинки (3:4).
  List<Widget> _buildArrows({required double width, required double tileWidth}) {
    final gutter = contentGutter(width);
    final top = tileWidth * 4 / 3 / 2 - _arrowHalfSize;
    final step = width * _arrowScrollShare;
    return [
      Positioned(
        left: gutter - _arrowHalfSize,
        top: top,
        child: _RailArrow(controller: _controller, forward: false, onTap: () => _scrollBy(-step)),
      ),
      Positioned(
        right: gutter - _arrowHalfSize,
        top: top,
        child: _RailArrow(controller: _controller, forward: true, onTap: () => _scrollBy(step)),
      ),
    ];
  }
}

/// Круглая стрелка ленты. Прячется, когда листать в эту сторону некуда.
class _RailArrow extends StatelessWidget {
  const _RailArrow({required this.controller, required this.forward, required this.onTap});

  final ScrollController controller;
  final bool forward;
  final VoidCallback onTap;

  bool get _canScroll {
    // positions, а не position: при перестройке ленты старый и новый ListView на миг делят контроллер.
    final positions = controller.positions;
    if (positions.isEmpty || !positions.last.hasContentDimensions) return forward;
    final position = positions.last;
    if (forward) return position.pixels < position.maxScrollExtent - 1;
    return position.pixels > position.minScrollExtent + 1;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => AnimatedOpacity(
        opacity: _canScroll ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: IgnorePointer(
          ignoring: !_canScroll,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(40, 40),
            onPressed: onTap,
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.palette.glass,
                shape: BoxShape.circle,
                border: Border.all(color: context.palette.line, width: 0.5),
              ),
              child: Icon(
                forward ? CupertinoIcons.chevron_right : CupertinoIcons.chevron_left,
                size: 18,
                color: context.palette.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Горизонтальную прокрутку можно тянуть и мышью: на вебе Flutter по умолчанию это выключает.
class HorizontalScroll extends StatelessWidget {
  const HorizontalScroll({super.key, required this.child});

  final Widget child;

  static const _dragDevices = {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(dragDevices: _dragDevices, scrollbars: false),
      child: child,
    );
  }
}

/// Заголовок секции: название + «Все →».
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.onAll, this.label});

  final String title;
  final String? label;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.xl, bottom: Space.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null) ...[SectionLabel(label!), const SizedBox(height: 6)],
                Text(title, style: context.text.lead.copyWith(fontSize: 22, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          if (onAll != null)
            CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 32),
              onPressed: onAll,
              child: Text('Все →', style: context.text.muted.copyWith(color: context.palette.accent)),
            ),
        ],
      ),
    );
  }
}

/// Заголовок блока: моно-метка + линия, как на слайдах.
class BlockHeader extends StatelessWidget {
  const BlockHeader(this.label, {super.key, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.l, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SectionLabel(label),
              const SizedBox(width: 12),
              Expanded(
                child: Align(alignment: Alignment.centerRight, child: trailing ?? const SizedBox.shrink()),
              ),
            ],
          ),
          const SizedBox(height: Space.s),
          const ThinDivider(),
        ],
      ),
    );
  }
}

// ── Шелл ──

/// Шелл с вкладками.
///   • мобилка: таб-бар снизу, под размытием — контент прокручивается под ним;
///   • веб и планшет (ширина ≥ 760): панель слева — на широком экране таб-бар неудобен.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.current, required this.onSelect, required this.child});

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  // Узкий ↔ широкий экран меняет родителя вкладок (Stack ↔ Row). GlobalKey переносит поддерево
  // целиком: Navigator'ы вкладок, их стопки и прокрутка не пересоздаются.
  final _contentKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final content = KeyedSubtree(key: _contentKey, child: widget.child);
    if (isWide(context)) {
      return _SideRailLayout(current: widget.current, onSelect: widget.onSelect, child: content);
    }
    return _TabBarLayout(current: widget.current, onSelect: widget.onSelect, child: content);
  }
}

/// Иконка вкладки. Сама подписана на избранное (счётчик у «Избранного») — шелл из-за ♥ не перестраивается.
class _TabIcon extends StatelessWidget {
  const _TabIcon(this.tab, {this.isActive = false});

  final AppTab tab;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(isActive ? tab.activeIcon : tab.icon);
    if (tab != AppTab.favorites) return icon;
    final favoritesCount = FavoritesScope.of(context).ids.length;
    if (favoritesCount == 0) return icon;
    return _Badge(count: favoritesCount, child: icon);
  }
}

/// Широкий экран: панель вкладок слева, контент справа.
class _SideRailLayout extends StatelessWidget {
  const _SideRailLayout({required this.current, required this.onSelect, required this.child});

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final Widget child;

  static const _railWidth = 220.0;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: Row(
        children: [
          SafeArea(
            right: false,
            child: SizedBox(
              width: _railWidth,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.m, Space.xl, Space.m, Space.l),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _RailLogo(),
                    const SizedBox(height: Space.xl),
                    for (final tab in AppTab.values)
                      _RailItem(
                        active: tab == current,
                        icon: _TabIcon(tab, isActive: tab == current),
                        title: tab.title,
                        onTap: () => onSelect(tab),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const ThinDivider(isVertical: true),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// «MyShop» и метка сезона над вкладками панели.
class _RailLogo extends StatelessWidget {
  const _RailLogo();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('MyShop', style: context.text.headline.copyWith(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const SectionLabel('зима 26'),
        ],
      ),
    );
  }
}

/// Мобилка: таб-бар снизу под размытием, контент прокручивается под ним.
class _TabBarLayout extends StatelessWidget {
  const _TabBarLayout({required this.current, required this.onSelect, required this.child});

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final Widget child;

  static const _tabBarHeight = 50.0;

  @override
  Widget build(BuildContext context) {
    // Контент уходит под таб-бар: добавляем его высоту в нижний отступ MediaQuery.
    final media = MediaQuery.of(context);
    final padding = media.padding.copyWith(bottom: media.padding.bottom + _tabBarHeight);
    return CupertinoPageScaffold(
      child: Stack(
        children: [
          MediaQuery(data: media.copyWith(padding: padding), child: child),
          Positioned(left: 0, right: 0, bottom: 0, child: _tabBar(context)),
        ],
      ),
    );
  }

  Widget _tabBar(BuildContext context) {
    return CupertinoTabBar(
      currentIndex: current.index,
      onTap: (index) => onSelect(AppTab.values[index]),
      height: _tabBarHeight,
      backgroundColor: context.palette.glass,
      activeColor: context.palette.accent,
      inactiveColor: context.palette.muted,
      border: Border(top: BorderSide(color: context.palette.line, width: 0.5)),
      items: [
        for (final tab in AppTab.values)
          BottomNavigationBarItem(
            icon: _TabIcon(tab),
            activeIcon: _TabIcon(tab, isActive: true),
            label: tab.title,
          ),
      ],
    );
  }
}

/// Пункт боковой панели: иконка и подпись, активный — акцентом.
class _RailItem extends StatelessWidget {
  const _RailItem({required this.active, required this.icon, required this.title, required this.onTap});

  final bool active;
  final Widget icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xs),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: active ? context.palette.accent.withValues(alpha: 0.12) : const Color(0x00000000),
            borderRadius: BorderRadius.circular(10),
          ),
          child: IconTheme(
            data: IconThemeData(color: active ? context.palette.accent : context.palette.muted, size: 22),
            child: Row(
              children: [
                icon,
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: context.text.body.copyWith(
                      color: active ? context.palette.ink : context.palette.muted,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          right: -8,
          top: -4,
          child: Container(
            constraints: const BoxConstraints(minWidth: 16),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: context.palette.accent,
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.palette.bg),
            ),
          ),
        ),
      ],
    );
  }
}
