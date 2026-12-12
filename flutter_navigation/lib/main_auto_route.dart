// Запуск: flutter run -t lib/main_auto_route.dart
// Шаг 3 из 5 — auto_route: кодогенерация, вкладки, guard.
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'navigation/step3_auto_route/auto_route_app.dart';
import 'shop/app_scope.dart';

void main() {
  usePathUrlStrategy(); // веб: /catalog/dresses вместо /#/catalog/dresses
  runApp(AutoRouteApp(dependencies: AppDependencies()));
}
