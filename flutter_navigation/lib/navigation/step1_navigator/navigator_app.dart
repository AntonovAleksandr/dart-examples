// Шаг 1. Navigator 1.0 — императивно: «положи экран в стопку», «сними верхний».
//   • push / pop с результатом: логин возвращает bool;
//   • именованные маршруты: параметр в имени (`/product/42`) или в `arguments`;
//   • onGenerateRoute — одна точка, где имя превращается в экран;
//   • у каждой вкладки свой Navigator — стопки не смешиваются;
//   • guard — проверка перед каждым push, в каждом месте вызова;
//   • restorationScopeId + restorablePushNamed + RestorableEnum вкладки — стопки переживают смерть процесса.
// Ограничения: адрес в вебе знает только корневой Navigator; стопку нельзя «описать», только менять.
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../shop/app_scope.dart';
import '../../shop/model/product.dart';
import '../../shop/navigation.dart';
import '../../shop/screens/account_screens.dart';
import '../../shop/screens/catalog_screens.dart';
import '../../shop/screens/home_screen.dart';
import '../../shop/state/session.dart';
import '../../shop/widgets/common.dart';
import '../debug/navigation_debug_node.dart';
import '../debug/navigation_debug_screen.dart';
import '../debug/navigation_log.dart';
import '../navigation_kind.dart';
import '../product_transition.dart';
import '../app_chrome.dart';

/// Имена маршрутов: корневой Navigator и Navigator'ы вкладок.
abstract final class RouteNames {
  static const shell = '/';
  static const login = '/login';
  static const tabRoot = '/';
  static const category = '/category';
  static const orders = '/orders';

  static String product(String id) => '/product/$id';
}

/// Приложение на Navigator 1.0.
class NavigatorApp extends StatefulWidget {
  const NavigatorApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<NavigatorApp> createState() => _NavigatorAppState();
}

class _NavigatorAppState extends State<NavigatorApp> {
  // Для бейджа и вкладки «Навигация»: Navigator 1.0 сам не говорит, что у него в стопке.
  late final _stacks = _StackTracker(widget.dependencies.navigationLog);
  final _navigators = _NavigatorKeys();
  late final _navigation = _ImperativeNavigation(
    _stacks,
    _navigators,
    widget.dependencies.navigationLog,
  );
  late final NavigationRecorder _recorder;

  @override
  void initState() {
    super.initState();
    _recorder = NavigationRecorder(navigation: _navigation, log: widget.dependencies.navigationLog);
  }

  @override
  void dispose() {
    _recorder.dispose();
    _stacks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: widget.dependencies,
      child: NavigationProvider(
        navigation: _navigation,
        child: CupertinoApp(
          title: 'MyShop · Navigator 1.0',
          debugShowCheckedModeBanner: false,
          // Восстановление: корневой Navigator и вкладки (restorationScopeId у CupertinoTabView).
          restorationScopeId: 'app',
          builder: buildAppChrome, // тема и бейдж «где мы»
          navigatorKey: _navigators.root,
          navigatorObservers: [_stacks.root],
          onGenerateRoute: _rootRoute,
          onUnknownRoute: _unknownRoute,
        ),
      ),
    );
  }

  /// Корневой Navigator: шелл с вкладками и всё, что открывается поверх вкладок.
  Route<Object?>? _rootRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.shell:
        return CupertinoPageRoute(
          settings: settings,
          builder: (_) => _TabsShell(stacks: _stacks, navigators: _navigators),
        );
      case RouteNames.login:
        return CupertinoPageRoute<bool>(
          settings: settings,
          fullscreenDialog: true,
          builder: (_) => const LoginScreen(),
        );
      default:
        return null; // → onUnknownRoute
    }
  }

  Route<Object?> _unknownRoute(RouteSettings settings) {
    return CupertinoPageRoute(
      settings: settings,
      builder: (_) => NotFoundScreen(location: settings.name ?? '?'),
    );
  }
}

/// Параметры раздела через `arguments`. В адрес не попадают; для restorablePushNamed — только как Map строк.
class CategoryArgs {
  const CategoryArgs(this.category, this.sort);

  final Category category;
  final Sort sort;

  /// restorablePushNamed сохраняет arguments в bucket — нужны простые значения, не объект.
  Map<String, String> toArguments() => {'category': category.slug, 'sort': sort.query};

  static CategoryArgs? fromArguments(Object? arguments) {
    if (arguments is! Map) return null;
    final category = Category.fromSlug(arguments['category'] as String?);
    if (category == null) return null;
    return CategoryArgs(category, Sort.fromQuery(arguments['sort'] as String?));
  }
}

/// Таблица маршрутов одной вкладки: имя → маршрут с экраном.
Route<Object?> _tabRoute(AppTab tab, RouteSettings settings) {
  final uri = Uri.parse(settings.name ?? RouteNames.tabRoot);
  final arguments = settings.arguments;
  // Параметр в имени маршрута — парсим сами: `['product', final id]` сразу достаёт id.
  if (uri.pathSegments case ['product', final id]) {
    // Переход — свой (см. product_transition.dart). Превью-объекта нет: см. openProduct.
    return fadeScaleRoute(settings: settings, child: ProductScreen(id: id));
  }
  final screen = _tabScreen(tab, uri, arguments);
  return CupertinoPageRoute(settings: settings, builder: (_) => screen);
}

/// Экран вкладки по сегментам имени маршрута.
Widget _tabScreen(AppTab tab, Uri uri, Object? arguments) {
  final categoryArgs = CategoryArgs.fromArguments(arguments);
  return switch (uri.pathSegments) {
    [] => _tabRootScreen(tab),
    // Параметры в arguments.
    ['category'] when categoryArgs != null =>
      CategoryScreen(category: categoryArgs.category, sort: categoryArgs.sort),
    ['orders'] => const OrdersScreen(),
    _ => NotFoundScreen(location: uri.toString()),
  };
}

Widget _tabRootScreen(AppTab tab) {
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

/// Шелл: вкладки в IndexedStack, у каждой — свой Navigator (CupertinoTabView).
class _TabsShell extends StatefulWidget {
  const _TabsShell({required this.stacks, required this.navigators});

  final _StackTracker stacks;
  final _NavigatorKeys navigators;

  @override
  State<_TabsShell> createState() => _TabsShellState();
}

class _TabsShellState extends State<_TabsShell> with RestorationMixin {
  // Активная вкладка — Restorable: после смерти процесса откроется та же вкладка.
  final _restoredTab = RestorableEnum(AppTab.home, values: AppTab.values);

  AppTab get _currentTab => _restoredTab.value;

  Map<AppTab, GlobalKey<NavigatorState>> get _navigatorKeys => widget.navigators.tabs;

  @override
  String get restorationId => 'tabs-shell';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_restoredTab, 'tab');
    widget.stacks.restoreActiveTab(_restoredTab.value);
  }

  @override
  void dispose() {
    _restoredTab.dispose();
    super.dispose();
  }

  void selectTab(AppTab tab) {
    if (tab == _currentTab) {
      // Повторный тап по вкладке — к началу её стопки.
      _navigatorKeys[tab]!.currentState?.popUntil((route) => route.isFirst);
    } else {
      _showTab(tab);
    }
  }

  void _showTab(AppTab tab) {
    setState(() => _restoredTab.value = tab);
    widget.stacks.activeTab = tab;
  }

  @override
  Widget build(BuildContext context) {
    // Системная «назад» (Android, жест): сначала стопка вкладки, потом — на главную.
    return PopScope(
      canPop: _currentTab == AppTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showTab(AppTab.home);
      },
      child: AppShell(
        current: _currentTab,
        onSelect: selectTab,
        child: IndexedStack(
          index: _currentTab.index,
          children: [for (final tab in AppTab.values) _tabNavigator(tab)],
        ),
      ),
    );
  }

  Widget _tabNavigator(AppTab tab) {
    final isActive = tab == _currentTab;
    return NavigatorPopHandler(
      enabled: isActive,
      onPopWithResult: (_) => _navigatorKeys[tab]!.currentState?.maybePop(),
      // Скрытые вкладки не участвуют в Hero: одинаковые теги (art-3) в двух вкладках.
      child: HeroMode(
        enabled: isActive,
        child: CupertinoTabView(
          navigatorKey: _navigatorKeys[tab],
          restorationScopeId: 'tab-${tab.name}', // без него restorablePushNamed не восстановится
          navigatorObservers: [widget.stacks.tabs[tab]!],
          onGenerateRoute: (settings) => _tabRoute(tab, settings),
        ),
      ),
    );
  }
}

/// Действия экранов — команды Navigator'у: push, pop, replace.
class _ImperativeNavigation extends AppNavigation {
  const _ImperativeNavigation(this._stacks, this._navigators, this._log);

  final _StackTracker _stacks;
  final _NavigatorKeys _navigators;
  final NavigationLog _log;

  @override
  NavigationKind get kind => NavigationKind.navigator;

  @override
  Listenable get routeChanges => _stacks;

  @override
  RouteSnapshot get currentRoute => _stacks.snapshot;

  @override
  Map<String, String> get currentScreenParams => _stacks.topRouteParams;

  @override
  List<NavigationDebugNode> get debugTree => _stacks.debugTree;

  @override
  void openTab(BuildContext context, AppTab tab) {
    final shell = context.findAncestorStateOfType<_TabsShellState>();
    if (shell != null) {
      shell.selectTab(tab);
    } else {
      // Мы поверх шелла (404 на корневом Navigator) — вернуться к шеллу.
      Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
    }
  }

  @override
  void openCategory(BuildContext context, Category category, {Sort sort = Sort.popular}) {
    Navigator.restorablePushNamed(
      context,
      RouteNames.category,
      arguments: CategoryArgs(category, sort).toArguments(),
    );
  }

  @override
  void changeSort(BuildContext context, Category category, Sort sort) {
    // Только заменить экран в стопке: «поменять параметр» Navigator 1.0 не умеет.
    Navigator.restorablePushReplacementNamed(
      context,
      RouteNames.category,
      arguments: CategoryArgs(category, sort).toArguments(),
    );
  }

  /// restorablePushNamed: маршрут переживёт смерть процесса, но arguments должны сериализоваться —
  /// объект-превью туда не положить. Здесь выбрали восстановимость, превью не передаём.
  @override
  void openProduct(BuildContext context, String id, {Product? preview}) {
    Navigator.restorablePushNamed(context, RouteNames.product(id));
  }

  /// Без context: Navigator активной вкладки — по его GlobalKey.
  @override
  void openProductFromOutside(String id) {
    _navigators.currentNavigator(_stacks.activeTab)?.restorablePushNamed(RouteNames.product(id));
  }

  @override
  Future<void> openOrders(BuildContext context) async {
    final tabNavigator = Navigator.of(context);
    // Guard руками, в месте вызова. Забыли проверку в другом месте — дыра.
    if (!SessionScope.read(context).isSignedIn) {
      _log.note(
        NavigationEventType.redirect,
        from: currentRoute.location,
        to: RouteNames.login,
        detail: 'нет входа — сначала логин',
      );
      final isSignedIn = await _pushLogin(context);
      if (isSignedIn != true) return;
    }
    tabNavigator.pushNamed(RouteNames.orders);
  }

  @override
  void openLogin(BuildContext context, {String? from}) => _pushLogin(context);

  /// Логин — на корневом Navigator, поверх вкладок. Результат — вошли или нет.
  Future<bool?> _pushLogin(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).pushNamed<bool>(RouteNames.login);
  }

  @override
  void finishLogin(BuildContext context, {String? from}) => Navigator.of(context).pop(true);

  @override
  void back(BuildContext context) {
    _log.expect(NavigationEventType.back);
    Navigator.of(context).maybePop();
  }
}

/// Ключи Navigator'ов: через них можно навигировать и без BuildContext (сервис, пуш-уведомление).
class _NavigatorKeys {
  final root = GlobalKey<NavigatorState>();
  final tabs = {for (final tab in AppTab.values) tab: GlobalKey<NavigatorState>()};

  NavigatorState? currentNavigator(AppTab activeTab) => tabs[activeTab]!.currentState;
}

// Бейдж и вкладка «Навигация» ──

/// Помнит маршруты одного Navigator'а по его уведомлениям и отмечает их в журнале.
class _StackObserver extends NavigatorObserver with ChangeNotifier {
  _StackObserver(this._log);

  final NavigationLog _log;
  final _routes = <Route<Object?>>[];

  List<Route<Object?>> get routes => List.unmodifiable(_routes);

  int get depth => _routes.length;

  Route<Object?>? get top => _routes.lastOrNull;

  String get topName => top?.settings.name ?? '?';

  @override
  void didPush(Route<Object?> route, Route<Object?>? previousRoute) {
    _routes.add(route);
    _changed(NavigationEventType.push);
  }

  @override
  void didPop(Route<Object?> route, Route<Object?>? previousRoute) {
    _routes.remove(route);
    _changed(NavigationEventType.pop);
  }

  @override
  void didRemove(Route<Object?> route, Route<Object?>? previousRoute) {
    _routes.remove(route);
    _changed(NavigationEventType.pop);
  }

  @override
  void didReplace({Route<Object?>? newRoute, Route<Object?>? oldRoute}) {
    final index = _routes.indexOf(oldRoute!);
    if (index >= 0 && newRoute != null) _routes[index] = newRoute;
    _changed(NavigationEventType.replace);
  }

  void _changed(NavigationEventType type) {
    // Действие могло уже назвать себя (например, «назад») — не перебиваем.
    _log.expect(type, replace: false);
    notifyListeners();
  }
}

/// Стопки корневого Navigator'а и всех вкладок + активная вкладка.
class _StackTracker extends ChangeNotifier {
  _StackTracker(NavigationLog log)
      : _log = log,
        root = _StackObserver(log),
        tabs = {for (final tab in AppTab.values) tab: _StackObserver(log)} {
    for (final observer in _allObservers) {
      observer.addListener(notifyListeners);
    }
  }

  final NavigationLog _log;
  final _StackObserver root;
  final Map<AppTab, _StackObserver> tabs;

  AppTab _activeTab = AppTab.home;

  Iterable<_StackObserver> get _allObservers => [root, ...tabs.values];

  AppTab get activeTab => _activeTab;

  /// Вкладку восстановили после смерти процесса — без записи в журнал.
  void restoreActiveTab(AppTab tab) => _activeTab = tab;

  set activeTab(AppTab tab) {
    _log.expect(NavigationEventType.tab);
    _activeTab = tab;
    notifyListeners();
  }

  /// Логин или 404 поверх вкладок — на корневом Navigator.
  bool get _isOverShell => root.depth > 1;

  _StackObserver get _visibleStack => _isOverShell ? root : tabs[_activeTab]!;

  /// Адреса у Navigator 1.0 нет — показываем имя верхнего маршрута с префиксом вкладки.
  RouteSnapshot get snapshot {
    if (_isOverShell) return RouteSnapshot(location: root.topName, stackDepth: root.depth);
    final stack = tabs[_activeTab]!;
    return RouteSnapshot(location: _tabLocation(stack.topName), stackDepth: stack.depth);
  }

  String _tabLocation(String routeName) {
    if (routeName == RouteNames.tabRoot) return _activeTab.path;
    final prefix = _activeTab == AppTab.home ? '' : _activeTab.path;
    return '$prefix$routeName';
  }

  /// Параметры верхнего экрана: из arguments или из имени маршрута.
  Map<String, String> get topRouteParams {
    final settings = _visibleStack.top?.settings;
    if (settings == null) return const {};
    return _routeParams(settings);
  }

  static Map<String, String> _routeParams(RouteSettings settings) {
    final categoryArgs = CategoryArgs.fromArguments(settings.arguments);
    if (categoryArgs != null) return categoryArgs.toArguments();
    // Имя вида `/product/5` — id в имени маршрута.
    if (Uri.parse(settings.name ?? '').pathSegments case ['product', final id]) return {'id': id};
    return const {};
  }

  List<NavigationDebugNode> get debugTree => [
        _stackNode('корневой Navigator', root, isActive: _isOverShell),
        for (final MapEntry(key: tab, value: stack) in tabs.entries)
          _stackNode(
            'вкладка ${tab.name} · свой Navigator',
            stack,
            isActive: !_isOverShell && tab == _activeTab,
          ),
      ];

  static NavigationDebugNode _stackNode(
    String label,
    _StackObserver stack, {
    required bool isActive,
  }) {
    return NavigationDebugNode(
      label,
      detail: 'стопка ${stack.depth}',
      isActive: isActive,
      children: [
        for (final route in stack.routes)
          NavigationDebugNode(
            route.settings.name ?? '(без имени)',
            detail: describeParams(_routeParams(route.settings)),
            isActive: isActive && route == stack.top,
          ),
      ],
    );
  }

  @override
  void dispose() {
    for (final observer in _allObservers) {
      observer.dispose();
    }
    super.dispose();
  }
}
