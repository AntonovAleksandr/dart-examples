// Визуальный язык MyShop = язык лекции:
//   • две палитры — тёмная (графит, как слайды) и светлая; цвета берём из `context.palette`;
//   • один акцент — голубой Flutter; зелёный — только «получилось»;
//   • моно-метки в скобках `[ каталог ]` — редакционные детали, разделители — тонкие линии;
//   • сетка 8 pt, радиусы: 12 — плитки, 16 — крупные блоки, 999 — «таблетки».
import 'package:cupertino_ui/cupertino_ui.dart';

/// Цвета одной темы. Экраны не знают, светлая она или тёмная: берут `context.palette.ink` и т. п.
@immutable
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.bg,
    required this.raised,
    required this.raisedLow,
    required this.line,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.accentDeep,
    required this.onAccent,
    required this.success,
    required this.danger,
    required this.glass,
  });

  /// Графит + голубой Flutter — как на слайдах.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    bg: Color(0xFF212121),
    raised: Color(0xFF2A2A2A),
    raisedLow: Color(0xFF262626),
    line: Color(0xFF3A3A3A),
    ink: Color(0xFFFFFFFF),
    muted: Color(0xFF9E9E9E),
    accent: Color(0xFF31B9F6),
    accentDeep: Color(0xFF4A86E8),
    onAccent: Color(0xFF0B2A3A),
    success: Color(0xFF3DDC84),
    danger: Color(0xFFFF6B6B),
    glass: Color(0xD9212121),
  );

  /// Светлая: тёплый белый фон, белые поверхности. Акцент темнее — 5:1 к белому, читается как текст.
  static const light = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFF6F6F4),
    raised: Color(0xFFFFFFFF),
    raisedLow: Color(0xFFEFEFED),
    line: Color(0xFFE0E0DC),
    ink: Color(0xFF121212),
    muted: Color(0xFF6B6B6B),
    accent: Color(0xFF0070BA),
    accentDeep: Color(0xFF0B5CAD),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF1B7F45),
    danger: Color(0xFFD93025),
    glass: Color(0xE6F6F6F4),
  );

  final Brightness brightness;

  /// Фон экрана.
  final Color bg;

  /// Поверхности: плитки, группы настроек, поля ввода.
  final Color raised;

  /// Чуть темнее поверхности: низ подложки картинки, скелетоны.
  final Color raisedLow;

  /// Тонкие разделители и рамки.
  final Color line;

  /// Основной текст и иконки.
  final Color ink;

  /// Второстепенный текст.
  final Color muted;

  final Color accent;
  final Color accentDeep;

  /// Текст на залитом акцентом фоне.
  final Color onAccent;

  final Color success;
  final Color danger;

  /// Полупрозрачный фон панелей под размытием (таб-бар, шапки, нижняя панель товара).
  final Color glass;

  bool get isDark => brightness == Brightness.dark;

  /// Подложка картинки товара: поверхность сверху, чуть темнее снизу.
  LinearGradient get imageGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [raised, raisedLow],
      );

  /// Поверхность с лёгким оттенком акцента — фон баннера скидки.
  Color get accentTint => Color.alphaBlend(accent.withValues(alpha: 0.16), raised);

  static AppPalette of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppPaletteScope>()?.palette ?? dark;
}

/// Раздаёт текущую палитру вниз по дереву (ещё один InheritedWidget).
class AppPaletteScope extends InheritedWidget {
  const AppPaletteScope({super.key, required this.palette, required super.child});

  final AppPalette palette;

  @override
  bool updateShouldNotify(AppPaletteScope oldWidget) => oldWidget.palette != palette;
}

/// `context.palette.ink`, `context.text.body` — короче, чем `AppPalette.of(context)`.
extension AppThemeContext on BuildContext {
  AppPalette get palette => AppPalette.of(this);

  AppTextStyles get text => AppTextStyles(palette);
}

/// Отступы — сетка 8 pt.
abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

/// Радиусы скругления.
abstract final class Radii {
  static const tile = 12.0;
  static const card = 16.0;
  static const pill = 999.0;
}

/// Моноширинный шрифт для меток и бейджей.
abstract final class AppFonts {
  static const mono = 'Courier';
  static const monoFallback = ['Menlo', 'Roboto Mono', 'monospace'];
}

/// Шкала шрифтов: title 34 → headline 28 → lead 20 → body 16 → muted 15 → caption 13 → label 11.
/// Цвет — из палитры, поэтому стили собираются под тему: `context.text.body`.
class AppTextStyles {
  const AppTextStyles(this.palette);

  final AppPalette palette;

  static const _tabular = [FontFeature.tabularFigures()];

  TextStyle get title => TextStyle(
        fontSize: 34,
        height: 1.08,
        fontWeight: FontWeight.w700,
        color: palette.ink,
        letterSpacing: -0.8,
      );

  TextStyle get headline => TextStyle(
        fontSize: 28,
        height: 1.12,
        fontWeight: FontWeight.w700,
        color: palette.ink,
        letterSpacing: -0.6,
      );

  TextStyle get lead => TextStyle(
        fontSize: 20,
        height: 1.2,
        fontWeight: FontWeight.w600,
        color: palette.ink,
        letterSpacing: -0.3,
      );

  TextStyle get body => TextStyle(fontSize: 16, height: 1.35, color: palette.ink);

  TextStyle get muted => TextStyle(fontSize: 15, height: 1.35, color: palette.muted);

  TextStyle get caption => TextStyle(fontSize: 13, height: 1.3, color: palette.muted);

  TextStyle get price => TextStyle(
        fontSize: 16,
        height: 1.25,
        fontWeight: FontWeight.w700,
        color: palette.ink,
        fontFeatures: _tabular,
      );

  TextStyle get priceLarge => TextStyle(
        fontSize: 28,
        height: 1.1,
        fontWeight: FontWeight.w700,
        color: palette.ink,
        letterSpacing: -0.5,
        fontFeatures: _tabular,
      );

  /// Старая цена — зачёркнута.
  TextStyle get strike => TextStyle(
        fontSize: 14,
        height: 1.25,
        color: palette.muted,
        decoration: TextDecoration.lineThrough,
        decorationColor: palette.muted,
        fontFeatures: _tabular,
      );

  TextStyle get label => TextStyle(
        fontFamily: AppFonts.mono,
        fontFamilyFallback: AppFonts.monoFallback,
        fontSize: 11,
        height: 1.3,
        letterSpacing: 1.2,
        fontWeight: FontWeight.w600,
        color: palette.muted,
      );
}

/// Тема Купертино из палитры: фон, панели, акцент, стили текста и навбара.
CupertinoThemeData buildCupertinoTheme(AppPalette palette) {
  final text = AppTextStyles(palette);
  return CupertinoThemeData(
    brightness: palette.brightness,
    primaryColor: palette.accent,
    primaryContrastingColor: palette.onAccent,
    scaffoldBackgroundColor: palette.bg,
    barBackgroundColor: palette.glass,
    textTheme: CupertinoTextThemeData(
      primaryColor: palette.accent,
      textStyle: text.body,
      // inherit: false — навбар интерполирует заголовок в кнопку «назад» при переходе (Hero),
      // а lerp стилей с разным inherit падает.
      navTitleTextStyle: TextStyle(
        inherit: false,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: palette.ink,
        letterSpacing: -0.2,
      ),
      navLargeTitleTextStyle: text.title,
    ),
  );
}
