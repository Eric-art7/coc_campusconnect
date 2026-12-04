import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/models.dart';
import '../core/theme.dart';
import '../services/db.dart';
import '../state/viewer.dart';
import '../screens/story_viewer_screen.dart';
import '../widgets/common.dart';
import '../widgets/nav.dart';

/// Instagram-style horizontal row of stories shown at the top of the feed.
class StoryStrip extends StatelessWidget {
  const StoryStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final v = context.watch<ViewerData>();

    return StreamBuilder<List<Story>>(
      stream: Db.stories(),
      builder: (context, snap) {
        final stories = (snap.data ?? <Story>[])..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        final own = stories.where((s) => s.authorId == v.uid).toList();
        final others = stories.where((s) => s.authorId != v.uid).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(children: [
                Text('Stories', style: Txt.h2(context)),
                const Spacer(),
                TextButton(
                  onPressed: () => _addStory(context, v),
                  child: const Text('Add your story'),
                ),
              ]),
            ),
            SizedBox(
              height: 94,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _OwnStoryTile(viewer: v, hasStory: own.isNotEmpty, onAdd: () => _addStory(context, v)),
                  for (final s in others.take(8)) _StoryTile(story: s, viewer: v),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _addStory(BuildContext context, ViewerData v) async {
    final c = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add to your story'),
        content: TextField(
          controller: c,
          maxLines: 1,
          decoration: const InputDecoration(hintText: 'Image or video URL'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (res == null || res.isEmpty || !context.mounted) return;
    try {
      await Db.createStory(v.me, mediaUrl: res);
      if (context.mounted) toast(context, 'Story added (expires in 24 hours).');
    } catch (e) {
      if (context.mounted) toastError(context, e);
    }
  }
}

class _OwnStoryTile extends StatelessWidget {
  const _OwnStoryTile({required this.viewer, required this.hasStory, required this.onAdd});
  final ViewerData viewer;
  final bool hasStory;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return GestureDetector(
      onTap: hasStory ? () => pushPage(context, StoryViewerScreen(authorId: viewer.uid)) : onAdd,
      child: Container(
        width: 72,
        margin: const EdgeInsets.only(right: 10),
        child: Column(children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5B49DF), Color(0xFF8E80FF)],
                  ),
                  borderRadius: BorderRadius.circular(34),
                ),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.transparent,
                  child: Text(
                    viewer.me.initials,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ),
              if (hasStory)
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                        color: p.success, shape: BoxShape.circle, border: Border.all(color: p.bg, width: 2)),
                    child: const Icon(Icons.check, size: 10, color: Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Your story', style: TextStyle(fontSize: 11, color: p.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('+', style: TextStyle(fontSize: 16, color: p.primary, fontWeight: FontWeight.w800)),
        ]),
      ),
    );
  }
}

class _StoryTile extends StatelessWidget {
  const _StoryTile({required this.story, required this.viewer});
  final Story story;
  final ViewerData viewer;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final viewed = story.hasViewed(viewer.uid);
    return GestureDetector(
      onTap: () => pushPage(context, StoryViewerScreen(authorId: story.authorId)),
      child: Container(
        width: 72,
        margin: const EdgeInsets.only(right: 10),
        child: Column(children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  gradient: viewed ? null : const LinearGradient(colors: [Color(0xFF5B49DF), Color(0xFF8E80FF)]),
                  color: viewed ? p.line : null,
                  borderRadius: BorderRadius.circular(34),
                  border: viewed ? Border.all(color: p.primary, width: 2.5) : null,
                ),
                child: CircleAvatar(
                  radius: viewed ? 25 : 26,
                  backgroundColor: Colors.transparent,
                  child: Avatar(story.initials, radius: viewed ? 25 : 26),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(story.author, style: TextStyle(fontSize: 11, color: p.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
    );
  }
}