import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/errors.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../services/db.dart';
import '../state/viewer.dart';
import '../widgets/common.dart';
import '../widgets/nav.dart';
import '../widgets/post_card.dart';
import 'explore_screen.dart';
import 'messages_screen.dart';
import 'saved_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final v = context.watch<ViewerData>();
    final me = v.me;

    final content = StreamBuilder<List<Post>>(
      stream: Db.userPosts(v.uid),
      builder: (context, snap) {
        final posts = snap.data ?? const <Post>[];
        return ListView(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: context.pal.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: context.pal.line),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.035),
                    blurRadius: 16,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        height: 112,
                        decoration: BoxDecoration(
                          gradient: campusGradient,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 22,
                        bottom: -34,
                        child: CircleAvatar(
                          radius: 42,
                          backgroundColor: context.pal.card,
                          child: CircleAvatar(
                            radius: 37,
                            backgroundColor: context.pal.primary,
                            child: Text(
                              me.initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 25,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 42, 22, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    me.fullName,
                                    style: Txt.h1(context)
                                        .copyWith(fontSize: 21),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(me.detail, style: Txt.caption(context)),
                                ],
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  pushPage(context, const EditProfileScreen()),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                              ),
                              child: const Text('Edit profile'),
                            ),
                          ],
                        ),
                        if (me.bio != null && me.bio!.isNotEmpty) ...[
                          const SizedBox(height: 15),
                          Text(me.bio!, style: Txt.body(context)),
                        ],
                        const SizedBox(height: 14),
                        Text(
                          v.emailVerified
                              ? v.email
                              : '${v.email} · not verified',
                          style: Txt.caption(context),
                        ),
                        if (me.interests.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final interest in me.interests)
                                TagChip(interest),
                            ],
                          ),
                        ],
                        const SizedBox(height: 18),
                        Divider(height: 1, color: context.pal.line),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            _Stat('${posts.length}', 'Posts', null),
                            _Stat(
                              '${v.followerIds.length}',
                              'Followers',
                              () => pushPage(
                                context,
                                const ConnectionsScreen(initialTab: 1),
                              ),
                            ),
                            _Stat(
                              '${v.followingIds.length}',
                              'Following',
                              () => pushPage(
                                context,
                                const ConnectionsScreen(initialTab: 0),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () => pushPage(context, const SavedScreen()),
                  icon: const Icon(Icons.bookmark_border_rounded, size: 17),
                  label: const Text('Saved posts'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => pushPage(context, const ExploreScreen()),
                  icon: const Icon(Icons.people_outline_rounded, size: 17),
                  label: const Text('Find people'),
                ),
              ],
            ),
            const SectionHeader('Your posts'),
            if (posts.isEmpty)
              const EmptyState(
                title: 'No posts yet.',
                text: 'Share something from the feed to see it here.',
              )
            else
              for (final post in posts)
                PostCard(key: ValueKey(post.id), post: post),
          ],
        );
      },
    );

    if (embedded) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: content,
        ),
      );
    }
    return PageScaffold(title: 'Profile', child: content);
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.onTap);
  final String value, label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: context.pal.primary,
            ),
          ),
          Text(label, style: Txt.caption(context)),
        ],
      ),
    ),
  );
}

class PersonProfileScreen extends StatelessWidget {
  const PersonProfileScreen({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context) {
    final v = context.watch<ViewerData>();
    return PageScaffold(
      title: 'Profile',
      child: StreamBuilder<AppUser?>(
        stream: Db.userStream(userId),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting)
            return const Loading();
          final u = snap.data;
          if (u == null)
            return const EmptyState(
              title: 'Profile not found.',
              text: 'This member may have left campus.',
            );
          final hidden =
              u.profileVisibility == 'PRIVATE' ||
              (u.profileVisibility == 'CONNECTIONS' && !v.isConnection(u.id));
          if (hidden) {
            return EmptyState(
              title: u.fullName,
              text: u.profileVisibility == 'PRIVATE'
                  ? 'This profile is private.'
                  : 'Only connections can see this profile. Follow each other to connect.',
              action: FollowButton(person: u.toPerson()),
            );
          }
          return StreamBuilder<List<Post>>(
            stream: Db.userPosts(u.id),
            builder: (context, ps) {
              final posts = ps.data ?? const <Post>[];
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  Container(
                    height: 160,
                    decoration: BoxDecoration(
                      gradient: campusGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.white,
                            child: Text(
                              u.initials,
                              style: const TextStyle(
                                color: Color(0xFF6C5CE7),
                                fontWeight: FontWeight.w800,
                                fontSize: 24,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            u.fullName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            u.detail,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFFFFF0F5),
                            ),
                          ),
                          if (u.interests.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final i in u.interests) TagChip(i),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  PCard(
                    child: Column(
                      children: [
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(child: FollowButton(person: u.toPerson())),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => openChatWith(context, u.id),
                                icon: const Icon(
                                  Icons.chat_bubble_outline,
                                  size: 18,
                                ),
                                label: const Text('Message'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SectionHeader('Posts (${posts.length})'),
                  if (posts.isEmpty)
                    const EmptyState(
                      title: 'No posts yet.',
                      text: 'Nothing shared yet.',
                    )
                  else
                    for (final post in posts)
                      PostCard(key: ValueKey(post.id), post: post),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final AppUser _me = context.read<ViewerData>().me;
  late final _name = TextEditingController(text: _me.fullName);
  late final _field = TextEditingController(text: _me.fieldOfStudy ?? '');
  late final _bio = TextEditingController(text: _me.bio ?? '');
  late final _interests = TextEditingController(text: _me.interests.join(', '));
  late int? _year = _me.yearOfStudy;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _field.dispose();
    _bio.dispose();
    _interests.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Your name can\'t be empty.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final interests = _interests.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toSet()
          .take(8)
          .toList();
      await Db.updateProfile(
        _me.id,
        fullName: _name.text,
        fieldOfStudy: _field.text,
        yearOfStudy: _year,
        bio: _bio.text,
        interests: interests,
      );
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Profile saved.');
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => PageScaffold(
    title: 'Edit profile',
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _name,
          maxLength: 120,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _field,
          maxLength: 120,
          decoration: const InputDecoration(labelText: 'Field of study'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<int?>(
          initialValue: _year,
          decoration: const InputDecoration(labelText: 'Year of study'),
          items: [
            const DropdownMenuItem<int?>(
              value: null,
              child: Text('Not specified'),
            ),
            for (var y = 1; y <= 12; y++)
              DropdownMenuItem<int?>(value: y, child: Text('Year $y')),
          ],
          onChanged: (v) => setState(() => _year = v),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _bio,
          maxLength: 160,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Bio',
            hintText: 'Building things, sharing ideas, finding my people.',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _interests,
          decoration: const InputDecoration(
            labelText: 'Interests',
            hintText: 'Technology, Design, Music',
          ),
        ),
        if (_error != null) ErrorNote(_error!),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving…' : 'Save profile'),
        ),
      ],
    ),
  );
}

class ConnectionsScreen extends StatefulWidget {
  const ConnectionsScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> {
  late final String _uid = context.read<ViewerData>().uid;
  late final Stream<List<Person>> _following = Db.people(_uid, 'following');
  late final Stream<List<Person>> _followers = Db.people(_uid, 'followers');

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Connections'),
          actions: [
            TextButton(
              onPressed: () => pushPage(context, const ExploreScreen()),
              child: const Text('Find people'),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Following'),
              Tab(text: 'Followers'),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              _PeopleList(
                stream: _following,
                empty: 'You aren\'t following anyone yet.',
              ),
              _PeopleList(stream: _followers, empty: 'No followers yet.'),
            ],
          ),
        ),
      ),
    );
  }
}

class _PeopleList extends StatelessWidget {
  const _PeopleList({required this.stream, required this.empty});
  final Stream<List<Person>> stream;
  final String empty;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Person>>(
    stream: stream,
    builder: (context, snap) {
      if (!snap.hasData) return const Loading();
      final list = snap.data!;
      if (list.isEmpty)
        return EmptyState(
          title: empty,
          text: 'Find campus members in Explore.',
        );
      return ListView(
        padding: const EdgeInsets.only(top: 12),
        children: [
          for (final person in list)
            PersonRow(
              initials: person.initials,
              name: person.fullName,
              detail: person.detail,
              onTap: () =>
                  pushPage(context, PersonProfileScreen(userId: person.id)),
              trailing: FollowButton(person: person),
            ),
        ],
      );
    },
  );
}
