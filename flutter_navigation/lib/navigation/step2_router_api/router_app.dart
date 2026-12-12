// Шаг 2. Navigator 2.0 (Router API) — декларативно: стопка экранов = f(состояние).
//   • AppLocation — неизменяемое описание «где мы»; его же пишем в адрес и читаем из адреса;
//   • RouteInformationParser: адрес ⇄ AppLocation;
//   • RouterDelegate: хранит состояние, на каждое изменение строит Navigator(pages: [...]);
//   • механизм go: адрес → вся стопка (`/catalog/dresses/product/5` = каталог + раздел + товар);
//     push: положить экран поверх текущей стопки — адрес допишется сам;
//   • guard — одно место: _showLocation; системная «назад» — popRoute;
//   • стопки всех вкладок — в RouteInformation.state (history.state): назад/вперёд браузера вернёт все вкладки;
//     history.state переживает назад/вперёд, не переживает новую вкладку;
//   • restorationScopeId: Router сам восстанавливает RouteInformation после смерти процесса.
// Цена: много кода руками. auto_route, octopus, yx_navigation делают это за нас.
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show SynchronousFuture;

import '../../shop/app_scope.dart';
import '../../shop/model/product.dart';
import '../../shop/navigation.dart';
import '../../shop/screens/account_screens.dart';
import '../../shop/screens/catalog_screens.dart';
import '../../shop/screens/home_screen.dart';
import '../../shop/widgets/common.dart';
import '../debug/navigation_debug_node.dart';
import '../debug/navigation_debug_screen.dart';
import '../debug/navigation_log.dart';
import '../navigation_kind.dart';
import '../product_transition.dart';
import '../app_chrome.dart';

// Состояние навигации ──

/// Описание экрана внутри вкладки (над её корнем) — из таких строится список pages.
sealed class PageConfig {
  const PageConfig();

  /// Ключ страницы. Одинаковый ключ — Navigator обновит страницу на месте, без анимации.
  /// Он же — restorationId страницы: по нему восстанавливается её состояние.
  String get key;

  /// Для history.state: только простые значения.
  Map<String, String> toJson();

  /// Обратно из history.state; незнакомое — null.
  static PageConfig? fromJson(Object? json) {
    if (json is! Map) return null;
    switch (json['page']) {
      case 'category':
        final category = Category.fromSlug(json['category'] as String?);
        if (category == null) return null;
        return CategoryPageConfig(category, Sort.fromQuery(json['sort'] as String?));
      case 'product':
        final id = json['id'];
        return id is String ? ProductPageConfig(id) : null;
      case 'orders':
        return const OrdersPageConfig();
      default:
        return null;
    }
  }
}

/// Раздел каталога с сортировкой.
final class CategoryPageConfig extends PageConfig {
  const CategoryPageConfig(this.category, this.sort);

  final Category category;
  final Sort sort;

  @override
  String get key => 'category-${category.slug}';

  @override
  Map<String, String> toJson() => {'page': 'category', 'category': category.slug, 'sort': sort.query};
}

/// Карточка товара.
final class ProductPageConfig extends PageConfig {
  const ProductPageConfig(this.id, {this.preview});

  final String id;

  /// Объект для мгновенного превью. Живёт только в памяти: в адрес не пишется, после F5 его нет.
  final Product? preview;

  @override
  String get key => 'product-$id';

  /// preview в history.state не пишем: объект не сериализуется.
  @override
  Map<String, String> toJson() => {'page': 'product', 'id': id};
}

/// Заказы — закрыты guard'ом.
final class OrdersPageConfig extends PageConfig {
  const OrdersPageConfig();

  @override
  String get key => 'orders';

  @override
  Map<String, String> toJson() => const {'page': 'orders'};
}

/// Где мы: вкладка, её стопка и что открыто поверх вкладок (логин, 404).
@immutable
class AppLocation {
  const AppLocation(
    this.tab, {
    this.stack = const [],
    this.loginFrom,
    this.unknownLocation,
    this.tabStacks,
  });

  /// Адрес не распознан — 404 поверх шелла.
  const AppLocation.notFound(String location) : this(AppTab.home, unknownLocation: location);

  final AppTab tab;
  final List<PageConfig> stack;

  /// Не null — поверх открыт логин; значение — куда вернуться.
  final String? loginFrom;

  /// Не null — адрес не распознан.
  final String? unknownLocation;

  /// Стопки всех вкладок — из history.state. null — пришёл голый адрес: он меняет только свою вкладку (go).
  final Map<AppTab, List<PageConfig>>? tabStacks;

  AppLocation withTabStacks(Map<AppTab, List<PageConfig>> stacks) => AppLocation(
        tab,
        stack: stack,
        loginFrom: loginFrom,
        unknownLocation: unknownLocation,
        tabStacks: stacks,
      );

  // Стопки вкладок ⇄ history.state ──

  /// `{'stacks': {'catalog': [{page: category, …}, {page: product, id: 5}], …}}`.
  Map<String, Object?>? tabStacksToJson() {
    final stacks = tabStacks;
    if (stacks == null) return null;
    return {
      'stacks': {
        for (final MapEntry(key: tab, value: pages) in stacks.entries)
          tab.name: [for (final page in pages) page.toJson()],
      },
    };
  }

  static Map<AppTab, List<PageConfig>>? tabStacksFromJson(Object? state) {
    if (state is! Map || state['stacks'] is! Map) return null;
    final json = state['stacks'] as Map;
    List<PageConfig> pagesOf(AppTab tab) {
      final pages = json[tab.name];
      if (pages is! List) return [];
      return [for (final page in pages) ?PageConfig.fromJson(page)];
    }

    return {for (final tab in AppTab.values) tab: pagesOf(tab)};
  }

  static const loginPath = '/profile/login';

  // Адрес → состояние ──

  static AppLocation parse(Uri uri) {
    final sort = Sort.fromQuery(uri.queryParameters['sort']);
    // Сопоставляем сегменты пути с образцами; `...final rest` — хвост с товарами.
    switch (uri.pathSegments) {
      case ['catalog']:
        return const AppLocation(AppTab.catalog);
      case ['catalog', final slug, ...final rest] when Category.fromSlug(slug) != null:
        final category = CategoryPageConfig(Category.fromSlug(slug)!, sort);
        return _tabWithProducts(uri, AppTab.catalog, [category], rest);
      case ['favorites', ...final rest]:
        return _tabWithProducts(uri, AppTab.favorites, const [], rest);
      case ['debug', ...final rest]:
        return _tabWithProducts(uri, AppTab.debug, const [], rest);
      case ['profile']:
        return const AppLocation(AppTab.profile);
      case ['profile', 'orders']:
        return const AppLocation(AppTab.profile, stack: [OrdersPageConfig()]);
      case ['profile', 'login']:
        final from = uri.queryParameters['from'] ?? AppTab.profile.path;
        return AppLocation(AppTab.profile, loginFrom: from);
      case ['catalog' || 'profile', ...]:
        return AppLocation.notFound(uri.toString());
      case final rest:
        return _tabWithProducts(uri, AppTab.home, const [], rest);
    }
  }

  /// Вкладка + её начало стопки + хвост `product/8/product/7` (товары, открытые один из другого).
  static AppLocation _tabWithProducts(
    Uri uri,
    AppTab tab,
    List<PageConfig> head,
    List<String> rest,
  ) {
    final products = _parseProducts(rest);
    if (products == null) return AppLocation.notFound(uri.toString());
    return AppLocation(tab, stack: [...head, ...products]);
  }

  /// `['product', '8', 'product', '7']` → два товара; что-то другое — null (404).
  static List<PageConfig>? _parseProducts(List<String> segments) {
    final pages = <PageConfig>[];
    for (var i = 0; i < segments.length; i += 2) {
      final hasId = i + 1 < segments.length;
      if (segments[i] != 'product' || !hasId) return null;
      pages.add(ProductPageConfig(segments[i + 1]));
    }
    return pages;
  }

  // Состояние → адрес ──

  Uri toUri() {
    if (unknownLocation != null) return Uri.parse(unknownLocation!);
    if (loginFrom != null) return Uri(path: loginPath, queryParameters: {'from': loginFrom});
    final path = StringBuffer(tab == AppTab.home ? '' : tab.path);
    String? sortQuery;
    for (final page in stack) {
      switch (page) {
        case CategoryPageConfig(:final category, :final sort):
          path.write('/${category.slug}');
          if (sort != Sort.popular) sortQuery = sort.query;
        case ProductPageConfig(:final id):
          path.write('/product/$id');
        case OrdersPageConfig():
          path.write('/orders');
      }
    }
    return Uri(
      path: path.isEmpty ? '/' : path.toString(),
      queryParameters: sortQuery == null ? null : {'sort': sortQuery},
    );
  }
}

// Адрес ⇄ состояние ──

/// Переводит адрес в AppLocation и обратно. Стопки всех вкладок — в RouteInformation.state.
/// history.state: переживает назад/вперёд, не переживает новую вкладку и ссылку
/// (и F5: при старте Flutter читает только адрес) — тогда работает обычный разбор адреса.
class AppRouteParser extends RouteInformationParser<AppLocation> {
  @override
  Future<AppLocation> parseRouteInformation(RouteInformation routeInformation) {
    final location = AppLocation.parse(routeInformation.uri);
    final stacks = AppLocation.tabStacksFromJson(routeInformation.state);
    return SynchronousFuture(stacks == null ? location : location.withTabStacks(stacks));
  }

  @override
  RouteInformation restoreRouteInformation(AppLocation configuration) =>
      RouteInformation(uri: configuration.toUri(), state: configuration.tabStacksToJson());
}

// Делегат: состояние + сборка Navigator ──

/// Хранит состояние навигации и строит из него стопки страниц.
class AppRouterDelegate extends RouterDelegate<AppLocation> with ChangeNotifier {
  AppRouterDelegate(this.dependencies) {
    // Вход или выход — перепроверить guard для текущего места.
    dependencies.session.addListener(_recheckGuard);
  }

  final AppDependencies dependencies;

  static const _loginPageKey = ValueKey('login');
  static const _notFoundPageKey = ValueKey('404');

  final _rootNavigatorKey = GlobalKey<NavigatorState>();
  final _tabNavigatorKeys = {for (final tab in AppTab.values) tab: GlobalKey<NavigatorState>()};

  // Hero во вложенном Navigator работает со своим контроллером. Создаём один раз, не в build.
  final _heroControllers = {
    for (final tab in AppTab.values) tab: CupertinoApp.createCupertinoHeroController(),
  };

  AppTab _currentTab = AppTab.home;
  final Map<AppTab, List<PageConfig>> _stacks = {for (final tab in AppTab.values) tab: []};
  String? _loginFrom;
  String? _unknownLocation;

  NavigationLog get _log => dependencies.navigationLog;

  @override
  AppLocation get currentConfiguration => AppLocation(
        _currentTab,
        stack: List.of(_stacks[_currentTab]!),
        loginFrom: _loginFrom,
        unknownLocation: _unknownLocation,
        tabStacks: {for (final MapEntry(:key, :value) in _stacks.entries) key: List.of(value)},
      );

  /// Стопки всех вкладок — для вкладки «Навигация».
  Map<AppTab, List<PageConfig>> get stacks => Map.unmodifiable(_stacks);

  /// Адрес пришёл извне: старт, диплинк, кнопка «назад» браузера, ручной ввод.
  @override
  Future<void> setNewRoutePath(AppLocation configuration) {
    _log.expect(NavigationEventType.url, replace: false);
    _showLocation(configuration);
    return SynchronousFuture(null);
  }

  void _recheckGuard() => _showLocation(currentConfiguration);

  /// Единственное место, где меняется «где мы» целиком. Здесь же guard.
  void _showLocation(AppLocation location) {
    if (_needsLogin(location)) {
      _redirectToLogin(location);
    } else {
      _restoreBackgroundTabs(location);
      _currentTab = location.tab;
      _stacks[location.tab] = List.of(location.stack);
      _loginFrom = location.loginFrom;
      _unknownLocation = location.unknownLocation;
    }
    notifyListeners();
  }

  /// Из history.state пришли стопки всех вкладок — возвращаем фоновые. Видимую задаёт адрес.
  void _restoreBackgroundTabs(AppLocation location) {
    final stacks = location.tabStacks;
    if (stacks == null) return;
    for (final MapEntry(key: tab, value: pages) in stacks.entries) {
      if (tab != location.tab) _stacks[tab] = List.of(pages);
    }
  }

  /// Guard: заказы — только после входа.
  bool _needsLogin(AppLocation location) {
    final wantsOrders = location.stack.any((page) => page is OrdersPageConfig);
    return wantsOrders && !dependencies.session.isSignedIn;
  }

  /// Вместо заказов — логин, запомнив, куда шли.
  void _redirectToLogin(AppLocation wanted) {
    final from = wanted.toUri().toString();
    _log.note(
      NavigationEventType.redirect,
      from: from,
      to: AppLocation.loginPath,
      detail: 'нет входа',
    );
    _currentTab = AppTab.profile;
    _stacks[AppTab.profile] = [];
    _loginFrom = from;
    _unknownLocation = null;
  }

  // Действия экранов: меняем состояние → notifyListeners → Router перестроит стопку.

  /// go: адрес целиком задаёт вкладку и стопку. Старая стопка вкладки заменяется.
  void go(String location) {
    _log.expect(NavigationEventType.go);
    _showLocation(AppLocation.parse(Uri.parse(location)));
  }

  /// push: страница поверх текущей вкладки.
  /// Тот же товар уже в стопке — поднимаем его наверх: два одинаковых ключа Navigator не примет.
  void push(PageConfig page) {
    _log.expect(NavigationEventType.push);
    final stack = _stacks[_currentTab]!;
    _stacks[_currentTab] = [...stack.where((p) => p.key != page.key), page];
    _showLocation(currentConfiguration);
  }

  /// Заменить верхнюю страницу (тот же ключ — Navigator обновит её на месте).
  void replaceTop(PageConfig page) {
    _log.expect(NavigationEventType.replace);
    final stack = _stacks[_currentTab]!;
    _stacks[_currentTab] = [...stack.take(stack.length - 1), page];
    notifyListeners();
  }

  void selectTab(AppTab tab) {
    _log.expect(NavigationEventType.tab);
    _unknownLocation = null;
    final isRepeatedTap = tab == _currentTab;
    if (isRepeatedTap) _stacks[tab] = []; // к корню вкладки
    _currentTab = tab;
    notifyListeners();
  }

  void closeLogin({String? thenGo}) {
    _loginFrom = null;
    if (thenGo != null) {
      go(thenGo);
    } else {
      notifyListeners();
    }
  }

  /// Системная «назад» на Android: решаем сами, что значит «назад».
  @override
  Future<bool> popRoute() {
    _log.expect(NavigationEventType.back);
    final stack = _stacks[_currentTab]!;
    if (_loginFrom != null || _unknownLocation != null) {
      _loginFrom = null;
      _unknownLocation = null;
    } else if (stack.isNotEmpty) {
      _stacks[_currentTab] = [...stack.take(stack.length - 1)];
    } else if (_currentTab != AppTab.home) {
      _currentTab = AppTab.home;
    } else {
      return SynchronousFuture(false); // выходим из приложения
    }
    notifyListeners();
    return SynchronousFuture(true);
  }

  @override
  void dispose() {
    dependencies.session.removeListener(_recheckGuard);
    for (final controller in _heroControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // Сборка: состояние → страницы ──

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: _rootNavigatorKey,
      restorationScopeId: 'root',
      pages: [
        CupertinoPage(key: const ValueKey('shell'), restorationId: 'shell', child: _buildShell()),
        if (_loginFrom != null)
          CupertinoPage(
            key: _loginPageKey,
            fullscreenDialog: true,
            child: LoginScreen(from: _loginFrom),
          ),
        if (_unknownLocation != null)
          CupertinoPage(
            key: _notFoundPageKey,
            child: NotFoundScreen(location: _unknownLocation!),
          ),
      ],
      onDidRemovePage: _onRootPageRemoved,
    );
  }

  Widget _buildShell() {
    return AppShell(
      current: _currentTab,
      onSelect: selectTab,
      child: IndexedStack(
        index: _currentTab.index,
        children: [for (final tab in AppTab.values) _buildTabNavigator(tab)],
      ),
    );
  }

  Widget _buildTabNavigator(AppTab tab) {
    // Скрытые вкладки не участвуют в Hero: одинаковые теги (art-3) в двух вкладках.
    return HeroMode(
      enabled: tab == _currentTab,
      child: HeroControllerScope(
        controller: _heroControllers[tab]!,
        child: Navigator(
          key: _tabNavigatorKeys[tab],
          restorationScopeId: 'tab-${tab.name}',
          // Вот она, декларативность: список страниц — из состояния.
          pages: tabPages(tab),
          onDidRemovePage: (page) => _onTabPageRemoved(tab, page),
        ),
      ),
    );
  }

  /// Страницы Navigator'а вкладки: корень + стопка. Открыто и для вкладки «Навигация».
  List<Page<void>> tabPages(AppTab tab) => [
        CupertinoPage(
          key: ValueKey('root-${tab.name}'),
          restorationId: 'root-${tab.name}',
          child: _tabRootScreen(tab),
        ),
        for (final page in _stacks[tab]!) _buildPage(page),
      ];

  static Widget _tabRootScreen(AppTab tab) {
    switch (tab) {
      case AppTab.home:
        return const HomeScreen();
      case AppTab.catalog:
        return const CatalogScreen();
      case AppTab.favorites:
        return const FavoritesScreen();
      case AppTab.profile:
        return const ProfileScreen();
      case AppTab.debug:
        return const NavigationDebugScreen();
    }
  }

  static Page<void> _buildPage(PageConfig page) {
    final key = ValueKey(page.key);
    switch (page) {
      case CategoryPageConfig(:final category, :final sort):
        return CupertinoPage(
          key: key,
          restorationId: page.key,
          child: CategoryScreen(category: category, sort: sort),
        );
      case ProductPageConfig(:final id, :final preview):
        // Своя Page — свой переход (см. product_transition.dart).
        return FadeScalePage(
          key: key,
          restorationId: page.key, // размер и цвет на карточке восстановятся по этому id
          child: ProductScreen(id: id, preview: preview),
        );
      case OrdersPageConfig():
        return CupertinoPage(key: key, restorationId: page.key, child: const OrdersScreen());
    }
  }

  /// Пользователь сам закрыл страницу (свайп, «назад» в навбаре) — синхронизируем состояние.
  void _onTabPageRemoved(AppTab tab, Page<Object?> page) {
    final stack = _stacks[tab]!;
    final index = stack.indexWhere((p) => ValueKey(p.key) == page.key);
    if (index < 0) return;
    _log.expect(NavigationEventType.pop, replace: false);
    _stacks[tab] = stack.sublist(0, index);
    notifyListeners();
  }

  void _onRootPageRemoved(Page<Object?> page) {
    if (page.key == _loginPageKey && _loginFrom != null) closeLogin();
    if (page.key == _notFoundPageKey && _unknownLocation != null) selectTab(AppTab.home);
  }
}

// Приложение ──

/// Приложение на Router API, собранном руками.
class RouterApp extends StatefulWidget {
  const RouterApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<RouterApp> createState() => _RouterAppState();
}

class _RouterAppState extends State<RouterApp> {
  late final _delegate = AppRouterDelegate(widget.dependencies);
  final _parser = AppRouteParser();
  late final _navigation = _PagesNavigation(_delegate);
  late final NavigationRecorder _recorder;

  @override
  void initState() {
    super.initState();
    _recorder = NavigationRecorder(navigation: _navigation, log: widget.dependencies.navigationLog);
  }

  @override
  void dispose() {
    _recorder.dispose();
    _delegate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: widget.dependencies,
      child: NavigationProvider(
        navigation: _navigation,
        child: CupertinoApp.router(
          title: 'MyShop · Navigator 2.0',
          debugShowCheckedModeBanner: false,
          // Восстановление: Router сохраняет RouteInformation (адрес + state со стопками) и при старте
          // отдаёт её парсеру → setRestoredRoutePath; страницы с restorationId восстанавливают своё состояние.
          restorationScopeId: 'app',
          builder: buildAppChrome, // тема и бейдж «где мы»
          routerDelegate: _delegate,
          routeInformationParser: _parser,
          backButtonDispatcher: RootBackButtonDispatcher(),
        ),
      ),
    );
  }
}

/// Действия экранов — команды делегату: go, push, replaceTop.
class _PagesNavigation extends AppNavigation {
  const _PagesNavigation(this.delegate);

  final AppRouterDelegate delegate;

  @override
  NavigationKind get kind => NavigationKind.routerApi;

  @override
  Listenable get routeChanges => delegate;

  @override
  RouteSnapshot get currentRoute {
    final location = delegate.currentConfiguration;
    return RouteSnapshot(
      location: location.toUri().toString(),
      stackDepth: location.stack.length + 1, // + корень вкладки
    );
  }

  @override
  Map<String, String> get currentScreenParams {
    final location = delegate.currentConfiguration;
    if (location.loginFrom != null) return {'from': location.loginFrom!};
    return switch (location.stack.lastOrNull) {
      CategoryPageConfig(:final category, :final sort) => {
          'category': category.slug,
          'sort': sort.query,
        },
      ProductPageConfig(:final id) => {'id': id},
      OrdersPageConfig() || null => const {},
    };
  }

  @override
  List<NavigationDebugNode> get debugTree {
    final location = delegate.currentConfiguration;
    return [
      NavigationDebugNode(
        'AppLocation',
        detail: describeParams({
          'tab': location.tab.name,
          'loginFrom': location.loginFrom,
          'unknownLocation': location.unknownLocation,
        }),
        isActive: true,
      ),
      _rootPagesNode(location),
      for (final tab in AppTab.values) _tabPagesNode(tab, location),
    ];
  }

  NavigationDebugNode _rootPagesNode(AppLocation location) {
    final isOverShell = location.loginFrom != null || location.unknownLocation != null;
    return NavigationDebugNode(
      'корневой Navigator · pages',
      isActive: isOverShell,
      children: [
        NavigationDebugNode('shell', isActive: !isOverShell),
        if (location.loginFrom != null) const NavigationDebugNode('login', isActive: true),
        if (location.unknownLocation != null) const NavigationDebugNode('404', isActive: true),
      ],
    );
  }

  NavigationDebugNode _tabPagesNode(AppTab tab, AppLocation location) {
    final isActive = tab == location.tab;
    final pages = delegate.tabPages(tab);
    return NavigationDebugNode(
      'вкладка ${tab.name} · pages',
      detail: 'стопка ${pages.length}',
      isActive: isActive,
      children: [
        for (final page in pages)
          NavigationDebugNode(
            _keyLabel(page.key),
            isActive: isActive && page == pages.last,
          ),
      ],
    );
  }

  static String _keyLabel(LocalKey? key) => key is ValueKey<String> ? key.value : '$key';

  @override
  bool get canOpenLocation => true;

  @override
  void openLocation(BuildContext context, String location) => delegate.go(location);

  @override
  void openTab(BuildContext context, AppTab tab) => delegate.selectTab(tab);

  /// go по адресу: с главной попадаем во вкладку «Каталог», стопка — из пути.
  @override
  void openCategory(BuildContext context, Category category, {Sort sort = Sort.popular}) =>
      delegate.go('/catalog/${category.slug}?sort=${sort.query}');

  @override
  void changeSort(BuildContext context, Category category, Sort sort) =>
      delegate.replaceTop(CategoryPageConfig(category, sort));

  /// push: товар — поверх текущей вкладки, адрес станет …/product/5.
  @override
  void openProduct(BuildContext context, String id, {Product? preview}) =>
      delegate.push(ProductPageConfig(id, preview: preview));

  /// Без context: делегат — обычный объект, зовём его напрямую. Уведомление ведёт по адресу, как диплинк.
  @override
  void openProductFromOutside(String id) => delegate.go('/product/$id');

  /// Проверки нет — guard в делегате сам отправит на логин.
  @override
  void openOrders(BuildContext context) => delegate.go('/profile/orders');

  @override
  void openLogin(BuildContext context, {String? from}) {
    final query = {'from': from ?? AppTab.profile.path};
    delegate.go(Uri(path: AppLocation.loginPath, queryParameters: query).toString());
  }

  @override
  void finishLogin(BuildContext context, {String? from}) => delegate.closeLogin(thenGo: from);

  @override
  void back(BuildContext context) {
    final isLoginOpen = delegate.currentConfiguration.loginFrom != null;
    if (isLoginOpen) {
      delegate.closeLogin();
    } else {
      delegate.popRoute();
    }
  }
}
