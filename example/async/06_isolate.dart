//   • тяжёлое вычисление в main занимает event loop: таймеры стоят;
//   • Isolate.run — то же вычисление в отдельном изоляте, loop свободен.

import 'dart:async';
import 'dart:isolate';

Future<void> main() async {
  var ticks = 0;
  final timer = Timer.periodic(
    const Duration(milliseconds: 100),
    (_) => ticks++,
  );

  // Тяжёлое в main ──
  final inMain = heavy();
  print('В main: $inMain, тиков за это время: $ticks');

  // Isolate.run ──
  ticks = 0;
  final inIsolate = await Isolate.run(heavy);
  print('В Isolate.run: $inIsolate, тиков за это время: $ticks');

  timer.cancel();
}

int heavy() {
  var sum = 0;
  for (var i = 0; i < 300000000; i++) {
    sum += i % 7;
  }
  return sum;
}
