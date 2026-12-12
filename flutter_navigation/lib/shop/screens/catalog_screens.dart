// Каталог и раздел.
//   • раздел: категория — из пути, сортировка — из query; сменить сортировку = сменить адрес;
//   • товары — SliverGrid под закреплённой панелью сортировки, потянуть вниз — обновить;
//   • карточка товара — в product_screen.dart (экспортируется отсюда для роутеров).
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../core/async/future_loader.dart';
import '../../core/theme.dart';
import '../model/product.dart';
import '../navigation.dart';
import '../app_scope.dart';
import '../widgets/common.dart';
import 'home_screen.dart';

export 'product_screen.dart';

/// Каталог: карточки разделов.
class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ShopPage(
      title: 'Каталог',
      scrollStorageKey: 'catalog',
      slivers: [
        ContentBox(
          child: Padding(
            padding: const EdgeInsets.only(bottom: Space.m),
            child: Text('Шесть разделов — зима 26', style: context.text.muted),
          ),
        ),
        ContentWidth(
          sliver: SliverLayoutBuilder(
            builder: (context, c) {
              final columns = c.crossAxisExtent >= 700 ? 3 : 2;
              final width = (c.crossAxisExtent - Space.m * (columns - 1)) / columns;
              return SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: Space.m,
                  crossAxisSpacing: Space.m,
                  mainAxisExtent: width * 5 / 4,
                ),
                itemCount: Category.values.length,
                itemBuilder: (context, i) => CategoryCard(category: Category.values[i]),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Карточка раздела: картинка-образец, снизу — название и подпись поверх затемнения.
class CategoryCard extends StatelessWidget {
  const CategoryCard({super.key, required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => context.navigation.openCategory(category),
      child: Stack(
        children: [
          Positioned.fill(
            child: ProductImage(product: categorySample(context, category), radius: Radii.card),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Radii.card),
                gradient: const LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00212121), Color(0xCC212121)],
                ),
              ),
            ),
          ),
          Positioned(
            left: Space.m,
            right: Space.m,
            bottom: Space.m,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Текст лежит на затемнённом фото — белый в обеих темах.
                Text(
                  category.title,
                  style: context.text.lead.copyWith(color: const Color(0xFFFFFFFF)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Space.xs),
                Text('/${category.slug}', style: context.text.label.copyWith(color: const Color(0xCCFFFFFF))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Раздел каталога. Параметры приходят из адреса: категория — из пути, сортировка — из query.
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, required this.category, required this.sort});

  final Category category;
  final Sort sort;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  // Потянули вниз — номер растёт, FutureLoader видит новый reloadKey и грузит заново.
  int _refreshes = 0;

  // «Со скидкой» — фильтр на месте: локальное состояние, в адрес не попадает.
  bool _onlySale = false;

  Future<void> _refresh() async {
    final repository = AppScope.repositoryOf(context)..clearCache();
    setState(() => _refreshes++);
    await Future<void>.delayed(repository.latency);
  }

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.repositoryOf(context);
    final category = widget.category;
    final sort = widget.sort;
    return ShopPage(
      title: category.title,
      // Ключ без sort: сменили сортировку на месте — прокрутка та же страница, тот же offset.
      scrollStorageKey: 'category-${category.slug}',
      pinned: PinnedHeaderSliver(
        child: SortBar(category: category, sort: sort),
      ),
      onRefresh: _refresh,
      slivers: [
        ContentBox(
          child: Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: Text(category.blurb, style: context.text.muted),
          ),
        ),
        ContentWidth(
          sliver: FutureLoader<List<Product>>(
            // reloadKey: сменилась сортировка — новый запрос, ответ старого выбросим.
            reloadKey: (sort, _refreshes),
            loadData: () => repository.products(category: category, sort: sort),
            builder: (context, state, retry) => SliverLoadView(
              state: state,
              retry: retry,
              loading: const SliverPadding(
                padding: EdgeInsets.only(top: Space.l + 20),
                sliver: ProductSliverGrid.skeleton(),
              ),
              data: (items) => _CategoryProducts(
                products: items,
                isOnlySale: _onlySale,
                onToggleSale: () => setState(() => _onlySale = !_onlySale),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Товары раздела: счётчик + фильтр «Со скидкой» + сетка (или пустое состояние).
class _CategoryProducts extends StatelessWidget {
  const _CategoryProducts({
    required this.products,
    required this.isOnlySale,
    required this.onToggleSale,
  });

  final List<Product> products;
  final bool isOnlySale;
  final VoidCallback onToggleSale;

  @override
  Widget build(BuildContext context) {
    final shown = isOnlySale ? products.where((product) => product.discount != null).toList() : products;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.m),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${shown.length} ${pluralRu(shown.length, 'товар', 'товара', 'товаров')}',
                    style: context.text.caption,
                  ),
                ),
                SaleFilterChip(selected: isOnlySale, onTap: onToggleSale),
              ],
            ),
          ),
        ),
        if (shown.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              icon: CupertinoIcons.tag,
              title: 'Скидок здесь нет',
              subtitle: 'Загляните в «Верхнюю одежду», «Платья» или «Футболки и худи».',
            ),
          )
        else
          ProductSliverGrid(products: shown),
      ],
    );
  }
}

/// Переключатель «Со скидкой»: включён — залит акцентом.
class SaleFilterChip extends StatelessWidget {
  const SaleFilterChip({super.key, required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      onPressed: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? context.palette.accent : context.palette.raised,
          border: Border.all(color: selected ? context.palette.accent : context.palette.line, width: 0.5),
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(
          'Со скидкой',
          style: context.text.caption.copyWith(
            color: selected ? context.palette.onAccent : context.palette.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Панель сортировки — прилипает под навбаром. Справа — адрес, который она меняет.
class SortBar extends StatelessWidget {
  const SortBar({super.key, required this.category, required this.sort});

  final Category category;
  final Sort sort;

  @override
  Widget build(BuildContext context) {
    return GlassBar(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth + Space.m * 2),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 10),
            child: Row(
              children: [
                CupertinoSlidingSegmentedControl<Sort>(
                  groupValue: sort,
                  thumbColor: context.palette.line,
                  backgroundColor: context.palette.raised,
                  // Меняем не состояние экрана, а адрес: ?sort=price. Экран перестроится из адреса.
                  onValueChanged: (value) {
                    if (value != null) context.navigation.changeSort(category, value);
                  },
                  children: {
                    for (final s in Sort.values)
                      s: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Text(
                          s.title,
                          style: context.text.caption.copyWith(color: context.palette.ink, fontWeight: FontWeight.w500),
                        ),
                      ),
                  },
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Text(
                    '/catalog/${category.slug}?sort=${sort.query}',
                    style: context.text.label,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
