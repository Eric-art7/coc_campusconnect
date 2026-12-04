import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/errors.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../services/db.dart';
import '../state/viewer.dart';
import '../widgets/common.dart';
import '../widgets/nav.dart';

const groupCategories = [
  'Academic',
  'Community',
  'Career',
  'Technology',
  'Arts',
  'Sports',
  'Wellbeing',
];

final List<Color> groupGradients = [
  const Color(0xFF8E80FF),
  const Color(0xFF6C5CE7),
  const Color(0xFFFD79A8),
  const Color(0xFF00B894),
  const Color(0xFF00CEC9),
  const Color(0xFFFAB1A0),
  const Color(0xFFDDA0DD),
];

Future<void> toggleMembership(
  BuildContext context,
  Group g,
  ViewerData v,
) async {
  final joined = g.hasMember(v.uid);
  try {
    await Db.setGroupMember(g.id, v.uid, !joined);
    if (context.mounted)
      toast(context, joined ? 'You left ${g.name}.' : 'Welcome to ${g.name}!');
  } catch (e) {
    if (context.mounted) toastError(context, e);
  }
}

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});
  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  late final Stream<List<Group>> _groups = Db.groups();
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final v = context.watch<ViewerData>();
    final p = context.pal;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const ScreenTitle(
              'Groups',
              'Join communities, share ideas and study together',
            ),
            const SizedBox(height: 20),
            PillTabs(
              labels: const ['Discover', 'My groups', '+ Create'],
              index: _tab,
              onChanged: (i) {
                if (i == 2) {
                  pushPage(context, const CreateGroupScreen());
                } else {
                  setState(() => _tab = i);
                }
              },
            ),
            const SizedBox(height: 24),
            StreamBuilder<List<Group>>(
              stream: _groups,
              builder: (context, snap) {
                if (snap.hasError) {
                  return EmptyState(
                    title: 'Groups unavailable',
                    text: 'Could not load campus groups. Check your connection and try again.',
                    action: OutlinedButton(
                      onPressed: () => setState(() {}),
                      child: const Text('Retry'),
                    ),
                  );
                }
                if (!snap.hasData) return const Loading();
                final all = snap.data!;
                final list = _tab == 1
                    ? all.where((g) => g.hasMember(v.uid)).toList()
                    : all;
                if (list.isEmpty) {
                  return EmptyState(
                    title: _tab == 1
                        ? 'You haven\'t joined a group yet.'
                        : 'No campus groups yet.',
                    text: 'Create a group to bring people together.',
                    action: FilledButton(
                      onPressed: () =>
                          pushPage(context, const CreateGroupScreen()),
                      child: const Text('Create group'),
                    ),
                  );
                }
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 920
                        ? 3
                        : constraints.maxWidth >= 620
                        ? 2
                        : 1;
                    final compact = columns > 1;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        mainAxisExtent: compact ? 220 : 300,
                      ),
                      itemCount: list.length,
                      itemBuilder: (context, index) => _GroupCard(
                        group: list[index],
                        viewer: v,
                        compact: compact,
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.viewer,
    this.compact = false,
  });
  final Group group;
  final ViewerData viewer;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final joined = group.hasMember(viewer.uid);
    final gradIndex = group.name.hashCode.abs() % groupGradients.length;

    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: compact ? 66 : 96,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  groupGradients[gradIndex].withValues(alpha: 0.5),
                  groupGradients[gradIndex].withValues(alpha: 0.2),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(compact ? 13 : 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        group.name,
                        style: Txt.h2(context).copyWith(fontSize: 17),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: joined
                            ? p.success.withValues(alpha: 0.15)
                            : p.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        joined ? 'Joined' : 'Public',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: joined ? p.success : p.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${group.category} · ${group.members} members',
                  style: Txt.caption(context),
                ),
                if (!compact && group.description.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    group.description,
                    style: Txt.caption(context),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => pushPage(
                          context,
                          GroupDetailScreen(groupId: group.id),
                        ),
                        icon: const Icon(Icons.visibility_outlined, size: 16),
                        label: const Text('View'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size(0, compact ? 34 : 40),
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 8 : 14,
                          ),
                          side: BorderSide(color: p.line),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    if (!joined) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () =>
                              toggleMembership(context, group, viewer),
                          style: FilledButton.styleFrom(
                            minimumSize: Size(0, compact ? 34 : 40),
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 8 : 14,
                            ),
                          ),
                          child: const Text('Join'),
                        ),
                      ),
                    ],
                    if (joined) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => pushPage(
                            context,
                            GroupDetailScreen(groupId: group.id),
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: Size(0, compact ? 34 : 40),
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 8 : 14,
                            ),
                          ),
                          child: const Text('Open chat'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class GroupDetailScreen extends StatelessWidget {
  const GroupDetailScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context) {
    final v = context.watch<ViewerData>();
    return PageScaffold(
      title: 'Group',
      child: StreamBuilder<Group?>(
        stream: Db.groupStream(groupId),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting)
            return const Loading();
          final g = snap.data;
          if (g == null) {
            return const EmptyState(
              title: 'This group no longer exists.',
              text: 'It may have been deleted by its owner.',
            );
          }
          final joined = g.hasMember(v.uid);
          final canManage = g.ownerId == v.uid || v.me.isAdmin;
          return ListView(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            children: [
              Container(
                height: 160,
                margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      groupGradients[g.name.hashCode.abs() %
                              groupGradients.length]
                          .withOpacity(0.6),
                      groupGradients[g.name.hashCode.abs() %
                              groupGradients.length]
                          .withOpacity(0.3),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        g.category.toUpperCase(),
                        style: Txt.label(context).copyWith(fontSize: 10),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        g.name,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${g.members} members · Public',
                        style: TextStyle(fontSize: 13, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
              PCard(
                child: Text(
                  g.description.isEmpty ? 'No description yet.' : g.description,
                  style: Txt.body(context),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    if (g.ownerId != v.uid)
                      Expanded(
                        child: joined
                            ? OutlinedButton(
                                onPressed: () =>
                                    toggleMembership(context, g, v),
                                child: const Text('Leave group'),
                              )
                            : FilledButton(
                                onPressed: () =>
                                    toggleMembership(context, g, v),
                                child: const Text('Join group'),
                              ),
                      )
                    else
                      Expanded(
                        child: Text(
                          'You created this group.',
                          style: Txt.caption(context),
                        ),
                      ),
                    if (canManage) ...[
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: () =>
                            pushPage(context, ManageGroupScreen(group: g)),
                        child: const Text('Manage'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});
  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  String _category = groupCategories.first;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = await Db.createGroup(
        context.read<ViewerData>().me,
        name: _name.text,
        category: _category,
        description: _desc.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      pushPage(context, GroupDetailScreen(groupId: id));
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => PageScaffold(
    title: 'Create group',
    child: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            maxLength: 120,
            decoration: const InputDecoration(labelText: 'Group name'),
            validator: (v) => (v == null || v.trim().length < 3)
                ? 'Use at least 3 characters.'
                : null,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              for (final c in groupCategories)
                DropdownMenuItem(value: c, child: Text(c)),
            ],
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _desc,
            maxLines: 5,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'What is this group about?',
            ),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Add a short description.'
                : null,
          ),
          if (_error != null) ErrorNote(_error!),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Creating…' : 'Create group'),
          ),
        ],
      ),
    ),
  );
}

class ManageGroupScreen extends StatefulWidget {
  const ManageGroupScreen({super.key, required this.group});
  final Group group;
  @override
  State<ManageGroupScreen> createState() => _ManageGroupScreenState();
}

class _ManageGroupScreenState extends State<ManageGroupScreen> {
  late final _name = TextEditingController(text: widget.group.name);
  late final _desc = TextEditingController(text: widget.group.description);
  late String _category = groupCategories.contains(widget.group.category)
      ? widget.group.category
      : groupCategories.first;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().length < 3) {
      setState(() => _error = 'Use at least 3 characters for the name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Db.updateGroup(
        widget.group.id,
        name: _name.text,
        category: _category,
        description: _desc.text,
      );
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Group updated.');
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete() async {
    final ok = await confirm(
      context,
      title: 'Delete group?',
      message: 'Delete "${widget.group.name}"? This cannot be undone.',
      action: 'Delete',
      danger: true,
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      await Db.deleteGroup(widget.group.id);
      if (!mounted) return;
      Navigator.of(context).popUntil((r) => r.isFirst);
      toast(context, 'Group deleted.');
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => PageScaffold(
    title: 'Manage group',
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _name,
          maxLength: 120,
          decoration: const InputDecoration(labelText: 'Group name'),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _category,
          decoration: const InputDecoration(labelText: 'Category'),
          items: [
            for (final c in groupCategories)
              DropdownMenuItem(value: c, child: Text(c)),
          ],
          onChanged: (v) => setState(() => _category = v ?? _category),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _desc,
          maxLines: 5,
          maxLength: 2000,
          decoration: const InputDecoration(labelText: 'Description'),
        ),
        if (_error != null) ErrorNote(_error!),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save changes'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _busy ? null : _delete,
          style: OutlinedButton.styleFrom(foregroundColor: context.pal.danger),
          child: const Text('Delete group'),
        ),
      ],
    ),
  );
}
