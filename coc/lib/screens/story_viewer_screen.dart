import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/models.dart';
import '../services/db.dart';
import '../state/viewer.dart';

/// Full-screen story viewer (Instagram style). Shows one author's stories,
/// auto-advances every [kStoryDuration] seconds and marks them as viewed.
class StoryViewerScreen extends StatefulWidget {
  const StoryViewerScreen({super.key, required this.authorId});
  final String authorId;

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen> {
  static const Duration _duration = Duration(seconds: 5);
  late final Stream<List<Story>> _stories = Db.stories();
  int _index = 0;
  List<Story> _list = <Story>[];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _markViewed();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_duration, (_) => _advance(1));
  }

  Future<void> _advance(int dir) async {
    _timer?.cancel();
    final leaving = _current;
    final me = context.read<ViewerData>().uid;
    if (leaving != null && mounted) {
      try {
        await Db.viewStory(leaving.id, me);
      } catch (_) {}
    }
    if (!mounted) return;
    final next = _index + dir;
    if (next < 0 || next >= _list.length) {
      Navigator.pop(context);
      return;
    }
    setState(() => _index = next);
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Story? get _current => _index < _list.length ? _list[_index] : null;

  Future<void> _markViewed() async {
    final c = _current;
    if (c != null) {
      try {
        await Db.viewStory(c.id, context.read<ViewerData>().uid);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Story>>(
      stream: _stories,
      builder: (context, snap) {
        final all = snap.data ?? <Story>[];
        _list = all.where((s) => s.authorId == widget.authorId && !s.isExpired).toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        if (_list.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) Navigator.pop(context);
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final current = _current!;
        final progress = List.generate(_list.length, (i) {
          final done = i < _index;
          return Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: (done ? Colors.white : Colors.white38).withAlpha(180),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          );
        });

        return Scaffold(
          backgroundColor: Colors.black,
          body: GestureDetector(
            onTapDown: (d) {
              final dx = d.localPosition.dx;
              final width = MediaQuery.of(context).size.width;
              if (dx < width * 0.25) {
                _advance(-1);
              } else if (dx > width * 0.75) {
                _advance(1);
              }
            },
            child: Stack(children: [
              SafeArea(
                child: Column(children: [
                  const SizedBox(height: 10),
                  Row(children: [
                    const SizedBox(width: 12),
                    ...progress,
                    const Spacer(),
                    IconButton(
                      tooltip: 'Close',
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                  ]),
                ]),
              ),
              Align(
                alignment: Alignment.center,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: current.mediaUrl.startsWith('asset:')
                      ? Image.asset('assets/images/${current.mediaUrl.substring(6)}',
                          fit: BoxFit.cover, width: double.infinity, height: double.infinity)
                      : Image.network(current.mediaUrl,
                          fit: BoxFit.cover, width: double.infinity, height: double.infinity,
                          errorBuilder: (_, _, _) => Container(color: const Color(0xFF1A1A1A))),
                ),
              ),
              Positioned(
                bottom: 66,
                left: 0,
                right: 0,
                child: Column(children: [
                  Text(current.author,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text('${timeAgo(current.createdAt)} · story',
                      style: const TextStyle(fontSize: 12, color: Colors.white70)),
                ]),
              ),
            ]),
          ),
        );
      },
    );
  }
}