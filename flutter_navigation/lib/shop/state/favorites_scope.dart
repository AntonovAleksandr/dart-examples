// Избранное — классическая пара:
//   • StatefulWidget хранит состояние и умеет его менять (setState);
//   • InheritedWidget раздаёт снимок состояния вниз по дереву;
//   • `of(context)` подписывает виджет на изменения, `read(context)` — нет (для кнопок и колбэков).
import 'package:flutter/widgets.dart';

/// Хранит избранное и раздаёт его вниз по дереву.
class FavoritesScope extends StatefulWidget {
  const FavoritesScope({super.key, required this.child, this.initial = const {}});

  final Widget child;
  final Set<String> initial;

  /// Подписка: виджет перестроится, когда избранное изменится.
  static FavoritesState of(BuildContext context) => _scope(context, listen: true).state;

  /// Без подписки: взять методы (toggle) и не перестраиваться.
  static FavoritesState read(BuildContext context) => _scope(context, listen: false).state;

  static _FavoritesInherited _scope(BuildContext context, {required bool listen}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<_FavoritesInherited>()
        : context.getInheritedWidgetOfExactType<_FavoritesInherited>();
    assert(scope != null, 'Нет FavoritesScope выше по дереву');
    return scope!;
  }

  @override
  State<FavoritesScope> createState() => FavoritesState();
}

/// Состояние избранного: id товаров и метод toggle.
class FavoritesState extends State<FavoritesScope> {
  late Set<String> _ids = {...widget.initial};

  Set<String> get ids => _ids;

  bool contains(String id) => _ids.contains(id);

  void toggle(String id) {
    // Новый Set, а не правка старого: иначе updateShouldNotify сравнит объект сам с собой.
    final updated = {..._ids};
    if (updated.contains(id)) {
      updated.remove(id);
    } else {
      updated.add(id);
    }
    setState(() => _ids = updated);
  }

  @override
  Widget build(BuildContext context) => _FavoritesInherited(state: this, ids: _ids, child: widget.child);
}

class _FavoritesInherited extends InheritedWidget {
  const _FavoritesInherited({required this.state, required this.ids, required super.child});

  final FavoritesState state;
  final Set<String> ids;

  /// Решает, будить ли подписчиков. Сравниваем снимки, а не state — он один и тот же.
  @override
  bool updateShouldNotify(_FavoritesInherited old) => !identical(old.ids, ids);
}
