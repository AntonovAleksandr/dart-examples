// Шаг 4. octopus — state-first: навигация = дерево узлов, адрес — лишь его запись.
//   • go_router/Router API: адрес → экраны; octopus: дерево (name + arguments + children) → экраны;
//   • навигация = мутация копии дерева: setState((state) => state..add(node)) — без push/pop;
//   • вкладка = узел-стопка со страницами внутри, её рисует BucketNavigator; активная — аргумент `tab`;
//   • guard получает всё будущее дерево и историю, может его переписать (async, refresh: Listenable);
//   • AppUrlCodec — свой кодек: штатный адрес — дамп дерева `/shell/.catalog-tab/..category~…`;
//   • ShellGuard — любое дерево (из адреса, из кода) приводим к форме «shell + все вкладки»;
//   • createKey без sort — смена ?sort= обновляет страницу раздела на месте.
// Цена: вкладок и шаблонов путей в пакете нет — это наш код; пакет 0.0.9, давно без релизов.
import 'dart:async';
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:octopus/octopus.dart';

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

/// Имя узла-стопки вкладки: `catalog-tab` хранит стопку каталога.
String tabStackName(AppTab tab) => '${tab.name}-tab';

/// Ключ глобального аргумента дерева с активной вкладкой.
const tabArgument = 'tab';

/// Активная вкладка — из глобальных аргументов дерева.
AppTab activeTabOf(OctopusState state) =>
    AppTab.values.asNameMap()[state.arguments[tabArgument]] ?? AppTab.home;

// Маршруты: имя узла → экран ──

/// Все узлы, которые бывают в дереве, и экраны для них.
enum Routes with OctopusRoute {
  shell('shell'),
  home('home'),
  catalog('catalog'),
  favorites('favorites'),
  profile('profile'),
  debug('debug'),
  category('category'),
  product('product'),
  orders('orders'),
  login('login'),
  notFound('not-found');

  const Routes(this.name);

  @override
  final String name;

  /// Параметры — node.arguments: только `Map<String, String>`, ключи — [a-zA-Z0-9-].
  @override
  Widget builder(BuildContext context, OctopusState state, OctopusNode node) {
    final arguments = node.arguments;
    switch (this) {
      case Routes.shell:
        return const _Shell();
      case Routes.home:
        return const HomeScreen();
      case Routes.catalog:
        return const CatalogScreen();
      case Routes.favorites:
        return const FavoritesScreen();
      case Routes.profile:
        return const ProfileScreen();
      case Routes.debug:
        return const NavigationDebugScreen();
      case Routes.category:
        return CategoryScreen(
          category: Category.fromSlug(arguments['category'])!,
          sort: Sort.fromQuery(arguments['sort']),
        );
      case Routes.product:
        return ProductScreen(id: arguments['id']!);
      case Routes.orders:
        return const OrdersScreen();
      case Routes.login:
        return LoginScreen(from: arguments['from']);
      case Routes.notFound:
        return NotFoundScreen(location: arguments['location'] ?? '?');
    }
  }

  /// Ключ страницы по умолчанию — name + arguments. Без sort: смена сортировки не пересоздаёт страницу.
  @override
  LocalKey createKey(OctopusNode node) {
    if (this == Routes.category) return ValueKey('category#${node.arguments['category']}');
    return super.createKey(node);
  }

  /// Корневой экран вкладки.
  static Routes tabRoot(AppTab tab) {
    switch (tab) {
      case AppTab.home:
        return Routes.home;
      case AppTab.catalog:
        return Routes.catalog;
      case AppTab.favorites:
        return Routes.favorites;
      case AppTab.profile:
        return Routes.profile;
      case AppTab.debug:
        return Routes.debug;
    }
  }
}

// Адрес ⇄ дерево ──

/// Штатный кодек пишет в адрес всё дерево. Наш — читаемые пути, а полное дерево кладём в history.state:
/// «назад» браузера восстановит все вкладки, а не только видимую.
class AppUrlCodec extends Codec<RouteInformation, OctopusState> {
  const AppUrlCodec(this.log);

  final NavigationLog log;

  static const loginPath = '/profile/login';

  @override
  Converter<RouteInformation, OctopusState> get encoder => _UrlToState(log);

  @override
  Converter<OctopusState, RouteInformation> get decoder => const _StateToUrl();

  /// Адрес → дерево: только видимая вкладка и оверлей; остальные вкладки достроит ShellGuard.
  static OctopusState$Mutable stateFromUri(Uri uri) {
    final segments = uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
    if (segments case ['profile', 'login']) return _loginState(uri);
    final tab = _tabFromSegments(segments);
    final screenSegments = tab == AppTab.home ? segments : segments.sublist(1);
    final stack = _parseTabStack(tab, screenSegments, uri.queryParameters['sort']);
    // Неизвестный адрес (и неизвестный раздел) — 404 поверх шелла.
    if (stack == null) {
      return OctopusState.single(Routes.notFound.node(arguments: {'location': uri.toString()}));
    }
    return OctopusState.single(
      Routes.shell.node(children: [OctopusNode.mutable(tabStackName(tab), children: stack)]),
      arguments: {tabArgument: tab.name},
    );
  }

  static OctopusState$Mutable _loginState(Uri uri) {
    final from = uri.queryParameters['from'] ?? AppTab.profile.path;
    return OctopusState.single(
      Routes.login.node(arguments: {'from': from}),
      arguments: {tabArgument: AppTab.profile.name},
    );
  }

  /// Первый сегмент — путь вкладки (`catalog`, `profile`…); иначе это главная.
  static AppTab _tabFromSegments(List<String> segments) {
    final first = segments.firstOrNull;
    for (final tab in AppTab.values) {
      if (tab != AppTab.home && tab.path == '/$first') return tab;
    }
    return AppTab.home;
  }

  /// Сегменты внутри вкладки → стопка узлов. null — адрес не распознан.
  static List<OctopusNode>? _parseTabStack(AppTab tab, List<String> segments, String? sort) {
    final stack = <OctopusNode>[Routes.tabRoot(tab).node()];
    for (var i = 0; i < segments.length; i++) {
      final segment = segments[i];
      final isFirstScreen = stack.length == 1;
      final hasNextSegment = i + 1 < segments.length;
      if (segment == 'product' && hasNextSegment) {
        i++; // следующий сегмент — id товара
        stack.add(Routes.product.node(arguments: {'id': segments[i]}));
      } else if (tab == AppTab.profile && isFirstScreen && segment == 'orders') {
        stack.add(Routes.orders.node());
      } else if (tab == AppTab.catalog && isFirstScreen && Category.fromSlug(segment) != null) {
        stack.add(Routes.category.node(arguments: {'category': segment, 'sort': ?sort}));
      } else {
        return null;
      }
    }
    return stack;
  }

  /// Дерево → адрес: оверлей или стопка активной вкладки.
  static Uri uriFromState(OctopusState state) {
    final top = state.children.last;
    if (top.name == Routes.login.name) {
      return Uri(path: loginPath, queryParameters: {'from': top.arguments['from']});
    }
    if (top.name == Routes.notFound.name) return Uri.parse(top.arguments['location'] ?? '/');
    final tab = activeTabOf(state);
    final path = StringBuffer(tab == AppTab.home ? '' : tab.path);
    String? sortQuery;
    final screens = state.findByName(tabStackName(tab))?.children.skip(1) ?? const <OctopusNode>[];
    for (final node in screens) {
      if (node.name == Routes.category.name) {
        path.write('/${node.arguments['category']}');
        final sort = Sort.fromQuery(node.arguments['sort']);
        if (sort != Sort.popular) sortQuery = sort.query;
      } else if (node.name == Routes.product.name) {
        path.write('/product/${node.arguments['id']}');
      } else if (node.name == Routes.orders.name) {
        path.write('/orders');
      }
    }
    return Uri(
      path: path.isEmpty ? '/' : path.toString(),
      queryParameters: sortQuery == null ? null : {'sort': sortQuery},
    );
  }
}

/// Адрес от платформы → дерево. В history.state уже лежит дерево — берём его целиком.
class _UrlToState extends Converter<RouteInformation, OctopusState> {
  const _UrlToState(this.log);

  final NavigationLog log;

  @override
  OctopusState convert(RouteInformation input) {
    log.expect(NavigationEventType.url, replace: false);
    if (input.state case Map<String, Object?> json) {
      try {
        return OctopusState.fromJson(json); // «назад» браузера: дерево целиком
      } on Object {
        // битый state — читаем адрес
      }
    }
    return AppUrlCodec.stateFromUri(input.uri);
  }
}

/// Дерево → адрес для строки браузера + само дерево в history.state.
class _StateToUrl extends Converter<OctopusState, RouteInformation> {
  const _StateToUrl();

  @override
  RouteInformation convert(OctopusState input) =>
      RouteInformation(uri: AppUrlCodec.uriFromState(input), state: input.toJson());
}

// Guards ──

/// Дерево может прийти любым (адрес, history, код). Нормализуем: shell первым, у каждой вкладки корень.
/// Недостающие стопки вкладок берём из прошлого состояния — адрес меняет только свою вкладку (как go).
class ShellGuard extends OctopusGuard {
  @override
  FutureOr<OctopusState> call(
    List<OctopusHistoryEntry> history,
    OctopusState$Mutable state,
    Map<String, Object?> context,
  ) {
    final previous = history.lastOrNull?.state; // history.last — текущее состояние
    final shell = _moveShellFirst(state);
    for (final tab in AppTab.values) {
      _ensureTabStack(shell, tab, previous);
    }
    final hasValidTab = AppTab.values.any((tab) => tab.name == state.arguments[tabArgument]);
    if (!hasValidTab) {
      state.arguments[tabArgument] = previous?.arguments[tabArgument] ?? AppTab.home.name;
    }
    return state;
  }

  static OctopusNode$Mutable _moveShellFirst(OctopusState$Mutable state) {
    final shell = state.putIfAbsent(Routes.shell.name, Routes.shell.node);
    state.children
      ..remove(shell)
      ..insert(0, shell);
    return shell;
  }

  /// Стопка вкладки есть, и в её основании — корневой экран вкладки.
  static void _ensureTabStack(OctopusNode$Mutable shell, AppTab tab, OctopusState? previous) {
    final name = tabStackName(tab);
    final stack = shell.putIfAbsent(
      name,
      () => previous?.findByName(name)?.mutate() ?? OctopusNode.mutable(name),
    );
    final rootName = Routes.tabRoot(tab).name;
    if (stack.children.firstOrNull?.name != rootName) {
      stack.children.insert(0, OctopusNode.mutable(rootName));
    }
  }
}

/// Заказы — только после входа. refresh: session — guard'ы перезапускаются при входе/выходе.
/// Не возвращаем intention = cancel: в 0.0.9 после cancel guard'ы перестают слушать refresh.
class OrdersGuard extends OctopusGuard {
  OrdersGuard(this.session, this.log) : super(refresh: session);

  final Session session;
  final NavigationLog log;

  @override
  FutureOr<OctopusState> call(
    List<OctopusHistoryEntry> history,
    OctopusState$Mutable state,
    Map<String, Object?> context,
  ) {
    if (session.isSignedIn) return state;
    final profileStack = state.findByName(tabStackName(AppTab.profile));
    final hasOrders = profileStack?.findByName(Routes.orders.name, recursive: false) != null;
    if (!hasOrders) return state;
    profileStack!.removeByName(Routes.orders.name);
    // Логин — только если заказы на виду; в фоновой вкладке просто убираем.
    final hasLogin = state.findByName(Routes.login.name, recursive: false) != null;
    if (activeTabOf(state) == AppTab.profile && !hasLogin) {
      log.note(
        NavigationEventType.redirect,
        from: '/profile/orders',
        to: AppUrlCodec.loginPath,
        detail: 'OrdersGuard: нет входа',
      );
      state.add(Routes.login.node(arguments: {'from': '/profile/orders'}));
    }
    return state;
  }
}

// Приложение ──

/// Приложение на octopus.
class OctopusApp extends StatefulWidget {
  const OctopusApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<OctopusApp> createState() => _OctopusAppState();
}

class _OctopusAppState extends State<OctopusApp> {
  late final _ordersGuard = OrdersGuard(widget.dependencies.session, _log);
  late final Octopus _router;
  late final _OctopusNavigation _navigation;
  late final NavigationRecorder _recorder;

  NavigationLog get _log => widget.dependencies.navigationLog;

  @override
  void initState() {
    super.initState();
    OctopusRoute.defaultPageBuilder = _buildCupertinoPage;
    _router = Octopus(
      routes: Routes.values,
      defaultRoute: Routes.shell,
      codec: AppUrlCodec(_log),
      guards: [ShellGuard(), _ordersGuard],
      notFound: (context, name, arguments) => NotFoundScreen(location: name),
    );
    _navigation = _OctopusNavigation(_router, _log);
    _recorder = NavigationRecorder(navigation: _navigation, log: _log);
  }

  /// Страницы по умолчанию — MaterialPage; для Купертино свой builder (InheritedOctopusRoute обязателен).
  /// Товар — своя Page со своим переходом (см. product_transition.dart).
  static Page<Object?> _buildCupertinoPage(
    BuildContext context,
    OctopusRoute route,
    OctopusState state,
    OctopusNode node,
  ) {
    final key = route.createKey(node);
    final screen = InheritedOctopusRoute(node: node, child: route.builder(context, state, node));
    if (route == Routes.product) {
      return FadeScalePage<Object?>(key: key, name: node.name, arguments: node.arguments, child: screen);
    }
    return CupertinoPage<Object?>(
      key: key,
      name: node.name,
      arguments: node.arguments,
      fullscreenDialog: route == Routes.login,
      child: screen,
    );
  }

  @override
  void dispose() {
    _recorder.dispose();
    _ordersGuard.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: widget.dependencies,
      child: NavigationProvider(
        navigation: _navigation,
        child: CupertinoApp.router(
          title: 'MyShop · octopus',
          debugShowCheckedModeBanner: false,
          // octopus: Router восстанавливает адрес → видимая вкладка; фоновые вкладки и выбор на карточке — нет
          // (у BucketNavigator нет restorationScopeId). Проверено в state_restoration_test.
          restorationScopeId: 'app',
          builder: buildAppChrome, // тема и бейдж «где мы»
          routerConfig: _router.config,
        ),
      ),
    );
  }
}

/// Шелл: по BucketNavigator на вкладку в IndexedStack — каждая вкладка держит свою стопку и состояние.
class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  // Вложенным Navigator'ам — свой HeroController, иначе Hero внутри вкладок не летают.
  final _heroControllers = {
    for (final tab in AppTab.values) tab: CupertinoApp.createCupertinoHeroController(),
  };

  @override
  void dispose() {
    for (final controller in _heroControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeTab = activeTabOf(context.watchOctopusState); // подписка на дерево
    final router = Octopus.of(context);
    return AppShell(
      current: activeTab,
      onSelect: (tab) => context.navigation.openTab(tab),
      child: IndexedStack(
        index: activeTab.index,
        children: [
          for (final tab in AppTab.values)
            // Скрытые вкладки не участвуют в Hero: одинаковые теги (art-3) в двух вкладках.
            HeroMode(
              enabled: tab == activeTab,
              child: HeroControllerScope(
                controller: _heroControllers[tab]!,
                child: BucketNavigator(
                  bucket: tabStackName(tab),
                  // Системная «назад» — только видимой вкладке.
                  shouldHandleBackButton: (_) => activeTabOf(router.state) == tab,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Действия экранов — мутации дерева.
class _OctopusNavigation extends AppNavigation {
  const _OctopusNavigation(this.router, this._log);

  final Octopus router;
  final NavigationLog _log;

  @override
  NavigationKind get kind => NavigationKind.octopus;

  @override
  Listenable get routeChanges => router.observer;

  @override
  RouteSnapshot get currentRoute {
    final state = router.state;
    final tabStack = state.findByName(tabStackName(activeTabOf(state)));
    return RouteSnapshot(
      location: AppUrlCodec.uriFromState(state).toString(),
      stackDepth: tabStack?.children.length ?? 1,
    );
  }

  @override
  Map<String, String> get currentScreenParams => _visibleScreen(router.state)?.arguments ?? const {};

  /// Верхний видимый узел: оверлей (логин, 404) или верх стопки активной вкладки.
  static OctopusNode? _visibleScreen(OctopusState state) {
    final top = state.children.lastOrNull;
    if (top == null || top.name != Routes.shell.name) return top;
    return state.findByName(tabStackName(activeTabOf(state)))?.children.lastOrNull;
  }

  @override
  List<NavigationDebugNode> get debugTree {
    final state = router.state;
    return [
      NavigationDebugNode('arguments', detail: describeParams(state.arguments), isActive: true),
      for (final node in state.children)
        _debugNode(node, state, isActive: node == state.children.last),
    ];
  }

  /// Узел дерева octopus; видимая ветка: активная вкладка внутри shell, верхний узел в стопке.
  NavigationDebugNode _debugNode(OctopusNode node, OctopusState state, {required bool isActive}) {
    final isShell = node.name == Routes.shell.name;
    final activeStackName = tabStackName(activeTabOf(state));
    return NavigationDebugNode(
      node.name,
      detail: describeParams(node.arguments),
      isActive: isActive,
      children: [
        for (final child in node.children)
          _debugNode(
            child,
            state,
            isActive: isActive &&
                (isShell ? child.name == activeStackName : child == node.children.last),
          ),
      ],
    );
  }

  @override
  bool get canOpenLocation => true;

  @override
  void openLocation(BuildContext context, String location) => _go(location);

  /// go: адрес → дерево; ShellGuard вернёт остальные вкладки как были.
  void _go(String location) {
    _log.expect(NavigationEventType.go);
    router.setState((_) => AppUrlCodec.stateFromUri(Uri.parse(location)));
  }

  @override
  void openTab(BuildContext context, AppTab tab) {
    _log.expect(NavigationEventType.tab);
    router.setState((state) {
      final isRepeatedTap = activeTabOf(state) == tab;
      if (isRepeatedTap) _popToTabRoot(state, tab);
      state.removeByName(Routes.notFound.name);
      state.arguments[tabArgument] = tab.name;
      return state;
    });
  }

  static void _popToTabRoot(OctopusState$Mutable state, AppTab tab) {
    state.findByName(tabStackName(tab))?.children.length = 1;
  }

  @override
  void openCategory(BuildContext context, Category category, {Sort sort = Sort.popular}) =>
      _go('/catalog/${category.slug}?sort=${sort.query}');

  /// Поменять аргумент sort у узла раздела — ключ страницы без sort, страница обновится на месте.
  @override
  void changeSort(BuildContext context, Category category, Sort sort) {
    _log.expect(NavigationEventType.replace);
    router.setState((state) {
      final categoryNode = _activeTabStack(state)?.children.lastWhere(
            (node) =>
                node.name == Routes.category.name && node.arguments['category'] == category.slug,
          );
      categoryNode?.arguments['sort'] = sort.query;
      return state;
    });
  }

  /// push в текущую вкладку. Тот же товар уже в стопке — переносим наверх, а не дублируем.
  /// preview не передаём: аргументы узла — только строки (они же уходят в адрес), объект туда не положить.
  @override
  void openProduct(BuildContext context, String id, {Product? preview}) {
    _log.expect(NavigationEventType.push);
    router.setState((state) {
      final product = Routes.product.node(arguments: {'id': id});
      _activeTabStack(state)
        ?..remove(product)
        ..add(product);
      return state;
    });
  }

  /// Без context: объект Octopus (он же Octopus.instance) доступен откуда угодно. Ведём по адресу.
  @override
  void openProductFromOutside(String id) => _go('/product/$id');

  static OctopusNode$Mutable? _activeTabStack(OctopusState$Mutable state) =>
      state.findByName(tabStackName(activeTabOf(state)));

  /// Проверки нет — OrdersGuard сам отправит на логин.
  @override
  void openOrders(BuildContext context) => _go('/profile/orders');

  @override
  void openLogin(BuildContext context, {String? from}) {
    final query = {'from': from ?? AppTab.profile.path};
    _go(Uri(path: AppUrlCodec.loginPath, queryParameters: query).toString());
  }

  @override
  void finishLogin(BuildContext context, {String? from}) => _go(from ?? AppTab.profile.path);

  /// Снять оверлей (логин, 404) или верхний экран активной вкладки.
  @override
  void back(BuildContext context) {
    _log.expect(NavigationEventType.back);
    router.setState((state) {
      final top = state.children.last.name;
      final isOverlay = top == Routes.login.name || top == Routes.notFound.name;
      if (isOverlay) return state..removeLast();
      final stack = _activeTabStack(state);
      if (stack != null && stack.children.length > 1) stack.removeLast();
      return state;
    });
  }
}
