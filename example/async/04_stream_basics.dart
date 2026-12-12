//   • Stream — много значений во времени, Future — одно;
//   • Stream.fromIterable, Stream.periodic + take;
//   • async* и yield — своя функция-поток;
//   • await for — читать поток в цикле;
//   • listen и cancel — подписка StreamSubscription;
//   • обычный поток слушают один раз, asBroadcastStream — сколько угодно.

import 'dart:async';

Future<void> main() async {
  // Stream.fromIterable ──
  await for (final size in Stream.fromIterable(['S', 'M', 'L'])) {
    print('Размер $size');
  }

  // Stream.periodic + take ──
  // periodic бесконечен: take(3) берёт три значения и закрывает поток.
  final ticks = Stream.periodic(const Duration(milliseconds: 300), (i) => i);
  await for (final tick in ticks.take(3)) {
    print('Тик $tick');
  }

  // async* и yield ──
  await for (final left in countdown(3)) {
    print('Осталось $left');
  }

  // listen и cancel ──
  final subscription = Stream.periodic(
    const Duration(milliseconds: 300),
    (i) => i,
  ).listen((tick) => print('listen: $tick'));
  await Future.delayed(const Duration(milliseconds: 1000));
  await subscription.cancel();
  print('Отписались');

  // Одна подписка ──
  // второй listen у обычного потока — StateError.
  final single = countdown(2);
  single.listen((left) => print('Первый: $left'));
  try {
    single.listen((left) => print('Второй: $left'));
  } on StateError catch (e) {
    print('Ошибка: ${e.message}');
  }
  await Future.delayed(const Duration(milliseconds: 600));

  // asBroadcastStream ──
  final broadcast = countdown(2).asBroadcastStream();
  broadcast.listen((left) => print('Каталог: $left'));
  broadcast.listen((left) => print('Корзина: $left'));
  await Future.delayed(const Duration(milliseconds: 600));
}

Stream<int> countdown(int from) async* {
  for (var i = from; i > 0; i--) {
    await Future.delayed(const Duration(milliseconds: 200));
    yield i;
  }
}
