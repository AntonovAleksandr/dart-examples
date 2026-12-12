# MyShop — навигация во Flutter

Учебное фешен-приложение к лекции «Inherited · Async · Навигация». Дизайн — Купертино, работает на вебе и
мобилке. Одни и те же экраны, пять разных навигаций: от `Navigator.push` до деревьев состояний.

## Запуск

В Android Studio откройте папку `flutter_navigation` — конфигурации запуска уже есть (`.run/`).
Из терминала:

| Шаг | Команда | Что показывает |
|---|---|---|
| 0 | `flutter run` | все пять навигаций в одном приложении: переключение на лету в Профиле («для лекции · навигация»); стартовая — `--dart-define=NAV=navigator\|router\|auto_route\|octopus\|yx` |
| 1 | `flutter run -t lib/main_navigator.dart` | Navigator 1.0: push / pop с результатом, именованные маршруты, `onGenerateRoute`, свой Navigator у каждой вкладки |
| 2 | `flutter run -t lib/main_router.dart` | Navigator 2.0 руками: `RouteInformationParser`, `RouterDelegate`, стопка = f(состояние), механизм **go** (адрес → вся стопка) против **push** |
| 3 | `flutter run -t lib/main_auto_route.dart` | auto_route: кодогенерация, `AutoTabsRouter`, `@PathParam` / `@QueryParam`, guard |
| 4 | `flutter run -t lib/main_octopus.dart` | octopus (бонус): навигация — дерево состояний, URL — кодек над деревом |
| 5 | `flutter run -t lib/main_yx_navigation.dart` | yx_navigation (бонус): дерево `RouteNode`, схема маршрутов, guards |

Веб: добавьте `-d chrome`. Без `NAV` стартует auto_route.
После правок в маршрутах auto_route: `dart run build_runner build --delete-conflicting-outputs`.

## Адреса — одинаковые во всех навигациях

| Адрес | Экран |
|---|---|
| `/` | Главная: отсчёт до дропа (Stream), новинки (Future) |
| `/product/3` | Товар из главной |
| `/catalog` | Каталог |
| `/catalog/dresses?sort=price` | Раздел: категория — в пути, сортировка — в query |
| `/catalog/dresses/product/5` | Товар внутри раздела |
| `/favorites`, `/favorites/product/3` | Избранное |
| `/profile/orders` | Заказы — только после входа (guard) |
| `/profile/login?from=/profile/orders` | Вход и возврат туда, откуда пришли |
| `/debug` | Вкладка «Навигация»: инспектор текущего подхода |
| любой другой | 404 |

## Что где

| Путь | Что внутри |
|---|---|
| `lib/core/theme.dart` | цвета и шрифты — те же, что в презентации |
| `lib/core/ui.dart` | мелкие общие виджеты: `SectionLabel`, `ThinDivider`, `isWide` |
| `lib/core/async/future_loader.dart` | свой FutureBuilder (`FutureLoader`, sealed `AsyncState`) и `StreamValueBuilder` |
| `lib/shop/app_scope.dart` | `AppDependencies` + `AppScope`: всё общее состояние — над роутером |
| `lib/shop/state/` | избранное: StatefulWidget + InheritedWidget; сессия: InheritedNotifier; подсветка перестроек |
| `lib/shop/navigation.dart` | контракт `AppNavigation`: экраны не знают, какой роутер под ними; `context.navigation.openProduct(…)` |
| `lib/shop/screens/` | экраны: главная, каталог, раздел, товар, избранное, профиль, заказы, вход, 404 |
| `lib/shop/widgets/garment_art.dart` + `garment_art/` | картинки одежды — рисуем сами, CustomPainter; по файлу на вид вещи |
| `lib/navigation/step1_navigator … step5_yx_navigation/` | пять реализаций навигации |
| `lib/navigation/navigation_switcher.dart` | переключатель подходов: один `AppScope` сверху, роутер пересоздаётся по `KeyedSubtree` |
| `lib/navigation/debug/` | вкладка «Навигация»: адрес по частям, дерево состояния роутера, журнал событий, кнопки «попробовать» |
| `lib/navigation/route_badge.dart` | бейдж «где мы» поверх приложения: подход · адрес · глубина стопки |
| `lib/navigation/product_transition.dart` | свой переход к товару во всех пяти подходах |

Приёмы, которые есть во всех пяти подходах:
- навигация без BuildContext (сервис, пуш-уведомление) — `AppNavigation.openProductFromOutside`: GlobalKey у Navigator 1.0,
  делегат у Router API, объект роутера у auto_route и octopus, `manager.mutate` у yx; кнопка на вкладке «Навигация»;
- объект + id: `openProduct(id, preview: product)` — объект для мгновенного превью, id — для диплинка и F5;
- свой переход к карточке товара (без iOS-жеста «смахнуть назад» — он есть только у Cupertino-маршрута).

Подсветка перестроек: Профиль → «Подсветка перестроек». Нажмите ♥ на товаре — вспыхнет только то, что
подписано на избранное.

Примеры по асинхронности на чистом Dart — в корне репозитория: `example/async/`.
