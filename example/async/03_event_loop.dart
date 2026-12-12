//   • синхронный код идёт первым, до любой очереди;
//   • microtask-очередь: scheduleMicrotask, Future.microtask, then у готового Future, код после await;
//   • event-очередь: Future(() …), Future.delayed, таймеры;
//   • перед каждым событием event loop опустошает microtask-очередь.

import 'dart:async';

Future<void> main() async {
  print('── Загадка 1 ──');
  puzzle1();
  await pause();

  print('── Загадка 2 ──');
  puzzle2();
  await pause();

  print('── Загадка 3 ──');
  puzzle3();
  await pause();

  print('── Загадка 4 ──');
  puzzle4();
  await pause();
}

Future<void> pause() => Future.delayed(const Duration(milliseconds: 100));

// Загадка 1: print, Future, microtask ──
void puzzle1() {
  print('A');
  Future(() => print('B'));
  scheduleMicrotask(() => print('C'));
  print('D');
}

// Загадка 2: все виды сразу ──
void puzzle2() {
  print('A');
  Future.delayed(Duration.zero, () => print('B'));
  Future(() => print('C'));
  Future.microtask(() => print('D'));
  scheduleMicrotask(() => print('E'));
  Future.value('F').then(print);
  print('G');
}

// Загадка 3: код после await ──
// await отдаёт управление, продолжение встаёт в очередь.
void puzzle3() {
  print('A');
  Future(() => print('B'));
  step();
  scheduleMicrotask(() => print('E'));
  print('F');
}

Future<void> step() async {
  print('C');
  await null;
  print('D');
}

// Загадка 4: очередь внутри очереди ──
void puzzle4() {
  Future(() {
    print('A');
    scheduleMicrotask(() => print('B'));
  });
  Future(() => print('C'));
  scheduleMicrotask(() {
    print('D');
    Future(() => print('E'));
  });
  print('F');
}
