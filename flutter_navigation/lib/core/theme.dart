// Визуальный язык MyShop = язык лекции:
//   • графитовый фон, белый текст, серый — второстепенное;
//   • один акцент — голубой Flutter; зелёный — только «получилось»;
//   • моно-метки в скобках `[ каталог ]` — редакционные детали, разделители — тонкие линии;
//   • сетка 8 pt, радиусы: 12 — плитки, 16 — крупные блоки, 999 — «таблетки».
import 'package:cupertino_ui/cupertino_ui.dart';

/// Палитра приложения.
abstract final class AppColors {
  static const bg = Color(0xFF212121);
  static const raised = Color(0xFF2A2A2A);
  static const raisedLow = Color(0xFF262626);
  static const line = Color(0xFF3A3A3A);
  static const ink = Color(0xFFFFFFFF);
  static const muted = Color(0xFF9E9E9E);
  static const accent = Color(0xFF31B9F6);
  static const accentDeep = Color(0xFF4A86E8);
  static const success = Color(0xFF3DDC84);
  static const danger = Color(0xFFFF6B6B);

  /// Полупрозрачный фон панелей под размытием (таб-бар, шапки, нижняя панель товара).
  static const glass = Color(0xD9212121);

  /// Подложка картинки товара: чуть светлее фона, сверху вниз темнеет.
  static const imageGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [raised, raisedLow],
  );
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
abstract final class AppText {
  static const _tabular = [FontFeature.tabularFigures()];

  static const title = TextStyle(
    fontSize: 34,
    height: 1.08,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    letterSpacing: -0.8,
  );
  static const headline = TextStyle(
    fontSize: 28,
    height: 1.12,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    letterSpacing: -0.6,
  );
  static const lead = TextStyle(
    fontSize: 20,
    height: 1.2,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
    letterSpacing: -0.3,
  );
  static const body = TextStyle(fontSize: 16, height: 1.35, color: AppColors.ink);
  static const muted = TextStyle(fontSize: 15, height: 1.35, color: AppColors.muted);
  static const caption = TextStyle(fontSize: 13, height: 1.3, color: AppColors.muted);
  static const price = TextStyle(
    fontSize: 16,
    height: 1.25,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    fontFeatures: _tabular,
  );
  static const priceLarge = TextStyle(
    fontSize: 28,
    height: 1.1,
    fontWeight: FontWeight.w700,
    color: AppColors.ink,
    letterSpacing: -0.5,
    fontFeatures: _tabular,
  );

  /// Старая цена — зачёркнута.
  static const strike = TextStyle(
    fontSize: 14,
    height: 1.25,
    color: AppColors.muted,
    decoration: TextDecoration.lineThrough,
    decorationColor: AppColors.muted,
    fontFeatures: _tabular,
  );
  static const label = TextStyle(
    fontFamily: AppFonts.mono,
    fontFamilyFallback: AppFonts.monoFallback,
    fontSize: 11,
    height: 1.3,
    letterSpacing: 1.2,
    fontWeight: FontWeight.w600,
    color: AppColors.muted,
  );
}

/// Тема Купертино, собранная из токенов выше.
const appTheme = CupertinoThemeData(
  brightness: Brightness.dark,
  primaryColor: AppColors.accent,
  primaryContrastingColor: AppColors.bg,
  scaffoldBackgroundColor: AppColors.bg,
  barBackgroundColor: AppColors.glass,
  textTheme: CupertinoTextThemeData(
    primaryColor: AppColors.accent,
    textStyle: AppText.body,
    // inherit: false — навбар интерполирует заголовок в кнопку «назад» при переходе (Hero),
    // а lerp стилей с разным inherit падает.
    navTitleTextStyle: TextStyle(
      inherit: false,
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: AppColors.ink,
      letterSpacing: -0.2,
    ),
    navLargeTitleTextStyle: AppText.title,
  ),
);
