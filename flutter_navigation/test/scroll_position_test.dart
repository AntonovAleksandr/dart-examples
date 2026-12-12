// Позиция прокрутки во всех пяти подходах: переживает смену вкладки и смену раскладки (узкий ↔ широкий).
//   • вкладки живут в IndexedStack — их маршруты не уничтожаются;
//   • раскладку меняет AppShell, а GlobalKey переносит вкладки без пересоздания.
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_navigation/navigation/navigation_switcher.dart';
import 'package:flutter_navigation/shop/navigation.dart';
import 'package:flutter_navigation/shop/screens/catalog_screens.dart';
import 'package:flutter_navigation/shop/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shop_flow.dart';

void main() {
  testWidgets('прокрутка каталога переживает смену вкладки и раскладки', (tester) async {
    const wide = Size(1280, 900);
    const narrow = Size(500, 900);
    tester.view
      ..physicalSize = wide
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }

    BuildContext shell() => tester.element(find.byType(AppShell, skipOffstage: false));
    double catalogOffset() {
      final scrollable = find.descendant(of: find.byType(CatalogScreen), matching: find.byType(Scrollable));
      return tester.state<ScrollableState>(scrollable.first).position.pixels;
    }

    await tester.pumpWidget(
      NavigationSwitcher(initialKind: NavigationKind.navigator, dependencies: testDependencies()),
    );
    await settle();

    for (final kind in NavigationKind.values) {
      tester.view.physicalSize = wide;
      NavigationSwitcherScope.maybeOf(shell())!.switchTo(kind);
      await settle();
      shell().navigation.openTab(AppTab.catalog);
      await settle();
      await tester.drag(find.byType(CatalogScreen), const Offset(0, -300));
      await settle();
      final scrolled = catalogOffset();
      expect(scrolled, greaterThan(0), reason: kind.title);

      shell().navigation.openTab(AppTab.home);
      await settle();
      shell().navigation.openTab(AppTab.catalog);
      await settle();
      expect(catalogOffset(), scrolled, reason: '${kind.title}: смена вкладки');

      tester.view.physicalSize = narrow;
      await settle();
      expect(catalogOffset(), scrolled, reason: '${kind.title}: смена раскладки');
    }

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
