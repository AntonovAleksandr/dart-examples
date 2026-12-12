// Переключатель навигаций: все пять подходов в одном приложении.
//   • избранное и сессия — над роутером: переживают смену подхода;
//   • в каждом подходе есть вкладка «Навигация», push из неё и бейдж «где мы»;
//   • переключение — из профиля, группа «Для лекции · навигация».
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_navigation/navigation/debug/navigation_debug_screen.dart';
import 'package:flutter_navigation/navigation/navigation_switcher.dart';
import 'package:flutter_navigation/shop/navigation.dart';
import 'package:flutter_navigation/shop/screens/account_screens.dart';
import 'package:flutter_navigation/shop/screens/product_screen.dart';
import 'package:flutter_navigation/shop/state/favorites_scope.dart';
import 'package:flutter_navigation/shop/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shop_flow.dart';

void main() {
  testWidgets('переключатель: пять подходов, избранное переживает смену роутера', (tester) async {
    tester.view
      ..physicalSize = const Size(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    BuildContext shell() => tester.element(find.byType(AppShell, skipOffstage: false));

    final dependencies = testDependencies();
    await tester.pumpWidget(
      NavigationSwitcher(initialKind: NavigationKind.navigator, dependencies: dependencies),
    );
    await settle();
    FavoritesScope.read(shell()).toggle('5');

    for (final kind in NavigationKind.values) {
      NavigationSwitcherScope.maybeOf(shell())!.switchTo(kind);
      await settle();
      expect(NavigationProvider.of(shell()).kind, kind);
      expect(FavoritesScope.read(shell()).contains('5'), isTrue, reason: kind.title);

      shell().navigation.openTab(AppTab.debug);
      await settle();
      expect(find.byType(NavigationDebugScreen), findsOneWidget, reason: kind.title);
      expect(find.text(kind.title), findsOneWidget, reason: kind.title);

      // Как кнопка «push товара 3» на вкладке: context — экран внутри стопки вкладки.
      tester.element(find.byType(NavigationDebugScreen)).navigation.openProduct('3');
      await settle();
      expect(find.byType(ProductScreen), findsOneWidget, reason: kind.title);
      expect(find.text('${kind.title} · /debug/product/3 · стопка 2'), findsOneWidget);
    }

    // Переключение из профиля — как на лекции: группа «Для лекции · навигация», тап по подходу.
    shell().navigation.openTab(AppTab.profile);
    await settle();
    final routerApiTile = find.text(NavigationKind.routerApi.title);
    final profileScroll = find.descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(routerApiTile, 200, scrollable: profileScroll.first);
    await tester.pump();
    await tester.tap(routerApiTile);
    await settle();
    expect(NavigationProvider.of(shell()).kind, NavigationKind.routerApi);

    // Снять дерево и дождаться таймеров репозитория.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
