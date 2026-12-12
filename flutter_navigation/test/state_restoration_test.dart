// Смерть процесса (Android) / выгрузка (iOS): что возвращает каждый подход после restartAndRestore.
//   • сценарий: раздел → товар 5, размер M; на главной в фоне — товар 7; активна вкладка «Каталог»;
//   • тест фиксирует факты для лекции: что восстанавливается, а что нет.
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_navigation/navigation/step1_navigator/navigator_app.dart';
import 'package:flutter_navigation/navigation/step2_router_api/router_app.dart';
import 'package:flutter_navigation/navigation/step3_auto_route/auto_route_app.dart';
import 'package:flutter_navigation/navigation/step4_octopus/octopus_app.dart';
import 'package:flutter_navigation/navigation/step5_yx_navigation/yx_navigation_app.dart';
import 'package:flutter_navigation/shop/app_scope.dart';
import 'package:flutter_navigation/shop/model/product.dart';
import 'package:flutter_navigation/shop/navigation.dart';
import 'package:flutter_navigation/shop/screens/catalog_screens.dart';
import 'package:flutter_navigation/shop/screens/home_screen.dart';
import 'package:flutter_navigation/shop/widgets/common.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shop_flow.dart';

/// Что ожидаем после восстановления.
typedef _Expected = ({bool keepsSize, bool keepsBackgroundTab});

void main() {
  final variants = <String, (Widget Function(AppDependencies), _Expected)>{
    'Navigator 1.0': ((d) => NavigatorApp(dependencies: d), (keepsSize: true, keepsBackgroundTab: true)),
    'Navigator 2.0': ((d) => RouterApp(dependencies: d), (keepsSize: true, keepsBackgroundTab: true)),
    'auto_route': ((d) => AutoRouteApp(dependencies: d), (keepsSize: true, keepsBackgroundTab: false)),
    'octopus': ((d) => OctopusApp(dependencies: d), (keepsSize: false, keepsBackgroundTab: false)),
    'yx_navigation': ((d) => YxNavigationApp(dependencies: d), (keepsSize: false, keepsBackgroundTab: false)),
  };

  for (final MapEntry(key: name, value: (buildApp, expected)) in variants.entries) {
    testWidgets('$name: восстановление после смерти процесса', (tester) async {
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
      String? selectedSize() => (tester.state(find.byType(ProductView)) as dynamic).selectedSize as String?;
      int productScreensInAllTabs() => find.byType(ProductScreen, skipOffstage: false).evaluate().length;

      await tester.pumpWidget(buildApp(testDependencies()));
      await settle();

      // Каталог → раздел → товар 5, размер M.
      shell().navigation.openTab(AppTab.catalog);
      await settle();
      tester.element(find.byType(CatalogScreen)).navigation.openCategory(Category.dresses, sort: Sort.price);
      await settle();
      tester.element(find.byType(CategoryScreen)).navigation.openProduct('5');
      await settle();
      await tester.ensureVisible(find.text('M').first);
      await tester.tap(find.text('M').first);
      await settle();
      expect(selectedSize(), 'M');

      // В фоне — главная с товаром 7; возвращаемся в каталог.
      shell().navigation.openTab(AppTab.home);
      await settle();
      tester.element(find.byType(HomeScreen)).navigation.openProduct('7');
      await settle();
      shell().navigation.openTab(AppTab.catalog);
      await settle();

      await tester.restartAndRestore();
      await settle();

      expect(tester.widget<AppShell>(find.byType(AppShell)).current, AppTab.catalog);
      expect(find.byType(ProductView), findsOneWidget, reason: 'видимая стопка вернулась');
      expect(selectedSize(), expected.keepsSize ? 'M' : isNull);
      expect(productScreensInAllTabs(), expected.keepsBackgroundTab ? 2 : 1);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }
}
