// Свой переход для карточки товара — одинаковый во всех пяти навигациях.
//   • появление + лёгкое увеличение, 280 мс;
//   • Navigator 1.0 — PageRouteBuilder, Router API / octopus / yx — своя Page, auto_route — CustomRoute;
//   • цена: у своего маршрута нет iOS-жеста «смахнуть назад» — он есть только у CupertinoPageRoute.
//     Поэтому свой переход — только у товара, остальные экраны остаются Cupertino.
import 'package:flutter/widgets.dart';

/// Длительность перехода к карточке товара.
const productTransitionDuration = Duration(milliseconds: 280);

/// С какого масштаба «вырастает» карточка.
const _startScale = 0.94;

/// RouteTransitionsBuilder: проявление + увеличение от [_startScale] до 1.
Widget fadeScaleTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
  return FadeTransition(
    opacity: curved,
    child: ScaleTransition(
      scale: Tween(begin: _startScale, end: 1.0).animate(curved),
      child: child,
    ),
  );
}

/// Маршрут с переходом [fadeScaleTransition] — для императивного Navigator 1.0.
PageRouteBuilder<T> fadeScaleRoute<T>({required RouteSettings settings, required Widget child}) {
  return PageRouteBuilder<T>(
    settings: settings,
    transitionDuration: productTransitionDuration,
    reverseTransitionDuration: productTransitionDuration,
    pageBuilder: (_, _, _) => child,
    transitionsBuilder: fadeScaleTransition,
  );
}

/// Страница с переходом [fadeScaleTransition] — для декларативного Navigator(pages: …).
class FadeScalePage<T> extends Page<T> {
  const FadeScalePage({
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    required this.child,
  });

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => fadeScaleRoute<T>(settings: this, child: child);
}
