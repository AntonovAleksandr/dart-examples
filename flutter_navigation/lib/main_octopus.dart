// Запуск: flutter run -t lib/main_octopus.dart
// Шаг 4 из 5 — octopus (бонус): состояние навигации — дерево.
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'navigation/step4_octopus/octopus_app.dart';
import 'shop/app_scope.dart';

void main() {
  usePathUrlStrategy(); // веб: /catalog/dresses вместо /#/catalog/dresses
  runApp(OctopusApp(dependencies: AppDependencies()));
}
