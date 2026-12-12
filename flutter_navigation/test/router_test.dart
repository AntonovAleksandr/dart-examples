import 'package:flutter_navigation/navigation/step2_router_api/router_app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_navigation/shop/model/product.dart';
import 'package:flutter_navigation/shop/navigation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shop_flow.dart';

void main() {
  testWidgets('Navigator 2.0: вкладки, go/push, sort на месте, guard, 404, инспектор', (tester) async {
    final dependencies = testDependencies();
    await runShopFlow(tester, dependencies, RouterApp(dependencies: dependencies));
  });

  test('history.state: стопки всех вкладок туда и обратно', () async {
    const location = AppLocation(
      AppTab.catalog,
      stack: [CategoryPageConfig(Category.dresses, Sort.price), ProductPageConfig('5')],
      tabStacks: {
        AppTab.home: [ProductPageConfig('8'), ProductPageConfig('7')],
        AppTab.catalog: [CategoryPageConfig(Category.dresses, Sort.price), ProductPageConfig('5')],
      },
    );
    final parser = AppRouteParser();
    final information = parser.restoreRouteInformation(location);
    expect(information.uri.toString(), '/catalog/dresses/product/5?sort=price');

    final restored = await parser.parseRouteInformation(information);
    final homeKeys = [for (final page in restored.tabStacks![AppTab.home]!) page.key];
    expect(homeKeys, ['product-8', 'product-7']);
    expect(restored.stack.map((page) => page.key), ['category-dresses', 'product-5']);

    // Голый адрес (ссылка, новая вкладка) — без state: фоновые стопки не трогаем.
    final fromLink = await parser.parseRouteInformation(RouteInformation(uri: information.uri));
    expect(fromLink.tabStacks, isNull);
  });
}
