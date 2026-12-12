// Общий `builder:` для CupertinoApp во всех пяти подходах.
//   • AppThemeScope — тема по выбору в профиле (ей нужен MediaQuery, а выше CupertinoApp его ещё нет);
//   • RouteBadgeOverlay — бейдж «где мы» поверх всех маршрутов.
import 'package:flutter/widgets.dart';

import '../core/theme_setting.dart';
import 'route_badge.dart';

/// `CupertinoApp(builder: buildAppChrome)`: тема + бейдж над Navigator / Router.
Widget buildAppChrome(BuildContext context, Widget? app) =>
    AppThemeScope(child: RouteBadgeOverlay(child: app!));
