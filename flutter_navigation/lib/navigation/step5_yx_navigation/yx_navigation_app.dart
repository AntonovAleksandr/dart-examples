// Шаг 5. yx_navigation — тоже state-first: всё приложение — одно дерево RouteNode.
//   • YxRoute — только id; UI к нему цепляет RouteDeclaration в схеме (RouterSchema);
//   • дерево держит RouteNodeStateManager — чистый Dart: навигация из логики, без BuildContext;
//   • вкладки: indexedStack (активная = последний ребёнок) + outlet — у каждой свой Navigator;
//   • guard — синхронная политика над (origin, target): next / redirect / cancel;
//   • AppUrlSerialization — свой PlatformStateSerialization: штатный пишет дерево `#/root/.shell/..home-tab/…`;
//   • ShellGuard — адрес задаёт одну вкладку, остальные берём из origin (как go); корни вкладок — тоже он;
//   • GuardSync — повторная проверка guard'ов при входе/выходе (refresh-Listenable в пакете нет).
// Цена: свой менеджер, свой сериализатор, свои guard'ы на форму дерева; пакет молодой (1.0).
import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:yx_navigation/yx_navigation.dart';
import 'package:yx_navigation_flutter/yx_navigation_flutter.dart';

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

// Маршруты: только идентификаторы ──

/// Идентификаторы узлов дерева. Экраны к ним привязывает схема.
abstract final class Routes {
  static const root = YxRoute(id: 'root'); // такой id корня создаёт RouterSchema
  static const shell = YxRoute(id: 'shell');
  static const category = YxRoute(id: 'category');
  static const product = YxRoute(id: 'product');
  static const orders = YxRoute(id: 'orders');
  static const login = YxRoute(id: 'login');
  static const notFound = YxRoute(id: 'not-found');

  /// Узел-outlet вкладки: его дети — стопка вкладки.
  static YxRoute tabStack(AppTab tab) => YxRoute(id: '${tab.name}-tab');

  /// Корневой экран вкладки.
  static YxRoute tabRoot(AppTab tab) => YxRoute(id: tab.name);
}

const _loginPath = '/profile/login';
const _ordersPath = '/profile/orders';

/// Какой вкладке принадлежит узел-стопка (null — это не стопка вкладки).
AppTab? tabOfStack(YxRoute? route) =>
    AppTab.values.where((tab) => Routes.tabStack(tab) == route).firstOrNull;

/// Активная вкладка — последний ребёнок shell.
AppTab activeTab(RouteNode tree) {
  final lastTabStack = tree.findByRoute(Routes.shell)?.children.lastOrNull;
  return tabOfStack(lastTabStack?.route) ?? AppTab.home;
}

/// Стартовое дерево: все вкладки с корнями, [active] — последней.
RouteNode initialTree([AppTab active = AppTab.home]) {
  final tabsInOrder = [...AppTab.values.where((tab) => tab != active), active];
  return Routes.root.toNode(children: [
    Routes.shell.toNode(children: [
      for (final tab in tabsInOrder)
        Routes.tabStack(tab).toNode(children: [Routes.tabRoot(tab).toNode()]),
    ]),
  ]);
}

// Схема: route → UI ──

/// Схема: какой экран рисовать для какого id и какие guard'ы проверять.
final class AppSchema extends RouterSchema {
  AppSchema(this.session, this.log);

  final Session session;
  final NavigationLog log;

  // Вложенным Navigator'ам — свой HeroController, иначе Hero внутри вкладок не летают.
  final _heroControllers = {
    for (final tab in AppTab.values) tab: CupertinoApp.createCupertinoHeroController(),
  };

  @override
  RouteNode initialNodeBuilder(MutableRouteNode node) => initialTree();

  /// Guard'ы схемы идут первыми, потом — автоматические guard'ы деклараций (indexedStack).
  @override
  Iterable<RouteNodeGuard> get guards => [ShellGuard(), OrdersGuard(session, log)];

  static RouteDeclaration _page(
    YxRoute route,
    Widget Function(RouteNode node) buildScreen, {
    bool isFullscreenDialog = false,
  }) {
    return RouteDeclaration.routeBuilder(
      route: route,
      routeBuilder: RouteBuilder.widget(
        builder: (_, node) => buildScreen(node),
        pageFactory: PagesFactory.cupertino(fullscreenDialog: isFullscreenDialog),
      ),
    );
  }

  // Одна декларация на id — работает в любой стопке: товар открывается из трёх вкладок.
  @override
  late final Iterable<RouteDeclaration> declarations = [
    _shellDeclaration(),
    _page(Routes.tabRoot(AppTab.home), (_) => const HomeScreen()),
    _page(Routes.tabRoot(AppTab.catalog), (_) => const CatalogScreen()),
    _page(Routes.tabRoot(AppTab.favorites), (_) => const FavoritesScreen()),
    _page(Routes.tabRoot(AppTab.profile), (_) => const ProfileScreen()),
    _page(Routes.tabRoot(AppTab.debug), (_) => const NavigationDebugScreen()),
    // Ключ страницы = id + arguments. sort — в extra: смена сортировки обновит страницу на месте.
    _page(
      Routes.category,
      (node) => CategoryScreen(
        category: Category.fromSlug(node.arguments['category'])!,
        sort: Sort.fromQuery(node.extra['sort'] as String?),
      ),
    ),
    _productDeclaration(),
    _page(Routes.orders, (_) => const OrdersScreen()),
    _page(
      Routes.login,
      (node) => LoginScreen(from: node.arguments['from']),
      isFullscreenDialog: true,
    ),
    _page(Routes.notFound, (node) => NotFoundScreen(location: node.arguments['location'] ?? '?')),
  ];

  /// Товар — своя Page со своим переходом (PagesFactory.custom, см. product_transition.dart).
  /// preview — в extra: живёт в памяти, в адрес не попадает.
  static RouteDeclaration _productDeclaration() {
    return RouteDeclaration.routeBuilder(
      route: Routes.product,
      routeBuilder: RouteBuilder.widget(
        builder: (_, node) => ProductScreen(
          id: node.arguments['id']!,
          preview: node.extra['preview'] as Product?,
        ),
        pageFactory: PagesFactory.custom(
          builder: (_, _, key, child) => FadeScalePage(key: key, child: child),
        ),
      ),
    );
  }

  /// Шелл — indexedStack: вкладки не теряют состояние; у каждой вкладки свой outlet (Navigator).
  RouteDeclaration _shellDeclaration() {
    return RouteDeclaration.indexedStack(
      route: Routes.shell,
      routeBuilder: RouteIndexedStackBuilder(
        indexedBuilder: (context, node, indexedStack, _) => AppShell(
          current: activeTab(node),
          onSelect: (tab) => context.navigation.openTab(tab),
          // IndexedStack из пакета; активную вкладку передаём вниз — outlet'ам для HeroMode.
          child: _ActiveTabScope(activeTab: activeTab(node), child: indexedStack),
        ),
      ),
      declarations: [
        for (final tab in AppTab.values)
          RouteDeclaration.routeBuilder(
            route: Routes.tabStack(tab),
            routeBuilder: RouteBuilder.outlet(
              // Скрытые вкладки не участвуют в Hero: одинаковые теги (art-3) в двух вкладках.
              outletBuilder: (context, _, outlet) => HeroMode(
                enabled: _ActiveTabScope.of(context) == tab,
                child: HeroControllerScope(controller: _heroControllers[tab]!, child: outlet),
              ),
            ),
          ),
      ],
    );
  }
}

/// Активная вкладка для outlet'ов внутри IndexedStack пакета.
class _ActiveTabScope extends InheritedWidget {
  const _ActiveTabScope({required this.activeTab, required super.child});

  final AppTab activeTab;

  static AppTab of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ActiveTabScope>()?.activeTab ?? AppTab.home;

  @override
  bool updateShouldNotify(_ActiveTabScope oldWidget) => oldWidget.activeTab != activeTab;
}

// Guards ──

/// Адрес описывает одну вкладку (или только оверлей). Достраиваем дерево из origin:
/// shell первым, все вкладки, у каждой корень. Без этого indexedStack-guard допишет
/// пустые вкладки в конец — и активной станет последняя дописанная.
final class ShellGuard implements RouteNodeGuard {
  @override
  GuardResult call(RouteNode origin, RouteNode target, GuardContext context) {
    final tree = target.toMutable();
    final currentShell = origin.findByRoute(Routes.shell);
    var isChanged = false;

    var shell = tree.findByRoute(Routes.shell, recursive: false);
    if (shell == null) {
      shell = (currentShell ?? initialTree().findByRoute(Routes.shell)!).toMutable();
      tree.insert(0, shell);
      isChanged = true;
    }
    if (_restoreMissingTabs(shell, currentShell)) isChanged = true;
    if (_ensureTabRoots(shell)) isChanged = true;

    return isChanged ? GuardResult.redirect(target: tree) : const GuardResult.next();
  }

  /// Недостающие вкладки — из прошлого дерева, в начало: последней остаётся вкладка из адреса.
  static bool _restoreMissingTabs(MutableRouteNode shell, RouteNode? currentShell) {
    var isChanged = false;
    for (final tab in AppTab.values.reversed) {
      final stack = shell.findByRoute(Routes.tabStack(tab), recursive: false);
      final previous = currentShell?.findByRoute(Routes.tabStack(tab), recursive: false);
      if (stack == null) {
        shell.insert(0, previous ?? Routes.tabStack(tab).toNode());
        isChanged = true;
      } else if (stack.children.isEmpty && previous != null) {
        stack.setChildren(previous.children); // пустая вкладка = «просто активировать»
        isChanged = true;
      }
    }
    return isChanged;
  }

  /// В основании каждой стопки — корневой экран вкладки.
  static bool _ensureTabRoots(MutableRouteNode shell) {
    var isChanged = false;
    for (final tab in AppTab.values) {
      final stack = shell.findByRoute(Routes.tabStack(tab), recursive: false)!;
      if (stack.children.firstOrNull?.route != Routes.tabRoot(tab)) {
        stack.insert(0, Routes.tabRoot(tab).toNode());
        isChanged = true;
      }
    }
    return isChanged;
  }
}

/// Заказы — только после входа. Синхронно: решение из уже готового состояния (session).
final class OrdersGuard implements RouteNodeGuard {
  OrdersGuard(this.session, this.log);

  final Session session;
  final NavigationLog log;

  @override
  GuardResult call(RouteNode origin, RouteNode target, GuardContext context) {
    if (session.isSignedIn) return const GuardResult.next();
    final tree = target.toMutable();
    final profileStack = tree.findByRoute(Routes.tabStack(AppTab.profile));
    final hasOrders = profileStack?.findByRoute(Routes.orders, recursive: false) != null;
    if (!hasOrders) return const GuardResult.next();
    profileStack!.removeWhere((node) => node.route == Routes.orders, recursive: false);
    // Логин — только если заказы на виду; в фоновой вкладке просто убираем.
    final hasLogin = tree.children.any((node) => node.route == Routes.login);
    if (activeTab(tree) == AppTab.profile && !hasLogin) {
      log.note(
        NavigationEventType.redirect,
        from: _ordersPath,
        to: _loginPath,
        detail: 'OrdersGuard: нет входа',
      );
      tree.add(Routes.login.toNode(arguments: {'from': _ordersPath}));
    }
    return GuardResult.redirect(target: tree);
  }
}

// Адрес ⇄ дерево ──

/// Читаемые пути вместо дампа дерева. parse — только видимая вкладка, остальное — ShellGuard.
final class AppUrlSerialization implements PlatformStateSerialization {
  const AppUrlSerialization(this.log);

  final NavigationLog log;

  /// Адрес → дерево (вызывает пакет для адресов от платформы).
  @override
  RouteNode parse(Uri uri) {
    log.expect(NavigationEventType.url, replace: false);
    return treeFromUri(uri);
  }

  static RouteNode treeFromUri(Uri uri) {
    final segments = uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
    if (segments case ['profile', 'login']) {
      final from = uri.queryParameters['from'] ?? AppTab.profile.path;
      return _overShell(AppTab.profile, Routes.login.toNode(arguments: {'from': from}));
    }
    final tab = _tabFromSegments(segments);
    final screenSegments = tab == AppTab.home ? segments : segments.sublist(1);
    final stack = _parseTabStack(tab, screenSegments, uri.queryParameters['sort']);
    // Неизвестный адрес (и неизвестный раздел) — 404 поверх шелла.
    if (stack == null) {
      return Routes.root.toNode(children: [
        Routes.notFound.toNode(arguments: {'location': uri.toString()}),
      ]);
    }
    return Routes.root.toNode(children: [
      Routes.shell.toNode(children: [Routes.tabStack(tab).toNode(children: stack)]),
    ]);
  }

  /// Оверлей поверх шелла, в котором активна [tab].
  static RouteNode _overShell(AppTab tab, RouteNode overlay) {
    return Routes.root.toNode(children: [
      Routes.shell.toNode(children: [Routes.tabStack(tab).toNode()]),
      overlay,
    ]);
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
  static List<RouteNode>? _parseTabStack(AppTab tab, List<String> segments, String? sort) {
    final stack = <RouteNode>[Routes.tabRoot(tab).toNode()];
    for (var i = 0; i < segments.length; i++) {
      final segment = segments[i];
      final isFirstScreen = stack.length == 1;
      final hasNextSegment = i + 1 < segments.length;
      if (segment == 'product' && hasNextSegment) {
        i++; // следующий сегмент — id товара
        stack.add(Routes.product.toNode(arguments: {'id': segments[i]}));
      } else if (tab == AppTab.profile && isFirstScreen && segment == 'orders') {
        stack.add(Routes.orders.toNode());
      } else if (tab == AppTab.catalog && isFirstScreen && Category.fromSlug(segment) != null) {
        stack.add(
          Routes.category.toNode(
            arguments: {'category': segment},
            extra: {'sort': Sort.fromQuery(sort).query},
          ),
        );
      } else {
        return null;
      }
    }
    return stack;
  }

  /// Дерево → адрес (вызывает пакет, чтобы обновить строку браузера).
  @override
  Uri convert(RouteNode node) => uriFromTree(node);

  /// Дерево → адрес: оверлей или стопка активной вкладки.
  static Uri uriFromTree(RouteNode node) {
    final top = node.children.last;
    if (top.route == Routes.login) {
      return Uri(path: _loginPath, queryParameters: {'from': top.arguments['from']});
    }
    if (top.route == Routes.notFound) return Uri.parse(top.arguments['location'] ?? '/');
    final tab = activeTab(node);
    final path = StringBuffer(tab == AppTab.home ? '' : tab.path);
    String? sortQuery;
    final stack = node.findByRoute(Routes.tabStack(tab))?.children ?? const <RouteNode>[];
    for (final screen in stack.skip(1)) {
      if (screen.route == Routes.category) {
        path.write('/${screen.arguments['category']}');
        final sort = Sort.fromQuery(screen.extra['sort'] as String?);
        if (sort != Sort.popular) sortQuery = sort.query;
      } else if (screen.route == Routes.product) {
        path.write('/product/${screen.arguments['id']}');
      } else if (screen.route == Routes.orders) {
        path.write('/orders');
      }
    }
    return Uri(
      path: path.isEmpty ? '/' : path.toString(),
      queryParameters: sortQuery == null ? null : {'sort': sortQuery},
    );
  }
}

// Приложение ──

/// Приложение на yx_navigation.
class YxNavigationApp extends StatefulWidget {
  const YxNavigationApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<YxNavigationApp> createState() => _YxNavigationAppState();
}

class _YxNavigationAppState extends State<YxNavigationApp> {
  late final Session _session = widget.dependencies.session;
  late final AppSchema _schema = AppSchema(_session, _log);
  late final _serialization = AppUrlSerialization(_log);
  final _guardSync = GuardSync();

  // Business Logic First: менеджер создаём сами — так можно отдать ему GuardSync.
  // Свой менеджер НЕ получает guard'ы схемы автоматически — передаём buildGuards().
  late final RouteNodeStateManager _manager = RouteNodeStateManager(
    routeNode: initialTree(),
    routeNodeGuard: GuardConfiguration(
      guards: _schema.buildGuards(),
      redirectGuard: const RedirectRouteNodeGuard(), // по умолчанию лимита редиректов нет
    ),
    guardSync: _guardSync,
  );

  late final YxRouterConfig _config = _schema.build(
    stateManagerConfiguration: StateManagerConfiguration(stateManager: _manager),
    routerConfiguration: RouterConfiguration(serialization: _serialization),
  );

  /// Дерево менеджера как Listenable — для бейджа и вкладки «Навигация».
  late final _tree = ValueNotifier<RouteNode>(_manager.state);
  late final StreamSubscription<RouteNode> _treeSubscription;
  late final _YxNavigation _navigation;
  late final NavigationRecorder _recorder;

  NavigationLog get _log => widget.dependencies.navigationLog;

  void _recheckGuards() => _guardSync.sync(const GuardSyncReason(message: 'session'));

  @override
  void initState() {
    super.initState();
    _session.addListener(_recheckGuards);
    _treeSubscription = _manager.stream.listen((tree) => _tree.value = tree);
    _navigation = _YxNavigation(_manager, _tree, _log);
    _recorder = NavigationRecorder(navigation: _navigation, log: _log);
  }

  @override
  void dispose() {
    _recorder.dispose();
    _session.removeListener(_recheckGuards);
    unawaited(_treeSubscription.cancel());
    _tree.dispose();
    unawaited(_config.dispose());
    unawaited(_manager.close());
    unawaited(_guardSync.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: widget.dependencies,
      child: NavigationProvider(
        navigation: _navigation,
        child: CupertinoApp.router(
          title: 'MyShop · yx_navigation',
          debugShowCheckedModeBanner: false,
          // yx_navigation: Router восстанавливает только адрес (наш сериализатор пишет URL) → видимая вкладка;
          // фоновые вкладки и выбор на карточке — нет. Проверено в state_restoration_test.
          restorationScopeId: 'app',
          builder: buildAppChrome, // тема и бейдж «где мы»
          routerConfig: _config,
        ),
      ),
    );
  }
}

/// Действия экранов — мутации дерева через менеджер: синхронно, без await.
class _YxNavigation extends AppNavigation {
  const _YxNavigation(this.manager, this._tree, this._log);

  final RouteNodeStateManager manager;
  final ValueListenable<RouteNode> _tree;
  final NavigationLog _log;

  @override
  NavigationKind get kind => NavigationKind.yxNavigation;

  @override
  Listenable get routeChanges => _tree;

  @override
  RouteSnapshot get currentRoute {
    final tree = manager.state;
    final stack = tree.findByRoute(Routes.tabStack(activeTab(tree)));
    return RouteSnapshot(
      location: AppUrlSerialization.uriFromTree(tree).toString(),
      stackDepth: stack?.children.length ?? 1,
    );
  }

  @override
  Map<String, String> get currentScreenParams {
    final screen = _visibleScreen(manager.state);
    if (screen == null) return const {};
    return {
      ...screen.arguments,
      for (final MapEntry(:key, :value) in screen.extra.entries) key: '$value',
    };
  }

  /// Верхний видимый узел: оверлей (логин, 404) или верх стопки активной вкладки.
  static RouteNode? _visibleScreen(RouteNode tree) {
    final top = tree.children.lastOrNull;
    if (top == null || top.route != Routes.shell) return top;
    return tree.findByRoute(Routes.tabStack(activeTab(tree)))?.children.lastOrNull;
  }

  @override
  List<NavigationDebugNode> get debugTree => [_debugNode(manager.state, isActive: true)];

  /// Узел RouteNode; видимая ветка — всегда последний ребёнок (так устроены и стопки, и indexedStack).
  static NavigationDebugNode _debugNode(RouteNode node, {required bool isActive}) {
    return NavigationDebugNode(
      node.route.id,
      detail: describeParams({...node.arguments, ...node.extra}),
      isActive: isActive,
      children: [
        for (final child in node.children)
          _debugNode(child, isActive: isActive && child == node.children.last),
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
    manager.mutate((_) => AppUrlSerialization.treeFromUri(Uri.parse(location)));
  }

  /// Стопка активной вкладки внутри мутируемого дерева.
  static MutableRouteNode _activeTabStack(MutableRouteNode tree) =>
      tree.findByRoute(Routes.tabStack(activeTab(tree)))!;

  @override
  void openTab(BuildContext context, AppTab tab) {
    _log.expect(NavigationEventType.tab);
    manager.mutate((tree) {
      final shell = tree.findByRoute(Routes.shell)!;
      final stack = shell.findByRoute(Routes.tabStack(tab), recursive: false)!;
      final isRepeatedTap = activeTab(tree) == tab;
      if (isRepeatedTap) {
        stack.removeUntil((node) => node.route == Routes.tabRoot(tab), recursive: false);
      }
      shell.addOrMoveToEnd(stack); // активная вкладка = последний ребёнок
      return tree..removeWhere((node) => node.route == Routes.notFound, recursive: false);
    });
  }

  @override
  void openCategory(BuildContext context, Category category, {Sort sort = Sort.popular}) =>
      _go('/catalog/${category.slug}?sort=${sort.query}');

  /// sort лежит в extra — ключ страницы не меняется, раздел обновится на месте.
  @override
  void changeSort(BuildContext context, Category category, Sort sort) {
    _log.expect(NavigationEventType.replace);
    manager.mutate((tree) {
      _activeTabStack(tree)
          .children
          .lastWhere(
            (node) => node.route == Routes.category && node.arguments['category'] == category.slug,
          )
          .setExtra({'sort': sort.query});
      return tree;
    });
  }

  /// push в текущую вкладку. Тот же товар уже в стопке — переносим наверх:
  /// одинаковые id + arguments = одинаковые ключи страниц = assert в Navigator.
  @override
  void openProduct(BuildContext context, String id, {Product? preview}) {
    _log.expect(NavigationEventType.push);
    manager.mutate((tree) {
      bool isSameProduct(RouteNode node) =>
          node.route == Routes.product && node.arguments['id'] == id;
      final product = Routes.product.toNode(arguments: {'id': id}, extra: {'preview': ?preview});
      _activeTabStack(tree)
        ..removeWhere(isSameProduct, recursive: false)
        ..add(product);
      return tree;
    });
  }

  /// Без context — родной стиль yx: менеджер состояния живёт вне дерева, зовём mutate. Ведём по адресу.
  @override
  void openProductFromOutside(String id) => _go('/product/$id');

  /// Проверки нет — OrdersGuard сам отправит на логин.
  @override
  void openOrders(BuildContext context) => _go(_ordersPath);

  @override
  void openLogin(BuildContext context, {String? from}) {
    final query = {'from': from ?? AppTab.profile.path};
    _go(Uri(path: _loginPath, queryParameters: query).toString());
  }

  @override
  void finishLogin(BuildContext context, {String? from}) => _go(from ?? AppTab.profile.path);

  /// navigatorOf(context) — контроллер ближайшего outlet: у логина это корень, у товара — вкладка.
  /// Снаружи вкладок (шелл) снимать нечего — тогда снимаем верх активной вкладки.
  @override
  void back(BuildContext context) {
    _log.expect(NavigationEventType.back);
    final nearest = YxNavigation.navigatorOf(context, listen: false);
    if (nearest.canPop()) return nearest.maybePop();
    manager.mutate((tree) {
      final stack = _activeTabStack(tree);
      if (stack.children.length > 1) stack.removeLast();
      return tree;
    });
  }
}
