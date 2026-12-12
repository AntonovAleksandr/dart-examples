// Пять подходов к навигации — для переключателя, бейджа и вкладки «Навигация».

/// Подход к навигации: имя, идея одной строкой и путь данных от адреса до экрана.
enum NavigationKind {
  navigator(
    environmentName: 'navigator',
    title: 'Navigator 1.0',
    idea: 'push / pop: стопку меняем командами',
    pipeline: ['вызов', 'Navigator.push', 'стопка'],
    survivesReload: 'Адреса нет: F5 и ссылка открывают главную, всё остальное теряется.',
    survivesProcessDeath: 'Да: restorablePushNamed + вкладка в RestorableEnum — все стопки; '
        'размер и цвет на карточке — Restorable.',
  ),
  routerApi(
    environmentName: 'router',
    title: 'Navigator 2.0',
    idea: 'стопка = f(состояние): парсер и делегат руками',
    pipeline: ['адрес', 'Parser', 'AppLocation', 'Delegate', 'pages'],
    survivesReload: 'Только адрес: видимая вкладка, её стопка, ?sort, id. '
        'Назад/вперёд браузера — ещё и стопки всех вкладок (history.state).',
    survivesProcessDeath: 'Да: Router восстанавливает RouteInformation (адрес + state) — все стопки; '
        'размер и цвет — Restorable на странице.',
  ),
  autoRoute(
    environmentName: 'auto_route',
    title: 'auto_route',
    idea: 'таблица маршрутов + кодогенерация, guard на маршруте',
    pipeline: ['адрес', 'matcher', 'дерево маршрутов', 'AutoTabsRouter'],
    survivesReload: 'Только адрес: видимая вкладка и её стопка (без ?sort у товара).',
    survivesProcessDeath: 'Частично: адрес → видимая стопка, размер и цвет — да; фоновые вкладки — нет.',
  ),
  octopus(
    environmentName: 'octopus',
    title: 'octopus',
    idea: 'навигация — дерево узлов, адрес — кодек над ним',
    pipeline: ['адрес ⇄ codec', 'дерево узлов', 'guards'],
    survivesReload: 'Только адрес. Назад/вперёд браузера — всё дерево из history.state.',
    survivesProcessDeath: 'Частично: адрес → видимая стопка; фоновые вкладки, размер и цвет — нет.',
  ),
  yxNavigation(
    environmentName: 'yx',
    title: 'yx_navigation',
    idea: 'дерево RouteNode + схема, навигация без BuildContext',
    pipeline: ['mutate', 'guards', 'RouteNode', 'schema', 'виджеты'],
    survivesReload: 'Только адрес: видимая вкладка и её стопка.',
    survivesProcessDeath: 'Частично: адрес → видимая стопка; фоновые вкладки, размер и цвет — нет.',
  );

  const NavigationKind({
    required this.environmentName,
    required this.title,
    required this.idea,
    required this.pipeline,
    required this.survivesReload,
    required this.survivesProcessDeath,
  });

  /// Значение для `--dart-define=NAV=…`.
  final String environmentName;
  final String title;
  final String idea;
  final List<String> pipeline;

  /// Что останется после F5 или открытия по ссылке (проверено в тестах и по коду пакетов).
  final String survivesReload;

  /// Что вернётся после смерти процесса (см. test/state_restoration_test.dart).
  final String survivesProcessDeath;

  /// Смена вкладки одинакова для всех: вкладки живут в IndexedStack.
  static const survivesTabSwitch = 'Всё: вкладки живут в IndexedStack — стопки, прокрутка, выбор размера целы.';

  /// Что не переживает F5 нигде: объекты в памяти.
  static const lostOnReload = 'Превью-объект товара и выбранный размер в адрес не попадают — после F5 их нет.';

  /// Подход из `--dart-define=NAV=navigator|router|auto_route|octopus|yx`; по умолчанию — auto_route.
  static NavigationKind fromEnvironment() {
    const requested = String.fromEnvironment('NAV');
    for (final kind in values) {
      if (kind.environmentName == requested) return kind;
    }
    return autoRoute;
  }
}
