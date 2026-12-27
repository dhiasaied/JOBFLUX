import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'shell.dart';

class PipelineScreen extends StatefulWidget {
  const PipelineScreen({super.key});
  @override
  State<PipelineScreen> createState() => _PipelineScreenState();
}

class _PipelineScreenState extends State<PipelineScreen> {
  final _scroll = ScrollController();
  final _box = GlobalKey();
  Timer? _edge;
  double _push = 0;
  String? _asked;
  var _closed = false;
  static const _col = 286.0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Home opens this page at a chosen stage.
    final s = GoRouterState.of(context).uri.queryParameters['stage'];
    if (s != null && s != _asked) {
      final i = Stage.values.indexWhere((x) => x.name == s);
      WidgetsBinding.instance.addPostFrameCallback((_) => _show(i));
    }
    _asked = s;
  }

  void _show(int i) {
    if (!_scroll.hasClients || i < 0) return;
    final to = (i * (_col + 12)).clamp(0.0, _scroll.position.maxScrollExtent);
    context.calm ? _scroll.jumpTo(to) : _scroll.animateTo(to, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
  }

  /// Scrolls the board while a card is held near its left or right edge.
  void _drag(Offset at) {
    final box = _box.currentContext!.findRenderObject()! as RenderBox;
    final x = box.globalToLocal(at).dx;
    _push = x < 48 ? -9 : x > box.size.width - 48 ? 9 : 0;
    if (_push == 0) return _stop();
    _edge ??= Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (_scroll.hasClients) _scroll.jumpTo((_scroll.offset + _push).clamp(0.0, _scroll.position.maxScrollExtent));
    });
  }

  void _stop() {
    _edge?.cancel();
    _edge = null;
  }

  @override
  void dispose() {
    _stop();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), c = context.jf;
    final open = ws.applications.where((a) => a.open).length, closed = ws.applications.where((a) => !a.open).toList();
    return Scaffold(
      appBar: tabBar(context, 'Pipeline', actions: [IconButton(tooltip: 'Add an application', onPressed: () => addApplicationSheet(context), icon: const Icon(Icons.add_rounded, size: 27))]),
      body: ws.applications.isEmpty
          ? PageBody(children: [
              Empty('No application yet', 'Add a job from Search, or one you found somewhere else. Then drag it along as it moves.',
                  icon: Icons.view_week_outlined, action: 'Find jobs', onAction: () => context.go('/search')),
            ])
          : Column(children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: context.wide ? 28 : 18),
                child: Row(children: [
                  Expanded(child: Text(_closed ? count(closed.length, 'closed application') : '$open open. Hold a card to move it.', style: context.type.bodySmall)),
                  TextButton(onPressed: () => setState(() => _closed = !_closed), child: Text(_closed ? 'Back to board' : 'Closed (${closed.length})')),
                ]),
              ),
              Expanded(
                child: _closed
                    ? PageBody(children: [
                        if (closed.isEmpty) Text('Applications you close are kept here.', style: context.type.bodySmall),
                        if (closed.isNotEmpty) RowGroup(children: [for (final a in closed) Line(lead: CompanyMark(a.company), title: a.role, sub: '${a.company} · ${a.closedWhy}', onTap: () => context.push('/application/${a.id}'))]),
                      ])
                    : SingleChildScrollView(
                        key: _box,
                        controller: _scroll,
                        scrollDirection: Axis.horizontal,
                        padding: EdgeInsets.fromLTRB(context.wide ? 28 : 18, 0, context.wide ? 28 : 18, 14),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          for (final s in Stage.values) Padding(padding: const EdgeInsets.only(right: 12), child: _Column(s, ws.inStage(s), c.stages[s.index], onDrag: _drag, onStop: _stop)),
                        ]),
                      ),
              ),
            ]),
    );
  }
}

class _Column extends StatelessWidget {
  const _Column(this.stage, this.items, this.color, {required this.onDrag, required this.onStop});
  final Stage stage;
  final List<Application> items;
  final Color color;
  final ValueChanged<Offset> onDrag;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final c = context.jf, ws = context.read<Workspace>();
    return DragTarget<String>(
      onWillAcceptWithDetails: (d) => ws.application(d.data)?.stage != stage,
      onAcceptWithDetails: (d) {
        HapticFeedback.mediumImpact();
        moveTo(context, ws.application(d.data)!, stage);
      },
      builder: (context, over, _) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: _PipelineScreenState._col,
        decoration: BoxDecoration(color: over.isEmpty ? c.sunken : c.flareTint, borderRadius: BorderRadius.circular(14), border: Border.all(color: over.isEmpty ? c.sunken : c.flare, width: 1.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
              const SizedBox(width: 9),
              Expanded(child: Text(stage.label, style: context.type.titleMedium)),
              Text('${items.length}', style: context.type.titleMedium!.copyWith(color: c.soft)),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(8, 0, 8, 8), children: [
              if (items.isEmpty) Padding(padding: const EdgeInsets.all(8), child: Text('Drop a card here', style: context.type.bodySmall)),
              for (final a in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: LongPressDraggable<String>(
                    data: a.id,
                    delay: const Duration(milliseconds: 260),
                    onDragStarted: HapticFeedback.selectionClick,
                    onDragUpdate: (d) => onDrag(d.globalPosition),
                    onDragEnd: (_) => onStop(),
                    onDraggableCanceled: (_, __) => onStop(),
                    feedback: Transform.rotate(
                        angle: .035,
                        child: Container(
                            width: 262,
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 24, offset: const Offset(0, 10))]),
                            child: _Card(a, ws))),
                    childWhenDragging: Opacity(opacity: .35, child: _Card(a, ws)),
                    child: _Card(a, ws),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(this.a, this.ws);
  final Application a;
  final Workspace ws;
  @override
  Widget build(BuildContext context) {
    final days = daysBetween(a.since, ws.now()), c = context.jf;
    return Panel(
      onTap: () => context.push('/application/${a.id}'),
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CompanyMark(a.company, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(a.role, style: context.type.titleMedium!.copyWith(height: 1.2)),
              const SizedBox(height: 2),
              Text(a.company, style: context.type.bodySmall),
            ]),
          ),
          PopupMenuButton<Stage>(
            tooltip: 'Move ${a.role}',
            icon: Icon(Icons.more_vert_rounded, size: 20, color: c.soft),
            onSelected: (s) => moveTo(context, a, s),
            itemBuilder: (_) => [for (final s in Stage.values) if (s != a.stage) PopupMenuItem(value: s, child: Text('Move to ${s.label}'))],
          ),
        ]),
        if (a.next.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10, right: 8), child: Text(a.next, style: context.type.bodyMedium)),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          if ((a.min ?? 0) > 0) Tag(salary(a.min, a.max)),
          Tag(days == 0 ? 'Since today' : '${count(days, 'day')} here', color: days >= 7 && a.stage != Stage.accepted ? c.warn : null, fill: days >= 7 && a.stage != Stage.accepted ? c.warnTint : null),
        ]),
      ]),
    );
  }
}

void moveTo(BuildContext context, Application a, Stage s) {
  final ws = context.read<Workspace>(), before = ws.tasks.length;
  ws.moveApplication(a, s);
  say(context, '${a.role} is in ${s.label}${ws.tasks.length > before ? '. A to-do was added.' : ''}', undo: true);
}

Future<void> addApplicationSheet(BuildContext context) => openSheet<void>(context, 'Add an application', (_) => const _AppForm());

class _AppForm extends StatefulWidget {
  const _AppForm();
  @override
  State<_AppForm> createState() => _AppFormState();
}

class _AppFormState extends State<_AppForm> {
  final _role = TextEditingController(), _company = TextEditingController(), _pay = TextEditingController();
  var _stage = Stage.saved;
  @override
  void dispose() {
    _role.dispose();
    _company.dispose();
    _pay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(controller: _role, autofocus: true, textCapitalization: TextCapitalization.sentences, decoration: const InputDecoration(labelText: 'Role')),
        const SizedBox(height: 12),
        TextField(controller: _company, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Company')),
        const SizedBox(height: 12),
        TextField(controller: _pay, keyboardType: TextInputType.number, inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)], decoration: const InputDecoration(labelText: 'Yearly pay in thousands of euros (optional)')),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final s in Stage.values) Pick(s.label, on: _stage == s, onTap: () => setState(() => _stage = s))]),
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: Listenable.merge([_role, _company]),
          builder: (_, __) => FilledButton(
            onPressed: _role.text.trim().isEmpty || _company.text.trim().isEmpty
                ? null
                : () {
                    context.read<Workspace>().addApplication(role: _role.text, company: _company.text, stage: _stage, min: int.tryParse(_pay.text));
                    Navigator.pop(context);
                  },
            child: const Text('Add to pipeline'),
          ),
        ),
      ]);
}
