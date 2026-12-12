import 'package:flutter_navigation/navigation/step5_yx_navigation/yx_navigation_app.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shop_flow.dart';

void main() {
  testWidgets('yx_navigation: вкладки, go/push, sort на месте, guard, 404, инспектор', (tester) async {
    final dependencies = testDependencies();
    await runShopFlow(tester, dependencies, YxNavigationApp(dependencies: dependencies));
  });
}
