// Свой FutureBuilder.
//   • состояние запроса — sealed-класс: загрузка / данные / ошибка, `switch` проверяет все три;
//   • Future создаётся в initState, а не в build: иначе каждая перестройка шлёт новый запрос;
//   • ответ на устаревший запрос выбрасываем (быстро сменили сортировку — старый ответ не нужен);
//   • `mounted` — экран могли закрыть, пока ждали ответ.
import 'dart:async' hide AsyncError;

import 'package:flutter/widgets.dart';

/// Состояние асинхронного запроса: ровно один из трёх вариантов.
sealed class AsyncState<T> {
  const AsyncState();
}

/// Запрос ещё идёт.
final class AsyncLoading<T> extends AsyncState<T> {
  const AsyncLoading();
}

/// Запрос вернул данные.
final class AsyncData<T> extends AsyncState<T> {
  const AsyncData(this.value);

  final T value;
}

/// Запрос упал с ошибкой.
/// Имя совпадает с `AsyncError` из dart:async — там, где нужны оба, импортируйте `dart:async hide AsyncError`.
final class AsyncError<T> extends AsyncState<T> {
  const AsyncError(this.error);

  final Object error;
}

/// Строит экран по состоянию запроса: сам запускает загрузку и перезапускает её по [reloadKey].
class FutureLoader<T> extends StatefulWidget {
  const FutureLoader({
    super.key,
    required this.loadData,
    required this.builder,
    this.reloadKey,
  });

  /// Функция, а не готовый Future: виджет сам решает, когда её вызвать.
  final Future<T> Function() loadData;

  /// Поменялось значение — грузим заново (например, сортировка из адреса).
  final Object? reloadKey;

  /// `retry` — повторить запрос (кнопка «Повторить» на экране ошибки).
  final Widget Function(BuildContext context, AsyncState<T> state, VoidCallback retry) builder;

  @override
  State<FutureLoader<T>> createState() => _FutureLoaderState<T>();
}

class _FutureLoaderState<T> extends State<FutureLoader<T>> {
  AsyncState<T> _state = const AsyncLoading();

  /// Номер последнего запроса: ответ с другим номером — устаревший.
  int _latestRequest = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(FutureLoader<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloadKey != widget.reloadKey) _load();
  }

  Future<void> _load() async {
    final request = ++_latestRequest;
    setState(() => _state = const AsyncLoading());
    try {
      final value = await widget.loadData();
      if (_isStale(request)) return;
      setState(() => _state = AsyncData(value));
    } catch (error) {
      if (_isStale(request)) return;
      setState(() => _state = AsyncError(error));
    }
  }

  /// Экран закрыт или уже ушёл более новый запрос — ответ никому не нужен.
  bool _isStale(int request) => !mounted || request != _latestRequest;

  @override
  Widget build(BuildContext context) => widget.builder(context, _state, _load);
}

/// То же для Stream: подписка в initState, отписка в dispose.
/// Пропустить `cancel()` — значит слушать поток после закрытия экрана.
class StreamValueBuilder<T> extends StatefulWidget {
  const StreamValueBuilder({
    super.key,
    required this.stream,
    required this.builder,
    this.initial,
  });

  /// Функция, а не готовый Stream: подписываемся один раз, в initState.
  final Stream<T> Function() stream;

  /// Значение до первого события потока.
  final T? initial;

  final Widget Function(BuildContext context, T? value) builder;

  @override
  State<StreamValueBuilder<T>> createState() => _StreamValueBuilderState<T>();
}

class _StreamValueBuilderState<T> extends State<StreamValueBuilder<T>> {
  late T? _value = widget.initial;
  late final StreamSubscription<T> _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = widget.stream().listen(_onValue);
  }

  void _onValue(T value) => setState(() => _value = value);

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}
