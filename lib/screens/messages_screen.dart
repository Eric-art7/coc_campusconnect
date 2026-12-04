import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/errors.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../services/db.dart';
import '../state/viewer.dart';
import '../widgets/common.dart';
import '../widgets/nav.dart';

/// Opens (or creates) a conversation with [otherId] and shows it.
Future<void> openChatWith(BuildContext context, String otherId) async {
  final v = context.read<ViewerData>();
  try {
    final id = await Db.openConversation(
      v.me,
      otherId,
      mutual: v.isConnection(otherId),
    );
    if (context.mounted) pushPage(context, ChatScreen(conversationId: id));
  } catch (e) {
    if (context.mounted) toastError(context, e);
  }
}

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  Stream<List<Conversation>>? _stream;
  String? _uid;
  String? _selectedConversationId;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = context.watch<ViewerData>();
    if (_uid != v.uid) {
      _uid = v.uid;
      _stream = Db.conversations(v.uid);
    }
    final q = _search.text.trim().toLowerCase();

    return Scaffold(
      backgroundColor: context.pal.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => StreamBuilder<List<Conversation>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) return ErrorNote(friendlyError(snap.error!));
              if (!snap.hasData) return const Loading();
              var list = snap.data!;
              if (q.isNotEmpty) {
                list = list
                    .where(
                      (c) =>
                          c.otherName(v.uid).toLowerCase().contains(q) ||
                          c.lastMessage.toLowerCase().contains(q),
                    )
                    .toList();
              }

              if (constraints.maxWidth >= 900) {
                Conversation? selected;
                for (final conversation in list) {
                  if (conversation.id == _selectedConversationId) {
                    selected = conversation;
                    break;
                  }
                }
                selected ??= list.isEmpty ? null : list.first;
                return Row(
                  children: [
                    SizedBox(
                      width: 270,
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 8, 10, 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Messages',
                                    style: Txt.h2(context),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'New message',
                                  onPressed: () => _newMessage(context),
                                  icon: Icon(
                                    Icons.edit_outlined,
                                    color: context.pal.primary,
                                    size: 19,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: SearchField(
                              controller: _search,
                              hint: 'Search messages…',
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          Expanded(
                            child: list.isEmpty
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(18),
                                      child: EmptyState(
                                        title: q.isEmpty
                                            ? 'No conversations yet.'
                                            : 'No matches.',
                                        text: q.isEmpty
                                            ? 'Start a conversation with someone on campus.'
                                            : 'Try another name or word.',
                                        action: q.isEmpty
                                            ? FilledButton(
                                                onPressed: () =>
                                                    _newMessage(context),
                                                child: const Text(
                                                  'New message',
                                                ),
                                              )
                                            : null,
                                      ),
                                    ),
                                  )
                                : ListView(
                                    padding: const EdgeInsets.fromLTRB(
                                      8,
                                      8,
                                      8,
                                      16,
                                    ),
                                    children: [
                                      for (final c in list)
                                        _ConversationTile(
                                          conversation: c,
                                          viewerId: v.uid,
                                          selected: c.id == selected?.id,
                                          onTap: () => setState(
                                            () =>
                                                _selectedConversationId = c.id,
                                          ),
                                        ),
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
                    VerticalDivider(width: 1, color: context.pal.line),
                    Expanded(
                      child: selected == null
                          ? const EmptyState(
                              title: 'Choose a conversation',
                              text: 'Select a message on the left to continue chatting.',
                            )
                          : ChatScreen(
                              key: ValueKey(selected.id),
                              conversationId: selected.id,
                              embedded: true,
                            ),
                    ),
                  ],
                );
              }

              if (list.isEmpty) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    ScreenTitle(
                      'Messages',
                      'Good conversations start here.',
                      trailing: IconButton.filledTonal(
                        tooltip: 'New message',
                        onPressed: () => _newMessage(context),
                        icon: const Icon(Icons.edit_outlined, size: 19),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SearchField(
                      controller: _search,
                      hint: 'Search messages…',
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 24),
                    EmptyState(
                      title: q.isEmpty
                          ? 'No conversations yet.'
                          : 'No matches.',
                      text: q.isEmpty
                          ? 'Search for a campus member to start one.'
                          : 'Try another name or word.',
                      action: q.isEmpty
                          ? FilledButton(
                              onPressed: () => _newMessage(context),
                              child: const Text('Start a conversation'),
                            )
                          : null,
                    ),
                  ],
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  ScreenTitle(
                    'Messages',
                    'Good conversations start here.',
                    trailing: IconButton.filledTonal(
                      tooltip: 'New message',
                      onPressed: () => _newMessage(context),
                      icon: const Icon(Icons.edit_outlined, size: 19),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SearchField(
                    controller: _search,
                    hint: 'Search messages…',
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  for (final c in list)
                    PersonRow(
                      initials: initialsOf(c.otherName(v.uid)),
                      name: c.otherName(v.uid),
                      detail: c.lastMessage.isEmpty
                          ? 'No messages yet'
                          : '${c.lastSenderId == v.uid ? 'You: ' : ''}${c.lastMessage}',
                      trailing: Text(
                        timeAgo(c.updatedAt),
                        style: Txt.caption(context),
                      ),
                      onTap: () =>
                          pushPage(context, ChatScreen(conversationId: c.id)),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _newMessage(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _NewMessageSheet(),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.viewerId,
    required this.selected,
    required this.onTap,
  });

  final Conversation conversation;
  final String viewerId;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final other = conversation.otherName(viewerId);
    final preview = conversation.lastMessage.isEmpty
        ? 'No messages yet'
        : '${conversation.lastSenderId == viewerId ? 'You: ' : ''}${conversation.lastMessage}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? p.tint : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Avatar(initialsOf(other), radius: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        other,
                        style: Txt.h2(context).copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Txt.caption(context).copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  timeAgo(conversation.updatedAt),
                  style: Txt.caption(context).copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewMessageSheet extends StatefulWidget {
  const _NewMessageSheet();
  @override
  State<_NewMessageSheet> createState() => _NewMessageSheetState();
}

class _NewMessageSheetState extends State<_NewMessageSheet> {
  final _q = TextEditingController();
  List<AppUser> _people = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final v = context.read<ViewerData>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = _q.text.trim().isEmpty
          ? await Db.recentPeople(v.uid, v.isConnection)
          : await Db.searchPeople(_q.text, v.uid, v.isConnection);
      if (mounted) setState(() => _people = res);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final nav = Navigator.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'New message',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
            ),
            SearchField(
              controller: _q,
              hint: 'Find a student by name',
              onSubmitted: (_) => _run(),
            ),
            if (_error != null) ErrorNote(_error!),
            Expanded(
              child: _loading
                  ? const Loading()
                  : _people.isEmpty
                  ? const EmptyState(
                      title: 'No people found.',
                      text: 'Try another name.',
                    )
                  : ListView(
                      children: [
                        for (final u in _people)
                          PersonRow(
                            initials: u.initials,
                            name: u.fullName,
                            detail: u.detail,
                            onTap: () {
                              final parent = nav.context;
                              nav.pop();
                              openChatWith(parent, u.id);
                            },
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.conversationId,
    this.embedded = false,
  });
  final String conversationId;
  final bool embedded;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final Stream<List<Message>> _messages = Db.messages(
    widget.conversationId,
  );
  late final Stream<Conversation?> _conv = FirebaseConversation.stream(
    widget.conversationId,
  );
  final _input = TextEditingController();
  bool _busy = false;
  int _lastMarked = -1;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send(Conversation c) async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    setState(() => _busy = true);
    try {
      await Db.sendMessage(context.read<ViewerData>().me, c, text);
    } catch (e) {
      if (mounted) {
        _input.text = text;
        toastError(context, e);
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _call(Conversation c, {bool audioOnly = false}) async {
    final v = context.read<ViewerData>();
    try {
      final url = await Db.startCall(v.me, c, audioOnly: audioOnly);
      if (mounted) await openUrl(context, url);
    } catch (e) {
      if (mounted) toastError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = context.watch<ViewerData>();
    final p = context.pal;

    return StreamBuilder<Conversation?>(
      stream: _conv,
      builder: (context, cs) {
        final c = cs.data;
        if (cs.connectionState == ConnectionState.waiting) {
          return widget.embedded
              ? const Loading()
              : const Scaffold(body: Loading());
        }
        if (c == null) {
          return const PageScaffold(
            title: 'Chat',
            child: EmptyState(
              title: 'Conversation not found.',
              text: 'It may have been removed.',
            ),
          );
        }
        final other = c.otherName(v.uid);
        final messages = StreamBuilder<List<Message>>(
          stream: _messages,
          builder: (context, ms) {
            if (ms.hasError) return ErrorNote(friendlyError(ms.error!));
            if (!ms.hasData) return const Loading();
            final list = ms.data!;
            final unread = list
                .where((m) => m.senderId != v.uid && m.readAt == null)
                .length;
            if (unread > 0 && unread != _lastMarked) {
              _lastMarked = unread;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                Db.markMessagesRead(c.id, v.uid).catchError((_) {});
              });
            }
            if (list.isEmpty) {
              return const EmptyState(
                title: 'No messages yet.',
                text: 'Say hello 👋',
              );
            }
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final m = list[i];
                    final mine = m.senderId == v.uid;
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: mine
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Container(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.74,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: mine ? p.accentPurple : p.card,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: mine ? Colors.transparent : p.line,
                                ),
                              ),
                              child: Text(
                                m.body,
                                style: TextStyle(
                                  color: mine ? Colors.white : p.ink,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                top: 3,
                                left: 4,
                                right: 4,
                              ),
                              child: Text(
                                '${fmtTime(m.createdAt)}${mine ? (m.readAt != null ? '  ·  Read' : '  ·  Sent') : ''}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
        final input = Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: InputBar(
              controller: _input,
              hint: 'Write a message…',
              busy: _busy,
              onSend: () => _send(c),
            ),
          ),
        );
        final actions = [
          IconButton(
            tooltip: 'Video call',
            icon: const Icon(Icons.video_call_outlined),
            onPressed: () => _call(c),
          ),
          IconButton(
            tooltip: 'Audio call',
            icon: const Icon(Icons.call_outlined),
            onPressed: () => _call(c, audioOnly: true),
          ),
        ];

        if (widget.embedded) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Avatar(initialsOf(other), radius: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(other, style: Txt.h2(context))),
                    ...actions,
                  ],
                ),
              ),
              Divider(height: 1, color: p.line),
              Expanded(child: messages),
              input,
            ],
          );
        }

        return Scaffold(
          backgroundColor: p.bg,
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: [
                Avatar(initialsOf(other), radius: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    other,
                    overflow: TextOverflow.ellipsis,
                    style: Txt.h2(context),
                  ),
                ),
              ],
            ),
            actions: actions,
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(child: messages),
                input,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Small helper so the chat screen can watch a single conversation document.
class FirebaseConversation {
  static Stream<Conversation?> stream(String id) => Db.conversationStream(id);
}
