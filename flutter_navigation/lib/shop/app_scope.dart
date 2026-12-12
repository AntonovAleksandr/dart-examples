// Всё общее состояние приложения — над роутером, одной обёрткой.
//   • зависимости (репозиторий) — InheritedWidget без подписки;
//   • сессия — InheritedNotifier: её же слушают guard'ы роутеров;
//   • избранное — StatefulWidget + InheritedWidget;
//   • переключатель навигаций ставит AppScope над всеми роутерами — состояние переживает смену роутера.
import 'package:flutter/widgets.dart';

import '../core/theme_setting.dart';
import '../navigation/debug/navigation_log.dart';
import 'data/catalog_repository.dart';
import 'state/favorites_scope.dart';
import 'state/rebuild_highlighter.dart';
import 'state/session.dart';

/// Создаётся в main до роутера: роутеру нужна сессия для redirect/guard.
class AppDependencies {
  AppDependencies({CatalogRepository? repository}) : repository = repository ?? CatalogRepository();

  final CatalogRepository repository;
  final session = Session();

  /// Переключатель «Подсветка перестроек».
  final showRebuilds = ValueNotifier(false);

  /// Переключатель бейджа «где мы» (адрес и глубина стопки поверх экрана).
  final showRouteBadge = ValueNotifier(false);

  /// Тема: системная / светлая / тёмная. Здесь, над роутером, — переживает смену навигации.
  final themeMode = ValueNotifier(AppThemeMode.system);

  /// Журнал навигации для вкладки «Навигация». Общий: переживает смену подхода.
  final navigationLog = NavigationLog();
}

/// Кладёт зависимости, сессию, подсветку перестроек, выбор темы и избранное над деревом приложения.
class AppScope extends StatelessWidget {
  const AppScope({super.key, required this.dependencies, required this.child});

  /// Избранное при первом запуске — чтобы вкладка не была пустой на лекции.
  static const _initialFavoriteIds = {'3', '11'};

  final AppDependencies dependencies;
  final Widget child;

  static AppDependencies dependenciesOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_DependenciesProvider>()!.dependencies;

  static CatalogRepository repositoryOf(BuildContext context) => dependenciesOf(context).repository;

  @override
  Widget build(BuildContext context) {
    // Те же зависимости уже раздаёт AppScope выше (переключатель навигаций) — второй не нужен:
    // иначе у каждого роутера было бы своё избранное, и оно терялось бы при переключении.
    if (_isAlreadyProvidedAbove(context)) return child;
    return _DependenciesProvider(
      dependencies: dependencies,
      child: SessionScope(
        session: dependencies.session,
        child: RebuildHighlightSetting(
          enabled: dependencies.showRebuilds,
          child: ThemeSetting(
            mode: dependencies.themeMode,
            child: FavoritesScope(initial: _initialFavoriteIds, child: child),
          ),
        ),
      ),
    );
  }

  bool _isAlreadyProvidedAbove(BuildContext context) {
    final above = context.getInheritedWidgetOfExactType<_DependenciesProvider>();
    return identical(above?.dependencies, dependencies);
  }
}

class _DependenciesProvider extends InheritedWidget {
  const _DependenciesProvider({required this.dependencies, required super.child});

  final AppDependencies dependencies;

  @override
  bool updateShouldNotify(_DependenciesProvider oldWidget) =>
      !identical(oldWidget.dependencies, dependencies);
}
