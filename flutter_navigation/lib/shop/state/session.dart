// Сессия — второй способ:
//   • состояние в ChangeNotifier (живёт вне дерева — его слушают и роутеры: guard, redirect);
//   • InheritedNotifier сам будит подписчиков на каждый notifyListeners().
import 'package:flutter/widgets.dart';

/// Кто вошёл в приложение. Живёт вне дерева виджетов — её слушают и guard'ы роутеров.
class Session extends ChangeNotifier {
  static const _guestName = 'Гость';

  String? _name;

  String? get name => _name;

  bool get isSignedIn => _name != null;

  void signIn(String name) {
    final trimmed = name.trim();
    _name = trimmed.isEmpty ? _guestName : trimmed;
    notifyListeners();
  }

  void signOut() {
    _name = null;
    notifyListeners();
  }
}

/// Раздаёт сессию вниз по дереву: `of` — с подпиской, `read` — без.
class SessionScope extends InheritedNotifier<Session> {
  const SessionScope({super.key, required Session session, required super.child}) : super(notifier: session);

  static Session of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionScope>()!.notifier!;

  static Session read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<SessionScope>()!.notifier!;
}
