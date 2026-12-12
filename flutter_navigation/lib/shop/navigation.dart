// Экраны не знают, какой роутер под ними.
//   • экран говорит «открой товар 42», а как — решает реализация AppNavigation;
//   • пять реализаций в lib/navigation/ — от Navigator.push до octopus и yx_navigation;
//   • одно и то же приложение, разная навигация — удобно сравнивать.
import 'package:cupertino_ui/cupertino_ui.dart';

import '../navigation/debug/navigation_debug_node.dart';
import '../navigation/navigation_kind.dart';
import 'model/product.dart';

/// Вкладки приложения: адрес корня, подпись и иконки.
enum AppTab {
  home('/', 'Главная', CupertinoIcons.house, CupertinoIcons.house_fill),
  catalog('/catalog', 'Каталог', CupertinoIcons.square_grid_2x2, CupertinoIcons.square_grid_2x2_fill),
  favorites('/favorites', 'Избранное', CupertinoIcons.heart, CupertinoIcons.heart_fill),
  profile('/profile', 'Профиль', CupertinoIcons.person, CupertinoIcons.person_fill),

  /// Инспектор навигации: как устроен текущий подход, живьём.
  debug('/debug', 'Навигация', CupertinoIcons.ant, CupertinoIcons.ant_fill);

  const AppTab(this.path, this.title, this.icon, this.activeIcon);

  final String path;
  final String title;
  final IconData icon;
  final IconData activeIcon;
}

/// Где мы сейчас: адрес и глубина стопки активной вкладки — для бейджа «где мы».
@immutable
class RouteSnapshot {
  const RouteSnapshot({required this.location, required this.stackDepth});

  final String location;

  /// Сколько экранов в стопке активной вкладки (корень вкладки — тоже экран).
  final int stackDepth;
}

/// Контракт навигации: что умеют экраны. Каждый подход в lib/navigation/ реализует его по-своему.
abstract class AppNavigation {
  const AppNavigation();

  /// Какой это подход: имя, идея, путь данных.
  NavigationKind get kind;

  /// Имя подхода — видно в профиле и в бейдже, чтобы на лекции не путать сборки.
  String get name => kind.title;

  void openTab(BuildContext context, AppTab tab);

  void openCategory(BuildContext context, Category category, {Sort sort = Sort.popular});

  /// Поменять только query-параметр `?sort=` у текущего раздела.
  void changeSort(BuildContext context, Category category, Sort sort);

  /// [preview] — объект для мгновенного превью; [id] — для диплинка и обновления страницы в вебе:
  /// после F5 объекта нет, остаётся только id из адреса.
  void openProduct(BuildContext context, String id, {Product? preview});

  /// Открыть товар без BuildContext — из сервиса или пуш-уведомления.
  void openProductFromOutside(String id) {}

  /// Закрытый экран: без входа — на логин.
  void openOrders(BuildContext context);

  void openLogin(BuildContext context, {String? from});

  /// Вход выполнен: вернуться туда, откуда нас отправили на логин.
  void finishLogin(BuildContext context, {String? from});

  void back(BuildContext context);

  /// Сигнал «стопка поменялась» — бейдж перечитает [currentRoute]. null — подход о себе не сообщает.
  Listenable? get routeChanges => null;

  /// Текущее место для бейджа «где мы».
  RouteSnapshot? get currentRoute => null;

  /// Параметры, которые получил верхний экран: category, sort, id.
  Map<String, String> get currentScreenParams => const {};

  /// Собственная модель состояния роутера — деревом, для вкладки «Навигация».
  List<NavigationDebugNode> get debugTree => const [];

  /// Умеет ли подход перейти по произвольному адресу (go).
  bool get canOpenLocation => false;

  /// go: адрес целиком задаёт вкладку и стопку.
  void openLocation(BuildContext context, String location) {}
}

/// Раздаёт реализацию навигации вниз по дереву. Она не меняется — updateShouldNotify: false.
class NavigationProvider extends InheritedWidget {
  const NavigationProvider({super.key, required this.navigation, required super.child});

  final AppNavigation navigation;

  static AppNavigation of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<NavigationProvider>()!.navigation;

  /// Без исключения, если навигации выше нет (например, над CupertinoApp).
  static AppNavigation? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<NavigationProvider>()?.navigation;

  @override
  bool updateShouldNotify(NavigationProvider oldWidget) => false;
}

/// `context.navigation.openProduct('42')` — короче и без передачи context дважды.
extension NavigationContext on BuildContext {
  NavigationActions get navigation => NavigationActions(this, NavigationProvider.of(this));
}

/// Действия навигации, уже привязанные к context.
class NavigationActions {
  const NavigationActions(this._context, this._navigation);

  final BuildContext _context;
  final AppNavigation _navigation;

  String get name => _navigation.name;

  void openTab(AppTab tab) => _navigation.openTab(_context, tab);

  void openCategory(Category category, {Sort sort = Sort.popular}) =>
      _navigation.openCategory(_context, category, sort: sort);

  void changeSort(Category category, Sort sort) => _navigation.changeSort(_context, category, sort);

  void openProduct(String id, {Product? preview}) => _navigation.openProduct(_context, id, preview: preview);

  void openOrders() => _navigation.openOrders(_context);

  void openLogin({String? from}) => _navigation.openLogin(_context, from: from);

  void finishLogin({String? from}) => _navigation.finishLogin(_context, from: from);

  void back() => _navigation.back(_context);
}
