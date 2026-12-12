// Одно запущенное приложение — пять навигаций, переключаемых на лету (Профиль → «для лекции · навигация»).
//   • зависимости и AppScope (сессия, избранное) — над переключателем, создаются один раз;
//   • выбранный подход — KeyedSubtree(key: kind): смена ключа пересоздаёт роутер целиком;
//   • вывод для лекции: состояние над роутером переживает смену роутера, а стопки экранов — нет.
import 'package:flutter/widgets.dart';

import '../shop/app_scope.dart';
import 'navigation_kind.dart';
import 'navigation_switcher_section.dart';
import 'step1_navigator/navigator_app.dart';
import 'step2_router_api/router_app.dart';
import 'step3_auto_route/auto_route_app.dart';
import 'step4_octopus/octopus_app.dart';
import 'step5_yx_navigation/yx_navigation_app.dart';

export 'navigation_kind.dart';
export 'navigation_switcher_section.dart';

/// Корень приложения с переключателем подходов к навигации.
class NavigationSwitcher extends StatefulWidget {
  const NavigationSwitcher({super.key, this.initialKind, this.dependencies});

  /// По умолчанию — из `--dart-define=NAV=…`.
  final NavigationKind? initialKind;

  /// Для тестов; по умолчанию создаются свои.
  final AppDependencies? dependencies;

  @override
  State<NavigationSwitcher> createState() => _NavigationSwitcherState();
}

class _NavigationSwitcherState extends State<NavigationSwitcher> {
  late final _dependencies = widget.dependencies ?? AppDependencies();
  late NavigationKind _kind = widget.initialKind ?? NavigationKind.fromEnvironment();

  void _switchTo(NavigationKind kind) => setState(() => _kind = kind);

  @override
  Widget build(BuildContext context) {
    // AppScope выше роутера: AppScope внутри каждого варианта увидит те же зависимости и не создаст второй.
    return AppScope(
      dependencies: _dependencies,
      child: NavigationSwitcherScope(
        kind: _kind,
        switchTo: _switchTo,
        child: KeyedSubtree(key: ValueKey(_kind), child: _buildApp(_kind)),
      ),
    );
  }

  Widget _buildApp(NavigationKind kind) {
    switch (kind) {
      case NavigationKind.navigator:
        return NavigatorApp(dependencies: _dependencies);
      case NavigationKind.routerApi:
        return RouterApp(dependencies: _dependencies);
      case NavigationKind.autoRoute:
        return AutoRouteApp(dependencies: _dependencies);
      case NavigationKind.octopus:
        return OctopusApp(dependencies: _dependencies);
      case NavigationKind.yxNavigation:
        return YxNavigationApp(dependencies: _dependencies);
    }
  }
}
