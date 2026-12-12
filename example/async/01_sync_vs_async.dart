//   • синхронный код блокирует: пока он идёт, программа стоит;
//   • Future.delayed — результат придёт позже, а код идёт дальше;
//   • цепочка then и async/await делают одно и то же.

import 'dart:io';

Future<void> main() async {
  blocking();
  await notBlocking();
  await withThen();
  await withAwait();
}

// Синхронно ──
// sleep останавливает всю программу.
void blocking() {
  print('Синхронно: начали');
  sleep(const Duration(seconds: 1));
  print('Синхронно: закончили');
}

// Future.delayed ──
// строка после вызова печатается раньше результата.
Future<void> notBlocking() async {
  final future = Future.delayed(
    const Duration(seconds: 1),
    () => 'Future: готово',
  );
  print('Future: ждём и не блокируем');
  print(await future);
}

Future<String> fetchUser() =>
    Future.delayed(const Duration(milliseconds: 500), () => 'Аня');

Future<int> fetchCart(String user) =>
    Future.delayed(const Duration(milliseconds: 500), () => 3);

// Цепочка then ──
Future<void> withThen() {
  return fetchUser()
      .then((user) => fetchCart(user))
      .then((count) => print('then: в корзине $count'));
}

// async/await ──
// тот же код, но читается сверху вниз.
Future<void> withAwait() async {
  final user = await fetchUser();
  final count = await fetchCart(user);
  print('await: в корзине $count');
}
