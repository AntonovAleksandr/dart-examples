import 'package:flutter_navigation/navigation/step4_octopus/octopus_app.dart';
import 'package:flutter_test/flutter_test.dart';

import 'shop_flow.dart';

void main() {
  testWidgets('octopus: вкладки, go/push, sort на месте, guard, 404, инспектор', (tester) async {
    final dependencies = testDependencies();
    await runShopFlow(tester, dependencies, OctopusApp(dependencies: dependencies));
  });
}
