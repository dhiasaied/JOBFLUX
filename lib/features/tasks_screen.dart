import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../domain/models.dart';
import '../state/workspace.dart';
import '../widgets/common.dart';
import 'actions.dart';
import 'shell.dart';
import 'tiles.dart';

enum _View { today, later, done }

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  var _view = _View.today;
  Channel? _only;

  @override
  Widget build(BuildContext context) {
    final ws = context.watch<Workspace>(), now = ws.now(), today = ws.todayTasks;
    final all = switch (_view) {
      _View.today => today,
      _View.later => ws.openTasks.where((t) => daysBetween(now, t.due) > 0).toList(),
      _View.done => ws.tasks.where((t) => t.done).toList()..sort((a, b) => b.doneAt!.compareTo(a.doneAt!)),
    };
    final list = all.where((t) => _only == null || t.channel == _only).toList();
    final groups = <String, List<Task>>{};
    for (final t in list) {
      final key = _view == _View.done ? relativeDay(t.doneAt!, now) : daysBetween(now, t.due) < 0 ? 'Late' : relativeDay(t.due, now);
      (groups[key] ??= []).add(t);
    }
    return Scaffold(
      appBar: tabBar(context, 'Tasks', actions: [IconButton(tooltip: 'New task', onPressed: () => addTaskSheet(context), icon: const Icon(Icons.add_rounded, size: 27))]),
      body: PageBody(children: [
        Segments(items: {_View.today: 'Today', _View.later: 'Later', _View.done: 'Done'}, value: _view, onChanged: (v) => setState(() => _view = v)),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            Pick('All', on: _only == null, onTap: () => setState(() => _only = null)),
            for (final c in Channel.values)
              Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Pick('${c.label} ${all.where((t) => t.channel == c).length}', icon: channelIcon(c), on: _only == c, onTap: () => setState(() => _only = _only == c ? null : c))),
          ]),
        ),
        if (_view == _View.today && today.isNotEmpty) ...[
          const SizedBox(height: 14),
          FilledButton.icon(onPressed: () => context.push('/queue'), icon: const Icon(Icons.play_arrow_rounded), label: const Text('Work through them one by one')),
        ],
        if (list.isEmpty)
          switch (_view) {
            _View.today => const Empty('Nothing left for today', 'Steps from your sequences and your own to-dos appear here on their day.', icon: Icons.task_alt_rounded),
            _View.later => const Empty('Nothing planned', 'Add a task or put someone in a sequence.', icon: Icons.event_available_outlined),
            _View.done => const Empty('Nothing done yet', 'Finished tasks are kept here.', icon: Icons.history_rounded),
          },
        for (final g in groups.entries) ...[
          SectionTitle(g.key, top: 20),
          RowGroup(children: [for (final t in g.value) TaskTile(t)]),
        ],
        if (list.isNotEmpty && _view != _View.done) Padding(padding: const EdgeInsets.only(top: 12), child: Text('Swipe right to finish, left to move to tomorrow.', style: context.type.bodySmall)),
      ]),
    );
  }
}
