// Обёртки @RoutePage над общими экранами — сами экраны про auto_route не знают.
//   • из каждой обёртки генератор делает PageRouteInfo: CategoryPage → CategoryRoute(category:, sort:);
//   • @PathParam — кусок пути (/catalog/:category), @QueryParam — ?sort=price;
//   • параметры приходят строками: проверить и разобрать — забота обёртки.
import 'package:auto_route/auto_route.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../shop/model/product.dart';
import '../../shop/navigation.dart';
import '../../shop/screens/account_screens.dart';
import '../../shop/screens/catalog_screens.dart';
import '../../shop/screens/home_screen.dart';
import '../../shop/widgets/common.dart';
import '../debug/navigation_debug_screen.dart';
import 'auto_route_app.dart';

/// Шелл: вкладки + у каждой своя стопка. Активную вкладку хранит TabsRouter.
@RoutePage()
class ShellPage extends StatelessWidget {
  const ShellPage({super.key});

  /// Порядок — как в AppTab.values: индекс вкладки = индекс маршрута.
  static final tabs = [homeTab(), catalogTab(), favoritesTab(), profileTab(), debugTab()];

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter.builder(
      routes: tabs,
      builder: (context, children, tabsRouter) => AppShell(
        current: AppTab.values[tabsRouter.activeIndex],
        onSelect: (tab) => _selectTab(tabsRouter, tab),
        child: IndexedStack(
          index: tabsRouter.activeIndex,
          children: [
            // Скрытые вкладки — без Hero: иначе одинаковые теги из разных вкладок конфликтуют при открытии логина.
            for (final (index, tabView) in children.indexed)
              HeroMode(enabled: index == tabsRouter.activeIndex, child: tabView),
          ],
        ),
      ),
    );
  }

  static void _selectTab(TabsRouter tabsRouter, AppTab tab) {
    final isRepeatedTap = tab.index == tabsRouter.activeIndex;
    if (isRepeatedTap) {
      tabsRouter.stackRouterOfIndex(tab.index)?.popUntilRoot(); // к началу стопки вкладки
    } else {
      tabsRouter.setActiveIndex(tab.index);
    }
  }
}

/// Главная.
@RoutePage()
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => const HomeScreen();
}

/// Каталог: список разделов.
@RoutePage()
class CatalogPage extends StatelessWidget {
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context) => const CatalogScreen();
}

/// Раздел: slug из пути, сортировка из query.
@RoutePage()
class CategoryPage extends StatelessWidget {
  const CategoryPage({
    super.key,
    @PathParam('category') required this.category,
    @QueryParam('sort') this.sort,
  });

  final String category;
  final String? sort;

  @override
  Widget build(BuildContext context) {
    // Мусорный slug в адресе — 404, а не падение.
    final parsedCategory = Category.fromSlug(category);
    if (parsedCategory == null) return NotFoundScreen(location: '/catalog/$category');
    return CategoryScreen(category: parsedCategory, sort: Sort.fromQuery(sort));
  }
}

/// Карточка товара.
@RoutePage()
class ProductPage extends StatelessWidget {
  const ProductPage({
    super.key,
    @PathParam('id') required this.id,
    @PathParam('category') this.category,
    this.preview,
  });

  final String id;

  /// Нужен только адресу во вкладке «Каталог»: /catalog/:category/product/:id.
  final String? category;

  /// Объект для мгновенного превью: не из пути, после F5 его нет — тогда грузим по id.
  final Product? preview;

  @override
  Widget build(BuildContext context) => ProductScreen(id: id, preview: preview);
}

/// Избранное.
@RoutePage()
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) => const FavoritesScreen();
}

/// Профиль.
@RoutePage()
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) => const ProfileScreen();
}

/// Заказы — за guard'ом.
@RoutePage()
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) => const OrdersScreen();
}

/// Вход: `from` — куда вернуться после.
@RoutePage()
class LoginPage extends StatelessWidget {
  const LoginPage({super.key, @QueryParam('from') this.from, this.onResult});

  final String? from;

  /// Передаёт guard: «вход выполнен — продолжай». В адрес не попадает.
  final ValueChanged<bool>? onResult;

  @override
  Widget build(BuildContext context) => LoginScreen(from: from);
}

/// Вкладка «Навигация» — инспектор.
@RoutePage()
class DebugPage extends StatelessWidget {
  const DebugPage({super.key});

  @override
  Widget build(BuildContext context) => const NavigationDebugScreen();
}

/// 404 для любого нераспознанного адреса.
@RoutePage()
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) => NotFoundScreen(location: context.routeData.match);
}
