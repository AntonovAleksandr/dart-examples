import 'package:flutter_navigation/navigation/step2_router_api/router_app.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shop_flow.dart';

void main() {
  testWidgets('Navigator 2.0: вкладки, go/push, sort на месте, guard, 404, инспектор', (tester) async {
    final dependencies = testDependencies();
    await runShopFlow(tester, dependencies, RouterApp(dependencies: dependencies));
  });
}
