// Вкладка «Навигация» — инспектор текущего подхода, живьём.
//   • шапка: подход, идея, путь данных от адреса до экрана;
//   • «Адрес»: сегменты пути, query, параметры верхнего экрана;
//   • «Состояние»: собственная модель роутера деревом (стопки, страницы, узлы);
//   • «Что переживёт»: смену вкладки, F5 / ссылку, смерть процесса — для текущего подхода;
//   • «Журнал»: push / pop / go / guard… — откуда → куда, глубина стопки;
//   • «Попробовать»: кнопки типовых действий — смотрим, как меняются дерево и журнал.
import 'package:cupertino_ui/cupertino_ui.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../shop/app_scope.dart';
import '../../shop/model/product.dart';
import '../../shop/navigation.dart';
import '../navigation_kind.dart';
import 'navigation_debug_node.dart';
import 'navigation_log.dart';
import 'route_changes_builder.dart';

/// Моноширинный текст для адресов, ключей и имён маршрутов.
TextStyle _monoStyle(BuildContext context) => TextStyle(
      fontFamily: AppFonts.mono,
      fontFamilyFallback: AppFonts.monoFallback,
      fontSize: 13,
      height: 1.35,
      color: context.palette.ink,
    );

/// Инспектор навигации: обновляется на каждую смену стопки и каждую запись журнала.
class NavigationDebugScreen extends StatelessWidget {
  const NavigationDebugScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final navigation = NavigationProvider.of(context);
    final log = AppScope.dependenciesOf(context).navigationLog;
    return CupertinoPageScaffold(
      child: RouteChangesBuilder(
        listenable: Listenable.merge([navigation.routeChanges, log]),
        builder: (context) => CustomScrollView(
          slivers: [
            CupertinoSliverNavigationBar(
              largeTitle: const Text('Навигация'),
              border: Border(bottom: BorderSide(color: context.palette.line, width: 0.5)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.xxl),
              sliver: SliverList.list(
                children: [
                  _ApproachHeader(navigation: navigation),
                  _AddressSection(navigation: navigation),
                  _StateSection(nodes: navigation.debugTree),
                  _SurvivalSection(kind: navigation.kind),
                  _LogSection(log: log),
                  _TryItSection(navigation: navigation),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Общие кирпичики ──

/// Заголовок раздела инспектора с линией сверху.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.trailing});

  final String title;
  final List<Widget> children;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Space.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ThinDivider(),
          const SizedBox(height: Space.s),
          Row(
            children: [
              Expanded(child: SectionLabel(title)),
              ?trailing,
            ],
          ),
          const SizedBox(height: Space.s),
          ...children,
        ],
      ),
    );
  }
}

/// Строка «ключ — значение» моноширинным шрифтом.
class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow(this.name, this.value);

  final String name;
  final String value;

  static const _nameWidth = 96.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _nameWidth,
            child: Text(name, style: _monoStyle(context).copyWith(color: context.palette.muted)),
          ),
          Expanded(child: Text(value, style: _monoStyle(context))),
        ],
      ),
    );
  }
}

/// Серый текст «пусто».
class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: context.text.caption);
}

// 1. Шапка ──

/// Имя подхода, идея одной строкой и путь данных стрелками.
class _ApproachHeader extends StatelessWidget {
  const _ApproachHeader({required this.navigation});

  final AppNavigation navigation;

  @override
  Widget build(BuildContext context) {
    final kind = navigation.kind;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(kind.title, style: context.text.headline),
        const SizedBox(height: Space.xs),
        Text(kind.idea, style: context.text.muted),
        const SizedBox(height: Space.m),
        _Pipeline(steps: kind.pipeline),
      ],
    );
  }
}

/// `адрес → Parser → AppLocation → …` — шаги в «таблетках».
class _Pipeline extends StatelessWidget {
  const _Pipeline({required this.steps});

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Space.xs,
      runSpacing: Space.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (index, step) in steps.indexed) ...[
          if (index > 0) Text('→', style: _monoStyle(context).copyWith(color: context.palette.muted)),
          _Pill(step),
        ],
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, {this.color});

  final String text;

  /// По умолчанию — основной цвет текста.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: context.palette.line),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Text(text, style: _monoStyle(context).copyWith(color: color ?? context.palette.ink)),
    );
  }
}

// 2. Адрес ──

/// Текущий адрес по частям + параметры, которые получил верхний экран.
class _AddressSection extends StatelessWidget {
  const _AddressSection({required this.navigation});

  final AppNavigation navigation;

  @override
  Widget build(BuildContext context) {
    final route = navigation.currentRoute;
    if (route == null) {
      return const _Section(title: 'адрес', children: [_EmptyNote('Подход не сообщает адрес.')]);
    }
    final uri = Uri.parse(route.location);
    final params = navigation.currentScreenParams;
    return _Section(
      title: 'адрес',
      children: [
        Text(route.location, style: _monoStyle(context).copyWith(color: context.palette.accent, fontSize: 15)),
        const SizedBox(height: Space.s),
        for (final (index, segment) in uri.pathSegments.indexed)
          _KeyValueRow('путь[$index]', segment),
        for (final MapEntry(:key, :value) in uri.queryParameters.entries)
          _KeyValueRow('?$key', value),
        _KeyValueRow('стопка', '${route.stackDepth}'),
        const SizedBox(height: Space.s),
        Text('экран получил', style: context.text.caption),
        if (params.isEmpty) const _EmptyNote('— без параметров')
        else
          for (final MapEntry(:key, :value) in params.entries) _KeyValueRow(key, value),
      ],
    );
  }
}

// 3. Состояние ──

/// Модель состояния роутера деревом; видимая ветка — акцентом.
class _StateSection extends StatelessWidget {
  const _StateSection({required this.nodes});

  final List<NavigationDebugNode> nodes;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: 'состояние',
      children: [
        if (nodes.isEmpty) const _EmptyNote('Подход не показывает своё состояние.'),
        for (final node in nodes) ..._treeRows(node, depth: 0),
      ],
    );
  }

  /// Дерево → плоский список строк с отступом по глубине.
  static List<Widget> _treeRows(NavigationDebugNode node, {required int depth}) => [
        _TreeRow(node: node, depth: depth),
        for (final child in node.children) ..._treeRows(child, depth: depth + 1),
      ];
}

class _TreeRow extends StatelessWidget {
  const _TreeRow({required this.node, required this.depth});

  final NavigationDebugNode node;
  final int depth;

  static const _indent = 14.0;

  @override
  Widget build(BuildContext context) {
    final color = node.isActive ? context.palette.accent : context.palette.ink;
    return Padding(
      padding: EdgeInsets.only(left: depth * _indent, top: 2, bottom: 2),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: depth == 0 ? '■ ' : '└ ', style: TextStyle(color: context.palette.muted)),
            TextSpan(text: node.label, style: TextStyle(color: color)),
            if (node.detail.isNotEmpty)
              TextSpan(text: '  ${node.detail}', style: TextStyle(color: context.palette.muted)),
          ],
        ),
        style: _monoStyle(context),
      ),
    );
  }
}

// «Что переживёт» ──

/// Три строки: смена вкладки, F5 / ссылка, смерть процесса.
class _SurvivalSection extends StatelessWidget {
  const _SurvivalSection({required this.kind});

  final NavigationKind kind;

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: 'что переживёт',
      children: [
        const _SurvivalRow(event: 'смену вкладки', answer: NavigationKind.survivesTabSwitch),
        _SurvivalRow(event: 'F5 / ссылку', answer: '${kind.survivesReload} ${NavigationKind.lostOnReload}'),
        _SurvivalRow(event: 'смерть процесса', answer: kind.survivesProcessDeath),
      ],
    );
  }
}

class _SurvivalRow extends StatelessWidget {
  const _SurvivalRow({required this.event, required this.answer});

  final String event;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(event, style: _monoStyle(context).copyWith(color: context.palette.accent)),
          const SizedBox(height: 2),
          Text(answer, style: context.text.body.copyWith(fontSize: 14)),
        ],
      ),
    );
  }
}

// 4. Журнал ──

/// События навигации, новые сверху.
class _LogSection extends StatelessWidget {
  const _LogSection({required this.log});

  final NavigationLog log;

  @override
  Widget build(BuildContext context) {
    final events = log.value;
    return _Section(
      title: 'журнал',
      trailing: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        onPressed: events.isEmpty ? null : log.clear,
        child: Text('очистить', style: context.text.caption.copyWith(color: context.palette.accent)),
      ),
      children: [
        if (events.isEmpty) const _EmptyNote('Пока пусто — нажмите что-нибудь ниже.'),
        for (final event in events) _LogRow(event: event),
      ],
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.event});

  final NavigationEvent event;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(_clock(event.time), style: _monoStyle(context).copyWith(color: context.palette.muted)),
              const SizedBox(width: Space.s),
              _Pill(event.type.label, color: _typeColor(context, event.type)),
              if (event.stackDepth != null) ...[
                const SizedBox(width: Space.s),
                Text('стопка ${event.stackDepth}', style: context.text.caption),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text('${event.from} → ${event.to}', style: _monoStyle(context)),
          if (event.detail != null) Text(event.detail!, style: context.text.caption),
        ],
      ),
    );
  }

  /// `14:03:27`
  static String _clock(DateTime time) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');
    return '${twoDigits(time.hour)}:${twoDigits(time.minute)}:${twoDigits(time.second)}';
  }

  static Color _typeColor(BuildContext context, NavigationEventType type) {
    if (type == NavigationEventType.redirect) return context.palette.danger;
    if (type == NavigationEventType.url) return context.palette.success;
    return context.palette.accent;
  }
}

// 5. Попробовать ──

/// Кнопки типовых действий: нажали — смотрим, как меняются дерево и журнал.
class _TryItSection extends StatelessWidget {
  const _TryItSection({required this.navigation});

  final AppNavigation navigation;

  static const _productId = '3';
  static const _categoryLocation = '/catalog/dresses?sort=price';
  static const _otherSortLocation = '/catalog/dresses?sort=new';
  static const _unknownLocation = '/nope';
  static const _pushProductId = '11';
  static const _pushDelay = Duration(seconds: 2);

  @override
  Widget build(BuildContext context) {
    final canGo = navigation.canOpenLocation;
    return _Section(
      title: 'попробовать',
      children: [
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            _ActionButton(
              label: 'push товара $_productId',
              onPressed: () => navigation.openProduct(context, _productId),
            ),
            _ActionButton(
              label: 'go $_categoryLocation',
              onPressed: () => _openCategory(context, Sort.price, _categoryLocation),
            ),
            _ActionButton(
              label: 'сменить ?sort',
              onPressed: () => _openCategory(context, Sort.fresh, _otherSortLocation),
            ),
            _ActionButton(
              label: 'открыть заказы (guard)',
              onPressed: () => navigation.openOrders(context),
            ),
            _ActionButton(label: 'назад', onPressed: () => navigation.back(context)),
            _ActionButton(
              label: 'пуш-уведомление: товар $_pushProductId (через 2 с)',
              onPressed: _simulatePush,
            ),
            _ActionButton(
              label: 'неизвестный адрес',
              onPressed: canGo ? () => navigation.openLocation(context, _unknownLocation) : null,
            ),
          ],
        ),
        if (!canGo) ...[
          const SizedBox(height: Space.s),
          const _EmptyNote('Navigator 1.0 не знает адресов: go заменён на push раздела.'),
        ],
      ],
    );
  }

  /// «Пуш пришёл» через 2 с: к этому моменту у нас нет ни виджета, ни BuildContext — только навигация.
  void _simulatePush() {
    Future.delayed(_pushDelay, () => navigation.openProductFromOutside(_pushProductId));
  }

  /// go по адресу, если подход умеет; иначе — обычное открытие раздела.
  void _openCategory(BuildContext context, Sort sort, String location) {
    if (navigation.canOpenLocation) {
      navigation.openLocation(context, location);
    } else {
      navigation.openCategory(context, Category.dresses, sort: sort);
    }
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
      minimumSize: Size.zero,
      color: context.palette.raised,
      borderRadius: BorderRadius.circular(Radii.tile),
      onPressed: onPressed,
      child: Text(
        label,
        style: _monoStyle(context).copyWith(color: onPressed == null ? context.palette.muted : context.palette.accent),
      ),
    );
  }
}
