// Запуск: flutter run -t lib/main_yx_navigation.dart
// Шаг 5 из 5 — yx_navigation (бонус): дерево RouteNode, схема, guards.
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'navigation/step5_yx_navigation/yx_navigation_app.dart';
import 'shop/app_scope.dart';

void main() {
  usePathUrlStrategy(); // веб: /catalog/dresses вместо /#/catalog/dresses
  runApp(YxNavigationApp(dependencies: AppDependencies()));
}
