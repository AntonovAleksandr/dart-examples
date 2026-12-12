//   • catchError — ошибка в цепочке then;
//   • try/catch — ошибка при await;
//   • Future.wait — несколько Future параллельно;
//   • timeout — не ждать дольше заданного.

import 'dart:async';

Future<void> main() async {
  // catchError ──
  await fetchPrice('худи')
      .then((price) => print('Цена: $price'))
      .catchError((Object e) => print('catchError: $e'));

  // try/catch с await ──
  try {
    final price = await fetchPrice('худи');
    print('Цена: $price');
  } catch (e) {
    print('try/catch: $e');
  }

  // Future.wait ──
  // запросы идут одновременно: общее время — как у самого долгого.
  final watch = Stopwatch()..start();
  final results = await Future.wait([
    load('каталог', 300),
    load('баннеры', 500),
    load('корзина', 200),
  ]);
  print('$results за ${watch.elapsedMilliseconds} мс');

  // timeout ──
  try {
    await load('медленный сервер', 2000).timeout(const Duration(seconds: 1));
  } on TimeoutException {
    print('timeout: не дождались');
  }
}

Future<int> fetchPrice(String item) async {
  await Future.delayed(const Duration(milliseconds: 300));
  throw Exception('нет связи');
}

Future<String> load(String what, int ms) =>
    Future.delayed(Duration(milliseconds: ms), () => what);
