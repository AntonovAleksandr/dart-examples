// Шаг 3. auto_route — таблица маршрутов, остальное генерирует пакет.
//   • таблица: путь → страница; адрес ⇄ стопка, «назад» браузера, диплинки — делает пакет;
//   • кодогенерация: @RoutePage → типизированный CategoryRoute(category:, sort:) — опечатку поймает компилятор;
//   • вкладки — AutoTabsRouter, у каждой своя стопка (EmptyShellRoute);
//   • guard — AutoRouteGuard на маршруте: один на всё приложение, места вызова о нём не знают;
//   • push — положить поверх текущей стопки; navigate — go: адрес → вся стопка.
// Сгенерированный auto_route_app.gr.dart лежит в репозитории; после правок: dart run build_runner build.
import 'package:auto_route/auto_route.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../shop/app_scope.dart';
import '../../shop/model/product.dart';
import '../../shop/navigation.dart';
import '../../shop/state/session.dart';
import '../debug/navigation_debug_node.dart';
import '../debug/navigation_log.dart';
import '../navigation_kind.dart';
import '../product_transition.dart';
import '../app_chrome.dart';
import 'pages.dart';

part 'auto_route_app.gr.dart';

// Вкладки — пустые оболочки: внутри только AutoRouter со своей стопкой.
const homeTab = EmptyShellRoute('HomeTab');
const catalogTab = EmptyShellRoute('CatalogTab');
const favoritesTab = EmptyShellRoute('FavoritesTab');
const profileTab = EmptyShellRoute('ProfileTab');
const debugTab = EmptyShellRoute('DebugTab');

/// Таблица маршрутов: путь → страница. По ней генератор пишет auto_route_app.gr.dart.
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  AppRouter(this.session, this.log);

  final Session session;
  final NavigationLog log;

  @override
  RouteType get defaultRouteType => const RouteType.cupertino();

  @override
  List<AutoRoute> get routes => [
        AutoRoute(page: ShellRoute.page, path: '/', children: [
          // Главная — первой: '' совпадает с началом любого адреса, а активной станет последняя вкладка.
          AutoRoute(page: homeTab.page, path: '', children: [
            AutoRoute(page: HomeRoute.page, path: ''),
            _productRoute('product/:id'),
          ]),
          AutoRoute(page: catalogTab.page, path: 'catalog', children: [
            AutoRoute(page: CatalogRoute.page, path: ''),
            AutoRoute(page: CategoryRoute.page, path: ':category'),
            _productRoute(':category/product/:id'),
          ]),
          AutoRoute(page: favoritesTab.page, path: 'favorites', children: [
            AutoRoute(page: FavoritesRoute.page, path: ''),
            _productRoute('product/:id'),
          ]),
          AutoRoute(page: profileTab.page, path: 'profile', children: [
            AutoRoute(page: ProfileRoute.page, path: ''),
            AutoRoute(page: OrdersRoute.page, path: 'orders', guards: [AuthGuard(session, log)]),
          ]),
          AutoRoute(page: debugTab.page, path: 'debug', children: [
            AutoRoute(page: DebugRoute.page, path: ''),
            _productRoute('product/:id'),
          ]),
        ]),
        // Логин — в корневой стопке: на весь экран поверх шелла с вкладками.
        CupertinoRoute(page: LoginRoute.page, path: '/profile/login', fullscreenDialog: true),
        AutoRoute(page: NotFoundRoute.page, path: '*'),
      ];

  /// Товар — CustomRoute со своим переходом (см. product_transition.dart).
  static CustomRoute<void> _productRoute(String path) => CustomRoute(
        page: ProductRoute.page,
        path: path,
        transitionsBuilder: fadeScaleTransition,
        duration: productTransitionDuration,
        reverseDuration: productTransitionDuration,
      );
}

/// Guard: без входа — логин поверх, переход ждёт. Вошли — тот же переход продолжается.
class AuthGuard extends AutoRouteGuard {
  AuthGuard(this.session, this.log);

  static const _ordersPath = '/profile/orders';

  final Session session;
  final NavigationLog log;

  @override
  void onNavigation(NavigationResolver resolver, StackRouter router) {
    if (session.isSignedIn) return resolver.next();
    log.note(
      NavigationEventType.redirect,
      from: _ordersPath,
      to: '/profile/login',
      detail: 'AuthGuard: нет входа',
    );
    // redirectUntil: логин живёт, пока resolver не решён; потом сам уходит из стопки и из истории.
    // Закрыли логин «Отменой» — resolver.next(false): заказы не откроются.
    resolver.redirectUntil(LoginRoute(from: _ordersPath, onResult: resolver.next));
  }
}

// Приложение ──

/// Приложение на auto_route.
class AutoRouteApp extends StatefulWidget {
  const AutoRouteApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<AutoRouteApp> createState() => _AutoRouteAppState();
}

class _AutoRouteAppState extends State<AutoRouteApp> {
  // Роутер — один на жизнь приложения: в build он пересоздавался бы со всей стопкой.
  late final _router = AppRouter(widget.dependencies.session, _log);
  late final _navigation = _AutoNavigation(_router, _log);
  late final NavigationRecorder _recorder;

  NavigationLog get _log => widget.dependencies.navigationLog;

  @override
  void initState() {
    super.initState();
    _recorder = NavigationRecorder(navigation: _navigation, log: _log);
  }

  @override
  void dispose() {
    _recorder.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: widget.dependencies,
      child: NavigationProvider(
        navigation: _navigation,
        child: CupertinoApp.router(
          title: 'MyShop · auto_route',
          debugShowCheckedModeBanner: false,
          // auto_route: Router восстанавливает адрес → стопка видимой вкладки, как по диплинку; выбор на карточке
          // возвращается (страницы восстанавливаемые), фоновые вкладки — нет. Проверено в state_restoration_test.
          restorationScopeId: 'app',
          builder: buildAppChrome, // тема и бейдж «где мы»
          routerConfig: _router.config(
            // includePrefixMatches: /catalog/dresses/product/5 → каталог + раздел + товар, а не один товар.
            includePrefixMatches: true,
            deepLinkBuilder: _onDeepLink,
          ),
        ),
      ),
    );
  }

  /// Адрес пришёл от платформы (старт, ввод в браузере) — отметить в журнале и пропустить как есть.
  DeepLink _onDeepLink(PlatformDeepLink deepLink) {
    _log.expect(NavigationEventType.url, replace: false);
    return deepLink;
  }
}

/// Действия экранов — вызовы роутера auto_route: navigate, push, maybePop.
class _AutoNavigation extends AppNavigation {
  const _AutoNavigation(this._router, this._log);

  final AppRouter _router;
  final NavigationLog _log;

  @override
  NavigationKind get kind => NavigationKind.autoRoute;

  /// navigationHistory сообщает о каждой смене адреса.
  @override
  Listenable get routeChanges => _router.navigationHistory;

  TabsRouter? get _tabsRouter => _router.innerRouterOf<TabsRouter>(ShellRoute.name);

  @override
  RouteSnapshot get currentRoute {
    final tabs = _tabsRouter;
    final tabStack = tabs?.stackRouterOfIndex(tabs.activeIndex);
    return RouteSnapshot(
      location: _router.currentUrl,
      stackDepth: (tabStack ?? _router).stack.length,
    );
  }

  @override
  Map<String, String> get currentScreenParams {
    final top = _router.topRoute;
    return {
      for (final MapEntry(:key, :value) in top.params.rawMap.entries) key: '$value',
      for (final MapEntry(:key, :value) in top.queryParams.rawMap.entries) key: '$value',
    };
  }

  @override
  List<NavigationDebugNode> get debugTree => [_routerNode('корневой StackRouter', _router, true)];

  /// Роутер и его страницы; у страницы со своим вложенным роутером — он же, рекурсивно.
  NavigationDebugNode _routerNode(String label, RoutingController router, bool isActive) {
    final pages = router.stack;
    return NavigationDebugNode(
      label,
      detail: router is TabsRouter ? 'активна вкладка ${router.activeIndex}' : 'стопка ${pages.length}',
      isActive: isActive,
      children: [
        for (final (index, page) in pages.indexed)
          _pageNode(page.routeData, router, isActive && _isVisible(router, index, pages.length)),
      ],
    );
  }

  /// Во вкладках видна активная, в стопке — верхняя страница.
  static bool _isVisible(RoutingController router, int index, int count) =>
      router is TabsRouter ? index == router.activeIndex : index == count - 1;

  NavigationDebugNode _pageNode(RouteData route, RoutingController parent, bool isActive) {
    final inner = parent.innerRouterOf<RoutingController>(route.name);
    return NavigationDebugNode(
      route.name,
      detail: describeParams({...route.params.rawMap, ...route.queryParams.rawMap}),
      isActive: isActive,
      children: [
        if (inner != null) _routerNode(inner is TabsRouter ? 'TabsRouter' : 'StackRouter', inner, isActive),
      ],
    );
  }

  @override
  bool get canOpenLocation => true;

  @override
  void openLocation(BuildContext context, String location) => _go(location);

  /// Переключить вкладку — её стопка сохраняется. Под 404 из диплинка шелла нет — собираем заново.
  @override
  void openTab(BuildContext context, AppTab tab) {
    _log.expect(NavigationEventType.tab);
    final tabs = _tabsRouter;
    if (tabs == null) {
      _router.replaceAll([ShellRoute(children: [ShellPage.tabs[tab.index]])]);
    } else {
      tabs.setActiveIndex(tab.index);
      _router.popUntilRouteWithName(ShellRoute.name); // снять 404 поверх шелла
    }
  }

  /// navigate (go): адрес целиком задаёт вкладку и стопку — с главной попадаем в «Каталог».
  @override
  void openCategory(BuildContext context, Category category, {Sort sort = Sort.popular}) {
    final query = _sortQuery(sort);
    _go('/catalog/${category.slug}${query == null ? '' : '?sort=$query'}');
  }

  /// navigate типизированным маршрутом: такая страница уже в стопке — auto_route обновит её на месте
  /// (тот же ключ страницы → без анимации push) и перепишет ?sort= в адресе.
  @override
  void changeSort(BuildContext context, Category category, Sort sort) {
    _log.expect(NavigationEventType.replace);
    context.router.navigate(CategoryRoute(category: category.slug, sort: _sortQuery(sort)));
  }

  /// push: товар — поверх стопки текущей вкладки. В каталоге адрес включает раздел — берём его у верхней страницы.
  @override
  void openProduct(BuildContext context, String id, {Product? preview}) {
    _log.expect(NavigationEventType.push);
    final category = context.router.topRoute.params.optString('category');
    // preview — параметр конструктора не из пути: передаётся в памяти, в адрес не попадает.
    context.router.push(ProductRoute(id: id, category: category, preview: preview));
  }

  /// Без context: экземпляр роутера — обычный объект, навигируем через него. Уведомление ведёт по адресу.
  @override
  void openProductFromOutside(String id) => _go('/product/$id');

  /// Проверки нет — guard на маршруте сам отправит на логин.
  @override
  void openOrders(BuildContext context) => _go('/profile/orders');

  @override
  void openLogin(BuildContext context, {String? from}) {
    _log.expect(NavigationEventType.push);
    context.router.push(LoginRoute(from: from ?? AppTab.profile.path));
  }

  @override
  void finishLogin(BuildContext context, {String? from}) {
    // Логин открыл guard — отдаём ему «да»: он уберёт логин и допустит к заказам.
    if (context.routeData.args case LoginRouteArgs(:final onResult?)) return onResult(true);
    // Логин открыт сам (кнопка, диплинк ?from=…): go туда, откуда пришли, — логина в том адресе нет, он снимется.
    if (from == null) {
      context.router.maybePop();
    } else {
      _go(from);
    }
  }

  @override
  void back(BuildContext context) {
    _log.expect(NavigationEventType.back);
    context.router.maybePop();
  }

  /// Сортировка по умолчанию в адрес не пишем.
  static String? _sortQuery(Sort sort) => sort == Sort.popular ? null : sort.query;

  /// go: путь → вся стопка (корень, вкладка, экраны вкладки). Что уже в стопке — остаётся, лишнее снимается.
  /// Не navigatePath: он ищет совпадение с верхнего роутера, и '/' во вкладке каталога совпал бы с ':category'.
  void _go(String path) {
    _log.expect(NavigationEventType.go);
    // `!`: маршрут '*' (404) совпадает с любым адресом.
    _router.navigateAll(_router.matcher.match(path, includePrefixMatches: true)!);
  }
}
