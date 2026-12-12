// Запуск: flutter run -t lib/main_navigator.dart
// Шаг 1 из 5 — Navigator 1.0: push / pop, именованные маршруты, onGenerateRoute.
import 'package:cupertino_ui/cupertino_ui.dart';

import 'navigation/step1_navigator/navigator_app.dart';
import 'shop/app_scope.dart';

void main() => runApp(NavigatorApp(dependencies: AppDependencies()));
