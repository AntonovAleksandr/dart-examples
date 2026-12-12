// Наглядно: кто перестроился.
//   • включите «Подсветку перестроек» в профиле;
//   • каждый build обёрнутого виджета вспыхивает рамкой и увеличивает счётчик;
//   • видно, что сердечко в избранном перестраивается, а соседний текст — нет.
import 'package:flutter/widgets.dart';

import '../../core/theme.dart';

/// Переключатель «показывать перестройки» — тоже InheritedNotifier, но над ValueNotifier.
class RebuildHighlightSetting extends InheritedNotifier<ValueNotifier<bool>> {
  const RebuildHighlightSetting({super.key, required ValueNotifier<bool> enabled, required super.child})
    : super(notifier: enabled);

  /// С подпиской: переключили — виджет перестроится.
  static bool isEnabled(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RebuildHighlightSetting>()?.notifier?.value ?? false;

  /// Без подписки: сам переключатель — для экрана настроек.
  static ValueNotifier<bool>? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<RebuildHighlightSetting>()?.notifier;
}

/// Обводит [child] рамкой, которая вспыхивает на каждый его build, и считает перестройки.
class RebuildHighlighter extends StatefulWidget {
  const RebuildHighlighter({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  State<RebuildHighlighter> createState() => _RebuildHighlighterState();
}

class _RebuildHighlighterState extends State<RebuildHighlighter> with SingleTickerProviderStateMixin {
  static const _flashDuration = Duration(milliseconds: 700);

  late final _flash = AnimationController(vsync: this, duration: _flashDuration);
  int _buildCount = 0;

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!RebuildHighlightSetting.isEnabled(context)) return widget.child;
    // Счётчик считает перестройки родителя, который передал нам новый child.
    _buildCount++;
    _flashAfterFrame();
    return AnimatedBuilder(
      animation: _flash,
      child: widget.child,
      builder: (context, child) => _Highlight(
        // 1 — только что перестроился, 0 — вспышка погасла.
        intensity: 1 - _flash.value,
        caption: '${widget.label} ×$_buildCount',
        child: child!,
      ),
    );
  }

  void _flashAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _flash.forward(from: 0);
    });
  }
}

/// Рамка и подпись «label ×N» поверх виджета; яркость — [intensity] от 0 до 1.
class _Highlight extends StatelessWidget {
  const _Highlight({required this.intensity, required this.caption, required this.child});

  final double intensity;
  final String caption;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned.fill(child: IgnorePointer(child: _frame(context))),
        Positioned(right: 2, top: 2, child: IgnorePointer(child: _caption(context))),
      ],
    );
  }

  Widget _frame(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(
          color: Color.lerp(context.palette.line, context.palette.accent, intensity)!,
          width: 1 + 2 * intensity,
        ),
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }

  Widget _caption(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      color: context.palette.accent.withValues(alpha: 0.3 + 0.7 * intensity),
      child: Text(caption, style: context.text.label.copyWith(color: context.palette.bg, fontSize: 9)),
    );
  }
}
