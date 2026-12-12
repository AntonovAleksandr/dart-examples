// Общий сценарий для навигаций с адресами (Router API, auto_route, octopus, yx): одинаковые шаги — одинаковые адреса.
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_navigation/navigation/debug/navigation_debug_screen.dart';
import 'package:flutter_navigation/navigation/debug/navigation_log.dart';
import 'package:flutter_navigation/shop/app_scope.dart';
import 'package:flutter_navigation/shop/data/catalog_repository.dart';
import 'package:flutter_navigation/shop/model/product.dart';
import 'package:flutter_navigation/shop/navigation.dart';
import 'package:flutter_navigation/shop/screens/account_screens.dart';
import 'package:flutter_navigation/shop/screens/catalog_screens.dart';
import 'package:flutter_navigation/shop/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';

/// Зависимости без задержек сети; бейдж «где мы» включён — его текст тоже проверяем.
AppDependencies testDependencies() {
  final dependencies = AppDependencies(repository: CatalogRepository(latency: Duration.zero));
  dependencies.showRouteBadge.value = true;
  return dependencies;
}

/// Прогоняет сценарий: диплинк, вкладки, go/push, sort на месте, guard, 404, вкладка «Навигация».
Future<void> runShopFlow(WidgetTester tester, AppDependencies dependencies, Widget app) async {
  // Диплинк на старте.
  tester.platformDispatcher.defaultRouteNameTestValue = '/catalog/dresses?sort=price';
  addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
  // Широкий экран (как веб): на 800×600 с тестовым шрифтом общие экраны переполняются.
  tester.view
    ..physicalSize = const Size(1280, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  Future<void> settle() async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  BuildContext ctx() => tester.element(find.byType(AppShell, skipOffstage: false));
  NavigationActions navigation() => ctx().navigation;
  String url() {
    final router = Router.of(ctx());
    final config = router.routerDelegate.currentConfiguration;
    return router.routeInformationParser!.restoreRouteInformation(config)!.uri.toString();
  }

  Future<void> push(String location) async {
    await tester.binding.handlePushRoute(location); // адрес извне: ввод в браузере, «назад»
    await settle();
  }

  await tester.pumpWidget(app);
  await settle();
  expect(url(), '/catalog/dresses?sort=price');
  expect(find.byType(CategoryScreen), findsOneWidget);

  navigation().openProduct('5');
  await settle();
  expect(url(), '/catalog/dresses/product/5?sort=price');
  final name = navigation().name;
  expect(find.text('$name · /catalog/dresses/product/5?sort=price · стопка 3'), findsOneWidget);

  // Товар из другой вкладки — в её стопку; повтор того же товара не дублирует страницу.
  navigation().openTab(AppTab.home);
  await settle();
  expect(url(), '/');
  navigation().openProduct('7');
  await settle();
  navigation().openProduct('8');
  await settle();
  navigation().openProduct('7');
  await settle();
  expect(url(), '/product/8/product/7');

  // Вкладки хранят свои стопки.
  navigation().openTab(AppTab.catalog);
  await settle();
  expect(url(), '/catalog/dresses/product/5?sort=price');
  navigation().back();
  await settle();
  expect(url(), '/catalog/dresses?sort=price');

  // Смена сортировки — та же страница (тот же Element), новый адрес.
  final before = tester.element(find.byType(CategoryScreen));
  navigation().changeSort(Category.dresses, Sort.fresh);
  await settle();
  expect(url(), '/catalog/dresses?sort=new');
  expect(identical(tester.element(find.byType(CategoryScreen)), before), isTrue);
  expect(tester.widget<CategoryScreen>(find.byType(CategoryScreen)).sort, Sort.fresh);

  // go: раздел с главной → вкладка «Каталог», стопка из пути; главная сохранилась.
  navigation().openTab(AppTab.home);
  await settle();
  navigation().openCategory(Category.shoes);
  await settle();
  expect(url(), '/catalog/shoes');
  navigation().openTab(AppTab.home);
  await settle();
  expect(url(), '/product/8/product/7');

  // Профиль открыт всем; заказы — guard → логин с from → после входа — туда.
  navigation().openTab(AppTab.profile);
  await settle();
  expect(url(), '/profile');
  navigation().openOrders();
  await settle();
  expect(url(), '/profile/login?from=%2Fprofile%2Forders');
  expect(find.byType(LoginScreen), findsOneWidget);
  navigation().back(); // «Отмена»
  await settle();
  expect(url(), '/profile');
  navigation().openOrders();
  await settle();
  dependencies.session.signIn('Студент');
  await settle();
  tester.element(find.byType(LoginScreen)).navigation.finishLogin(from: '/profile/orders');
  await settle();
  expect(url(), '/profile/orders');
  expect(find.byType(OrdersScreen), findsOneWidget);

  // Выход — guard'ы перепроверяют текущее дерево.
  dependencies.session.signOut();
  await settle();
  expect(url(), '/profile/login?from=%2Fprofile%2Forders');

  // Адрес извне: неизвестный → 404; неверный раздел → 404; обычный — меняет только свою вкладку.
  await push('/nope');
  expect(find.byType(NotFoundScreen), findsOneWidget);
  expect(url(), '/nope');
  await push('/catalog/socks');
  expect(find.byType(NotFoundScreen), findsOneWidget);
  await push('/favorites/product/3');
  expect(url(), '/favorites/product/3');
  expect(find.byType(NotFoundScreen), findsNothing);
  navigation().openTab(AppTab.catalog);
  await settle();
  expect(url(), '/catalog/shoes');

  // Вкладка «Навигация»: инспектор текущего подхода; журнал видел guard.
  navigation().openTab(AppTab.debug);
  await settle();
  expect(url(), '/debug');
  expect(find.byType(NavigationDebugScreen), findsOneWidget);
  expect(find.text(name), findsOneWidget);
  final events = dependencies.navigationLog.value;
  expect(events.map((event) => event.type), contains(NavigationEventType.redirect));

  // Без context (пуш-уведомление): товар по адресу, как диплинк.
  final outside = NavigationProvider.of(ctx());
  outside.openProductFromOutside('11');
  await settle();
  expect(url(), '/product/11');

  // Снять дерево и дождаться таймеров репозитория (задержки, обратный отсчёт).
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 2));
}
