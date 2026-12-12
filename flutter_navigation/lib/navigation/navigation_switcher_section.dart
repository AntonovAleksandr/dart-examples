// Смена подхода к навигации на лету — для лекции.
//   • NavigationSwitcherScope — текущий подход и switchTo; его ставит NavigationSwitcher (lib/main.dart);
//   • NavigationSwitcherSection — группа для профиля: пять подходов, галочка у текущего.
// Файл не знает о самих реализациях — экраны могут импортировать его без циклов.
import 'package:cupertino_ui/cupertino_ui.dart';

import '../core/theme.dart';
import '../core/ui.dart';
import 'navigation_kind.dart';

/// Текущий подход к навигации и способ его сменить.
class NavigationSwitcherScope extends InheritedWidget {
  const NavigationSwitcherScope({
    super.key,
    required this.kind,
    required this.switchTo,
    required super.child,
  });

  final NavigationKind kind;
  final ValueChanged<NavigationKind> switchTo;

  /// null — приложение запущено без переключателя (lib/main_*.dart).
  static NavigationSwitcherScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NavigationSwitcherScope>();

  @override
  bool updateShouldNotify(NavigationSwitcherScope oldWidget) => oldWidget.kind != kind;
}

/// Группа «Для лекции · навигация»: пять подходов, галочка у текущего, тап — переключиться.
/// Без переключателя (lib/main_*.dart) — пусто.
class NavigationSwitcherSection extends StatelessWidget {
  const NavigationSwitcherSection({super.key});

  @override
  Widget build(BuildContext context) {
    final switcher = NavigationSwitcherScope.maybeOf(context);
    if (switcher == null) return const SizedBox.shrink();
    return SettingsGroup(
      title: 'Для лекции · навигация',
      children: [
        for (final kind in NavigationKind.values)
          CupertinoListTile(
            title: Text(kind.title),
            subtitle: Text(kind.idea),
            trailing: kind == switcher.kind
                ? Icon(CupertinoIcons.checkmark_alt, color: context.palette.accent)
                : null,
            onTap: () => switcher.switchTo(kind),
          ),
      ],
    );
  }
}
