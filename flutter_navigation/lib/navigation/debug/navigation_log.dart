// Журнал навигации для вкладки «Навигация».
//   • NavigationLog — последние события, новые сверху; живёт в AppDependencies;
//   • действие заранее говорит, что сейчас будет (expect: push, go, back…);
//   • NavigationRecorder слушает навигацию и на каждую смену места пишет событие «откуда → куда».
import 'package:flutter/foundation.dart';

import '../../shop/navigation.dart';

/// Что произошло в навигации.
enum NavigationEventType {
  push('push'),
  pop('pop'),
  replace('replace'),
  go('go'),
  redirect('guard'),
  back('назад'),
  url('адрес извне'),
  tab('вкладка'),
  change('изменение');

  const NavigationEventType(this.label);

  final String label;
}

/// Одно событие журнала: когда, что, откуда → куда, глубина стопки после.
@immutable
class NavigationEvent {
  const NavigationEvent({
    required this.type,
    required this.time,
    required this.from,
    required this.to,
    this.stackDepth,
    this.detail,
  });

  final NavigationEventType type;
  final DateTime time;
  final String from;
  final String to;
  final int? stackDepth;

  /// Пояснение: имя маршрута, причина редиректа.
  final String? detail;
}

/// Последние события навигации, новые — первыми.
class NavigationLog extends ValueNotifier<List<NavigationEvent>> {
  NavigationLog() : super(const []);

  static const maxEvents = 50;

  NavigationEventType? _expected;

  void add(NavigationEvent event) {
    value = [event, ...value.take(maxEvents - 1)];
  }

  /// Записать событие, которое не меняет место само по себе (например, решение guard'а).
  void note(NavigationEventType type, {required String from, required String to, String? detail}) {
    add(NavigationEvent(type: type, time: DateTime.now(), from: from, to: to, detail: detail));
  }

  /// Следующая смена места — это [type]. [replace]: false — не перебивать уже ожидаемое.
  void expect(NavigationEventType type, {bool replace = true}) {
    if (replace || _expected == null) _expected = type;
  }

  /// Забрать ожидаемый тип события (или null, если никто ничего не обещал).
  NavigationEventType? takeExpected() {
    final expected = _expected;
    _expected = null;
    return expected;
  }

  void clear() {
    _expected = null;
    value = const [];
  }
}

/// Слушает навигацию и пишет в журнал каждую смену адреса или глубины стопки.
class NavigationRecorder {
  NavigationRecorder({required this.navigation, required this.log}) {
    _last = navigation.currentRoute;
    navigation.routeChanges?.addListener(_onRouteChanged);
  }

  final AppNavigation navigation;
  final NavigationLog log;
  RouteSnapshot? _last;

  void _onRouteChanged() {
    final current = navigation.currentRoute;
    if (current == null || _isSamePlace(current, _last)) return;
    log.add(
      NavigationEvent(
        type: log.takeExpected() ?? NavigationEventType.change,
        time: DateTime.now(),
        from: _last?.location ?? '—',
        to: current.location,
        stackDepth: current.stackDepth,
      ),
    );
    _last = current;
  }

  static bool _isSamePlace(RouteSnapshot current, RouteSnapshot? previous) =>
      previous != null &&
      previous.location == current.location &&
      previous.stackDepth == current.stackDepth;

  void dispose() => navigation.routeChanges?.removeListener(_onRouteChanged);
}
