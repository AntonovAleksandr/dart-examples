// Запуск: flutter run -t lib/main_router.dart
// Шаг 2 из 5 — Navigator 2.0: RouterDelegate + RouteInformationParser руками, механизм go.
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'navigation/step2_router_api/router_app.dart';
import 'shop/app_scope.dart';

void main() {
  usePathUrlStrategy(); // веб: /catalog/dresses вместо /#/catalog/dresses
  runApp(RouterApp(dependencies: AppDependencies()));
}
