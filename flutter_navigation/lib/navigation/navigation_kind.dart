// Пять подходов к навигации — для переключателя, бейджа и вкладки «Навигация».

/// Подход к навигации: имя, идея одной строкой и путь данных от адреса до экрана.
enum NavigationKind {
  navigator(
    environmentName: 'navigator',
    title: 'Navigator 1.0',
    idea: 'push / pop: стопку меняем командами',
    pipeline: ['вызов', 'Navigator.push', 'стопка'],
  ),
  routerApi(
    environmentName: 'router',
    title: 'Navigator 2.0',
    idea: 'стопка = f(состояние): парсер и делегат руками',
    pipeline: ['адрес', 'Parser', 'AppLocation', 'Delegate', 'pages'],
  ),
  autoRoute(
    environmentName: 'auto_route',
    title: 'auto_route',
    idea: 'таблица маршрутов + кодогенерация, guard на маршруте',
    pipeline: ['адрес', 'matcher', 'дерево маршрутов', 'AutoTabsRouter'],
  ),
  octopus(
    environmentName: 'octopus',
    title: 'octopus',
    idea: 'навигация — дерево узлов, адрес — кодек над ним',
    pipeline: ['адрес ⇄ codec', 'дерево узлов', 'guards'],
  ),
  yxNavigation(
    environmentName: 'yx',
    title: 'yx_navigation',
    idea: 'дерево RouteNode + схема, навигация без BuildContext',
    pipeline: ['mutate', 'guards', 'RouteNode', 'schema', 'виджеты'],
  );

  const NavigationKind({
    required this.environmentName,
    required this.title,
    required this.idea,
    required this.pipeline,
  });

  /// Значение для `--dart-define=NAV=…`.
  final String environmentName;
  final String title;
  final String idea;
  final List<String> pipeline;

  /// Подход из `--dart-define=NAV=navigator|router|auto_route|octopus|yx`; по умолчанию — auto_route.
  static NavigationKind fromEnvironment() {
    const requested = String.fromEnvironment('NAV');
    for (final kind in values) {
      if (kind.environmentName == requested) return kind;
    }
    return autoRoute;
  }
}
