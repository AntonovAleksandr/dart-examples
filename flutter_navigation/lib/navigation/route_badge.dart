// Бейдж «где мы» — для лекции: какая навигация, какой адрес, сколько экранов в стопке.
//   • ставится через `builder:` у CupertinoApp — поверх всех маршрутов, включая логин и 404;
//   • данные даёт сама навигация: AppNavigation.routeChanges + currentRoute;
//   • включается в профиле (AppDependencies.showRouteBadge).
import 'package:cupertino_ui/cupertino_ui.dart';

import '../core/theme.dart';
import '../shop/app_scope.dart';
import '../shop/navigation.dart';
import 'debug/route_changes_builder.dart';

/// Для `CupertinoApp(builder: withRouteBadge)`: кладёт бейдж поверх приложения.
Widget withRouteBadge(BuildContext context, Widget? app) => RouteBadgeOverlay(child: app!);

/// Показывает [RouteBadge] в правом верхнем углу, пока включён переключатель в профиле.
class RouteBadgeOverlay extends StatelessWidget {
  const RouteBadgeOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final navigation = NavigationProvider.maybeOf(context);
    if (navigation == null) return child;
    // Stack — всегда, даже без бейджа: смени мы дерево над приложением, роутер создался бы заново.
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        ValueListenableBuilder(
          valueListenable: AppScope.dependenciesOf(context).showRouteBadge,
          builder: (context, isVisible, _) {
            if (!isVisible) return const SizedBox.shrink();
            return Positioned(
              top: MediaQuery.paddingOf(context).top + Space.xs,
              left: Space.s,
              right: Space.s,
              child: IgnorePointer(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: RouteBadge(navigation: navigation),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Полупрозрачная «таблетка»: `<навигация> · <адрес> · стопка N`.
class RouteBadge extends StatelessWidget {
  const RouteBadge({super.key, required this.navigation});

  final AppNavigation navigation;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: Space.xs),
      decoration: BoxDecoration(
        color: AppColors.glass,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      // Свой DefaultTextStyle: над маршрутами нет стиля текста от страниц.
      child: DefaultTextStyle(
        style: AppText.label.copyWith(color: AppColors.ink),
        child: RouteChangesBuilder(
          listenable: navigation.routeChanges,
          builder: (context) => Text(_describe(), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }

  String _describe() {
    final route = navigation.currentRoute;
    if (route == null) return navigation.name;
    return '${navigation.name} · ${route.location} · стопка ${route.stackDepth}';
  }
}
