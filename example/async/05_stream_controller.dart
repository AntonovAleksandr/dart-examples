//   • StreamController — поток, в который пишем сами: sink.add;
//   • map и where — преобразовать и отфильтровать поток;
//   • close — сообщить слушателю, что значений больше не будет;
//   • broadcast-контроллер — несколько слушателей;
//   • обратный отсчёт до дропа.

import 'dart:async';

Future<void> main() async {
  // StreamController ──
  // sink — вход, stream — выход.
  final cart = StreamController<String>();
  cart.stream.listen(
    (item) => print('В корзине: $item'),
    onDone: () => print('Корзина закрыта'),
  );
  cart.sink.add('Худи');
  cart.sink.add('Кепка');
  await cart.close();

  // map и where ──
  final prices = StreamController<int>();
  prices.stream
      .where((price) => price < 5000)
      .map((price) => 'До 5000: $price ₽')
      .listen(print);
  prices.sink
    ..add(3900)
    ..add(12000)
    ..add(4500);
  await prices.close();

  // broadcast ──
  final sale = StreamController<String>.broadcast();
  sale.stream.listen((news) => print('Каталог: $news'));
  sale.stream.listen((news) => print('Корзина: $news'));
  sale.sink.add('Скидка 20%');
  await sale.close();

  // Обратный отсчёт до дропа ──
  await for (final left in dropCountdown(3)) {
    print(left > 0 ? 'До дропа: $left с' : 'Дроп открыт!');
  }
}

Stream<int> dropCountdown(int seconds) {
  final controller = StreamController<int>();
  var left = seconds;
  controller.sink.add(left);
  Timer.periodic(const Duration(seconds: 1), (timer) {
    left--;
    controller.sink.add(left);
    if (left == 0) {
      timer.cancel();
      controller.close();
    }
  });
  return controller.stream;
}
