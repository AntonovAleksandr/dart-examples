// Выбор темы: системная / светлая / тёмная.
//   • выбор — ValueNotifier в AppDependencies: живёт над роутером и переживает смену навигации;
//   • ThemeSetting — ещё один InheritedNotifier: переключили — перестроились только подписчики;
//   • AppThemeScope ставится в `builder:` CupertinoApp — там уже есть MediaQuery с яркостью системы.
import 'package:cupertino_ui/cupertino_ui.dart';

import 'theme.dart';

/// Какую тему показывать.
enum AppThemeMode {
  system('Системная'),
  light('Светлая'),
  dark('Тёмная');

  const AppThemeMode(this.title);

  final String title;
}

/// Раздаёт выбор темы вниз по дереву: `of` — с подпиской, `notifierOf` — чтобы поменять.
class ThemeSetting extends InheritedNotifier<ValueNotifier<AppThemeMode>> {
  const ThemeSetting({super.key, required ValueNotifier<AppThemeMode> mode, required super.child})
      : super(notifier: mode);

  static AppThemeMode of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ThemeSetting>()?.notifier?.value ?? AppThemeMode.system;

  static ValueNotifier<AppThemeMode> notifierOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ThemeSetting>()!.notifier!;
}

/// Палитра по выбору пользователя; «Системная» следует за яркостью ОС.
AppPalette resolvePalette(BuildContext context) {
  switch (ThemeSetting.of(context)) {
    case AppThemeMode.light:
      return AppPalette.light;
    case AppThemeMode.dark:
      return AppPalette.dark;
    case AppThemeMode.system:
      final isSystemDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
      return isSystemDark ? AppPalette.dark : AppPalette.light;
  }
}

/// Тема для всего, что ниже: палитра, CupertinoTheme и стиль текста по умолчанию.
class AppThemeScope extends StatelessWidget {
  const AppThemeScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = resolvePalette(context);
    final theme = buildCupertinoTheme(palette);
    return AppPaletteScope(
      palette: palette,
      child: CupertinoTheme(
        data: theme,
        // CupertinoApp задал стиль текста выше, по своей теме — перекрываем под выбранную.
        child: DefaultTextStyle(style: theme.textTheme.textStyle, child: child),
      ),
    );
  }
}
