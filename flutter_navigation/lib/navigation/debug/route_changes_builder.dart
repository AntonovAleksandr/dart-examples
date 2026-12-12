import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Перестраивается при каждом сигнале [listenable] — даже если сигнал пришёл посреди build.
/// Роутеры сообщают о смене стопки и во время кадра; обычный ListenableBuilder тогда падает.
class RouteChangesBuilder extends StatefulWidget {
  const RouteChangesBuilder({super.key, required this.listenable, required this.builder});

  final Listenable? listenable;
  final WidgetBuilder builder;

  @override
  State<RouteChangesBuilder> createState() => _RouteChangesBuilderState();
}

class _RouteChangesBuilderState extends State<RouteChangesBuilder> {
  @override
  void initState() {
    super.initState();
    widget.listenable?.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(RouteChangesBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable == widget.listenable) return;
    oldWidget.listenable?.removeListener(_onChanged);
    widget.listenable?.addListener(_onChanged);
  }

  @override
  void dispose() {
    widget.listenable?.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final isBuildingFrame =
        SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks;
    if (!isBuildingFrame) {
      setState(() {});
      return;
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
