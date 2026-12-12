// MyShop — одно приложение, пять навигаций, переключаются на лету: Профиль → «для лекции · навигация».
//   flutter run                                       по умолчанию auto_route
//   flutter run --dart-define=NAV=router              стартовый подход: navigator | router | auto_route | octopus | yx
// Отдельные сборки одного подхода:
//   flutter run -t lib/main_navigator.dart     1. Navigator 1.0: push / pop
//   flutter run -t lib/main_router.dart        2. Navigator 2.0: Router API руками, механизм go
//   flutter run -t lib/main_auto_route.dart    3. auto_route: кодогенерация, вкладки, guard
//   flutter run -t lib/main_octopus.dart       4. octopus (бонус)
//   flutter run -t lib/main_yx_navigation.dart 5. yx_navigation (бонус)
import 'package:flutter/widgets.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'navigation/navigation_switcher.dart';

void main() {
  usePathUrlStrategy(); // веб: /catalog/dresses вместо /#/catalog/dresses
  runApp(const NavigationSwitcher());
}
