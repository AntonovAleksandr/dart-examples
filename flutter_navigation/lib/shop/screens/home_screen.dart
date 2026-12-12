// Главная.
//   • шапка с логотипом прилипает сверху, под ней — поиск (фильтрует каталог на месте);
//   • баннер скидки: отсчёт — Stream, тикает раз в секунду;
//   • новинки и популярное — Future через FutureLoader; потянуть вниз — загрузить заново.
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../core/async/future_loader.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../model/product.dart';
import '../navigation.dart';
import '../app_scope.dart';
import '../state/favorites_scope.dart';
import '../widgets/common.dart';

/// Главная: поиск, баннер скидки, ленты и популярное.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';

  // Потянули вниз — номер растёт, FutureLoader'ы видят новый reloadKey и грузят заново.
  int _refreshes = 0;

  final _saleKey = GlobalKey();

  void _showSale() {
    final target = _saleKey.currentContext;
    if (target == null) return;
    // 0.15 — чуть ниже верха: сверху прилипли шапка и разделы.
    Scrollable.ensureVisible(
      target,
      alignment: 0.15,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final repository = AppScope.repositoryOf(context)..clearCache();
    setState(() => _refreshes++);
    await Future<void>.delayed(repository.latency);
  }

  @override
  Widget build(BuildContext context) {
    final isSearching = _query.trim().isNotEmpty;
    return ShopPage(
      title: 'MyShop',
      navBar: false,
      scrollStorageKey: 'home',
      pinned: PinnedHeaderSliver(child: HomeTopBar(onSearch: _searchFocus.requestFocus)),
      onRefresh: _refresh,
      slivers: [
        ContentBox(
          child: _SearchField(
            controller: _searchController,
            focusNode: _searchFocus,
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        if (!isSearching) ..._feedSlivers(context),
        _popularOrSearchResults(context, isSearching: isSearching),
      ],
    );
  }

  /// Лента витрины: баннер, разделы, скидки, новинки, заголовок «Популярное».
  List<Widget> _feedSlivers(BuildContext context) {
    final repository = AppScope.repositoryOf(context);
    return [
      ContentBox(
        child: Padding(
          padding: const EdgeInsets.only(top: Space.l),
          child: SaleBanner(onShowSale: _showSale),
        ),
      ),
      // Разделы прилипают под шапкой, пока листаем ленты и сетку.
      const PinnedHeaderSliver(child: CategoryChipsBar()),
      ContentBox(
        child: SectionHeader(
          'Скидки −20%',
          key: _saleKey,
          label: 'до конца недели',
          onAll: () => context.navigation.openCategory(Category.outerwear),
        ),
      ),
      // Без Hero: эти же товары есть в новинках и популярном, а тег на странице должен быть один.
      _RailLoader(reloadKey: _refreshes, loadData: repository.onSale, hasHero: false),
      ContentBox(
        child: SectionHeader(
          'Новинки',
          label: 'зима 26',
          onAll: () => context.navigation.openCategory(Category.outerwear, sort: Sort.fresh),
        ),
      ),
      // Свой FutureBuilder: Future создаётся один раз, в initState FutureLoader'а.
      _RailLoader(reloadKey: _refreshes, loadData: repository.fresh),
      ContentBox(
        child: SectionHeader('Популярное', onAll: () => context.navigation.openTab(AppTab.catalog)),
      ),
    ];
  }

  /// Сетка популярного; во время поиска — результаты поиска по тем же товарам.
  Widget _popularOrSearchResults(BuildContext context, {required bool isSearching}) {
    final repository = AppScope.repositoryOf(context);
    return ContentWidth(
      sliver: FutureLoader<List<Product>>(
        reloadKey: _refreshes,
        loadData: () => repository.products(sort: Sort.popular),
        builder: (context, state, retry) => SliverLoadView(
          state: state,
          retry: retry,
          loading: const ProductSliverGrid.skeleton(skeletons: _skeletonCount),
          data: (items) {
            if (isSearching) return SearchResults(products: _search(items, _query));
            return ProductSliverGrid(products: _popular(items));
          },
        ),
      ),
    );
  }

  static const _popularCount = 6;
  static const _skeletonCount = 4;

  // Новинки уже в ленте выше: две плитки с одним Hero-тегом на одной странице нельзя.
  static List<Product> _popular(List<Product> items) =>
      items.where((product) => !product.isNew).take(_popularCount).toList();

  /// Ищем по названию и разделу, без учёта регистра.
  static List<Product> _search(List<Product> items, String query) {
    final needle = query.trim().toLowerCase();
    bool matches(Product product) =>
        product.title.toLowerCase().contains(needle) ||
        product.category.title.toLowerCase().contains(needle);
    return items.where(matches).toList();
  }
}

/// Поле поиска: фильтрует товары на этой же странице.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.focusNode, required this.onChanged});

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: CupertinoSearchTextField(
        controller: controller,
        focusNode: focusNode,
        placeholder: 'Поиск: худи, платье, кеды…',
        style: context.text.body,
        backgroundColor: context.palette.raised,
        borderRadius: BorderRadius.circular(Radii.tile),
        padding: const EdgeInsetsDirectional.fromSTEB(Space.s, 12, Space.s, 12),
        onChanged: onChanged,
      ),
    );
  }
}

/// Горизонтальная лента товаров, загружаемая через FutureLoader: скелетон → лента или ошибка.
class _RailLoader extends StatelessWidget {
  const _RailLoader({required this.reloadKey, required this.loadData, this.hasHero = true});

  final Object reloadKey;
  final Future<List<Product>> Function() loadData;
  final bool hasHero;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: FutureLoader<List<Product>>(
        reloadKey: reloadKey,
        loadData: loadData,
        builder: (context, state, retry) => LoadView(
          state: state,
          retry: retry,
          loading: const ProductRail.skeleton(),
          data: (items) => ProductRail(products: items, hero: hasHero),
        ),
      ),
    );
  }
}

/// Шапка главной: логотип, поиск, избранное. Прилипает сверху, фон — под размытием.
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({super.key, required this.onSearch});

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return GlassBar(
      child: Padding(
        padding: EdgeInsets.fromLTRB(Space.m, top + 10, Space.s, 10),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxContentWidth),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('MyShop', style: context.text.headline.copyWith(fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(width: Space.s),
                const Expanded(
                  child: Align(alignment: Alignment.centerLeft, child: SectionLabel('зима 26')),
                ),
                _BarIcon(icon: CupertinoIcons.search, onTap: onSearch),
                const _FavoritesIcon(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Иконка-кнопка шапки; `badge > 0` — точка-индикатор.
class _BarIcon extends StatelessWidget {
  const _BarIcon({required this.icon, required this.onTap, this.badge = 0});

  final IconData icon;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.all(Space.s),
      minimumSize: const Size(44, 44),
      onPressed: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon, color: context.palette.ink, size: 24),
          if (badge > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: context.palette.accent, shape: BoxShape.circle),
              ),
            ),
        ],
      ),
    );
  }
}

/// Сердечко в шапке — подписано на избранное: точка-индикатор, если что-то отложено.
class _FavoritesIcon extends StatelessWidget {
  const _FavoritesIcon();

  @override
  Widget build(BuildContext context) {
    final count = FavoritesScope.of(context).ids.length;
    return _BarIcon(
      icon: CupertinoIcons.heart,
      badge: count,
      onTap: () => context.navigation.openTab(AppTab.favorites),
    );
  }
}

/// Баннер скидки. Stream в интерфейсе: отсчёт тикает раз в секунду.
class SaleBanner extends StatefulWidget {
  const SaleBanner({super.key, required this.onShowSale});

  /// «Смотреть» — к ленте скидок на этой же странице: новых маршрутов не нужно.
  final VoidCallback onShowSale;

  @override
  State<SaleBanner> createState() => _SaleBannerState();
}

class _SaleBannerState extends State<SaleBanner> {
  static const _saleDuration = Duration(minutes: 5);

  /// Доля ширины баннера под картинку и её предел на широком экране.
  static const _imageShare = 0.34;
  static const _maxImageWidth = 260.0;

  // Время конца фиксируем один раз — иначе каждая перестройка сдвигала бы отсчёт.
  final _endsAt = DateTime.now().add(_saleDuration);

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: context.palette.line, width: 0.5),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [context.palette.accentTint, context.palette.raised],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final imageWidth = (constraints.maxWidth * _imageShare).clamp(0.0, _maxImageWidth);
          return Stack(
            children: [
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: imageWidth,
                child: ProductImage(product: categorySample(context, Category.outerwear), radius: 0),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(Space.l, Space.l, imageWidth + Space.m, Space.l),
                child: _SaleText(endsAt: _endsAt, onShowSale: widget.onShowSale),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Текст баннера: заголовок, отсчёт, подпись, кнопка «Смотреть».
class _SaleText extends StatelessWidget {
  const _SaleText({required this.endsAt, required this.onShowSale});

  final DateTime endsAt;
  final VoidCallback onShowSale;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'До конца скидки −20%',
          style: context.text.body.copyWith(color: context.palette.accent, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: Space.s),
        _Countdown(endsAt: endsAt),
        const SizedBox(height: Space.s),
        Text('Пальто, худи и платья — скидка −20%', style: context.text.muted),
        const SizedBox(height: Space.m),
        CupertinoButton.filled(
          sizeStyle: CupertinoButtonSize.medium,
          borderRadius: BorderRadius.circular(Radii.pill),
          padding: const EdgeInsets.symmetric(horizontal: Space.l),
          onPressed: onShowSale,
          child: const Text('Смотреть', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

/// Отсчёт «мм:сс» — Stream из репозитория, тикает раз в секунду.
class _Countdown extends StatelessWidget {
  const _Countdown({required this.endsAt});

  final DateTime endsAt;

  static TextStyle _style(BuildContext context) => context.text.title.copyWith(
        fontSize: 56,
        height: 1,
        letterSpacing: -1.5,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static String _format(Duration left) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${twoDigits(left.inMinutes)}:${twoDigits(left.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.repositoryOf(context);
    return StreamValueBuilder<Duration>(
      stream: () => repository.saleCountdown(endsAt),
      builder: (context, left) => Text(left == null ? '--:--' : _format(left), style: _style(context)),
    );
  }
}

/// Разделы «таблетками» во всю ширину экрана: первая — на линии контента, остальные уезжают за край.
class CategoryChipsBar extends StatelessWidget {
  const CategoryChipsBar({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassBar(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: SizedBox(
          height: 36,
          child: LayoutBuilder(
            builder: (context, constraints) => HorizontalScroll(
              child: ListView.separated(
                key: const PageStorageKey<String>('category-chips'),
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                padding: EdgeInsets.symmetric(horizontal: contentGutter(constraints.maxWidth)),
                itemCount: Category.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: Space.s),
                itemBuilder: (context, i) => CategoryChip(category: Category.values[i]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «Таблетка» раздела: тап — открыть раздел.
class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: () => context.navigation.openCategory(category),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.m),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.palette.raised,
          border: Border.all(color: context.palette.line, width: 0.5),
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(category.title, style: context.text.body.copyWith(fontSize: 15)),
      ),
    );
  }
}

/// Результаты поиска: сетка или пустое состояние.
class SearchResults extends StatelessWidget {
  const SearchResults({super.key, required this.products});

  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return const SliverToBoxAdapter(
        child: EmptyState(
          icon: CupertinoIcons.search,
          title: 'Ничего не нашли',
          subtitle: 'Попробуйте «худи», «платье» или «кеды»',
        ),
      );
    }
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: Space.l, bottom: Space.m),
            child: Text(
              'Нашлось ${products.length} ${pluralRu(products.length, 'товар', 'товара', 'товаров')}',
              style: context.text.caption,
            ),
          ),
        ),
        ProductSliverGrid(products: products),
      ],
    );
  }
}

const _sampleId = {
  Category.tops: '3',
  Category.dresses: '5',
  Category.pants: '8',
  Category.outerwear: '11',
  Category.shoes: '14',
  Category.accessories: '18',
};

/// Картинка-образец раздела — для каталога и баннера.
Product categorySample(BuildContext context, Category c) =>
    AppScope.repositoryOf(context).cached(_sampleId[c]!)!;
