// Мелкие общие виджеты поверх темы.
//   • метка раздела, тонкий разделитель, признак широкого экрана;
//   • группа строк в стиле настроек iOS, иконка строки, переключатель над ValueNotifier.
import 'package:cupertino_ui/cupertino_ui.dart';

import 'theme.dart';

/// Ширина, с которой шелл переходит с нижнего таб-бара на боковую панель (веб, планшет).
const wideLayoutBreakpoint = 760.0;

/// Широкий экран: боковая панель вместо таб-бара.
bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wideLayoutBreakpoint;

/// Метка раздела моноширинным шрифтом в скобках, как на слайдах: `[ НОВИНКИ ]`.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color});

  final String text;

  /// По умолчанию — второстепенный цвет палитры.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      '[ ${text.toUpperCase()} ]',
      style: context.text.label.copyWith(color: color ?? context.palette.muted),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Тонкая линия-разделитель вместо карточек.
class ThinDivider extends StatelessWidget {
  const ThinDivider({super.key, this.isVertical = false});

  static const _thickness = 0.5;

  final bool isVertical;

  @override
  Widget build(BuildContext context) {
    if (isVertical) return Container(width: _thickness, color: context.palette.line);
    return Container(height: _thickness, color: context.palette.line);
  }
}

/// Группа строк в стиле настроек iOS — на графите.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return CupertinoListSection.insetGrouped(
      margin: const EdgeInsets.only(bottom: Space.l),
      backgroundColor: context.palette.bg,
      separatorColor: context.palette.line,
      decoration: BoxDecoration(color: context.palette.raised, borderRadius: BorderRadius.circular(Radii.tile)),
      header: Padding(
        padding: const EdgeInsets.only(left: Space.xs),
        child: SectionLabel(title),
      ),
      children: children,
    );
  }
}

/// Иконка строки: светлый значок в скруглённом квадрате.
class SettingsIcon extends StatelessWidget {
  const SettingsIcon(this.icon, {super.key});

  static const _size = 28.0;
  static const _iconSize = 17.0;
  static const _radius = 7.0;

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: context.palette.line, borderRadius: BorderRadius.circular(_radius)),
      child: Icon(icon, size: _iconSize, color: context.palette.ink),
    );
  }
}

/// Переключатель, связанный с `ValueNotifier<bool>`: слушает его и сам же меняет.
class NotifierSwitch extends StatelessWidget {
  const NotifierSwitch(this.notifier, {super.key});

  final ValueNotifier<bool> notifier;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: notifier,
      builder: (context, isOn, _) => CupertinoSwitch(
        value: isOn,
        activeTrackColor: context.palette.accent,
        onChanged: (value) => notifier.value = value,
      ),
    );
  }
}
