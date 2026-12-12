import 'package:flutter/foundation.dart';

/// Узел дерева состояния навигации для инспектора: стопка, вкладка, страница, узел роутера.
@immutable
class NavigationDebugNode {
  const NavigationDebugNode(
    this.label, {
    this.detail = '',
    this.children = const [],
    this.isActive = false,
  });

  /// Имя: маршрут, ключ страницы, id узла.
  final String label;

  /// Параметры и прочие подробности одной строкой.
  final String detail;

  final List<NavigationDebugNode> children;

  /// Ветка, которую сейчас видно на экране, — инспектор выделит её акцентом.
  final bool isActive;
}

/// `{id: 5, sort: price, from: null}` → `id=5 · sort=price` (пустые значения пропускаем).
String describeParams(Map<String, Object?> params) => [
      for (final MapEntry(:key, :value) in params.entries)
        if (value != null) '$key=$value',
    ].join(' · ');
