import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

void main() => runApp(const VideoEditorApp());

class VideoEditorApp extends StatelessWidget {
  const VideoEditorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AI Video Editor',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF09090D),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B5CF6),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const EditorScreen(),
    );
  }
}

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  VideoPlayerController? _controller;
  String? _videoPath;
  String selectedTool = 'Edit';
  String selectedEffect = 'None';
  double trimStart = 0;
  double trimEnd = 1;

  final effects = const [
    'None', 'Cinematic', 'Glow', 'Shake', 'Blur', 'Retro', 'VHS', 'Dream',
  ];

  Future<void> importVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
    );
    if (result?.files.single.path == null) return;

    final path = result!.files.single.path!;
    await _controller?.dispose();

    final controller = VideoPlayerController.file(File(path));
    await controller.initialize();

    setState(() {
      _videoPath = path;
      _controller = controller;
      trimStart = 0;
      trimEnd = 1;
    });
    controller.play();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'AI Video Editor',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'AI Tools',
            onPressed: () => showAiSheet(context),
            icon: const Icon(Icons.auto_awesome),
          ),
          TextButton.icon(
            onPressed: () => showExportDialog(context),
            icon: const Icon(Icons.file_upload_outlined),
            label: const Text('Export'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(flex: 6, child: preview()),
            timeline(),
            tools(),
          ],
        ),
      ),
    );
  }

  Widget preview() {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      clipBehavior: Clip.antiAlias,
      child: _controller == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.movie_creation_outlined, size: 64),
                  const SizedBox(height: 14),
                  const Text('Import a video to start editing'),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: importVideo,
                    icon: const Icon(Icons.add),
                    label: const Text('Import Video'),
                  ),
                ],
              ),
            )
          : Stack(
              children: [
                Center(
                  child: AspectRatio(
                    aspectRatio: _controller!.value.aspectRatio,
                    child: VideoPlayer(_controller!),
                  ),
                ),
                Positioned(
                  left: 14,
                  bottom: 14,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      onPressed: () {
                        final c = _controller!;
                        setState(() {
                          c.value.isPlaying ? c.pause() : c.play();
                        });
                      },
                      icon: Icon(
                        _controller!.value.isPlaying
                            ? Icons.pause
                            : Icons.play_arrow,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 14,
                  top: 14,
                  child: Chip(
                    avatar: const Icon(Icons.auto_awesome, size: 16),
                    label: Text(selectedEffect),
                  ),
                ),
              ],
            ),
    );
  }

  Widget timeline() {
    return Container(
      height: 150,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Timeline',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const Spacer(),
              Text(_controller == null ? '00:00' : durationText()),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 54,
            decoration: BoxDecoration(
              color: const Color(0xFF15151D),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 14,
              itemBuilder: (_, i) => Container(
                width: 72,
                margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  gradient: LinearGradient(
                    colors: [
                      Colors.deepPurple.withOpacity(.7),
                      Colors.blue.withOpacity(.45),
                    ],
                  ),
                ),
                child: Center(
                  child: Text('${i + 1}', style: const TextStyle(fontSize: 10)),
                ),
              ),
            ),
          ),
          RangeSlider(
            values: RangeValues(trimStart, trimEnd),
            onChanged: (v) => setState(() {
              trimStart = v.start;
              trimEnd = v.end;
            }),
          ),
        ],
      ),
    );
  }

  String durationText() {
    final d = _controller?.value.duration ?? Duration.zero;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inMinutes)}:${two(d.inSeconds % 60)}';
  }

  Widget tools() {
    final tools = [
      ('Edit', Icons.content_cut),
      ('Effects', Icons.auto_fix_high),
      ('Text', Icons.title),
      ('Audio', Icons.music_note),
      ('AI', Icons.auto_awesome),
      ('Speed', Icons.speed),
      ('Filters', Icons.tune),
    ];

    return SizedBox(
      height: 92,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: tools.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final item = tools[i];
          final active = selectedTool == item.$1;
          return GestureDetector(
            onTap: () {
              setState(() => selectedTool = item.$1);
              if (item.$1 == 'Effects') showEffectsSheet(context);
              if (item.$1 == 'Text') showTextSheet(context);
              if (item.$1 == 'AI') showAiSheet(context);
            },
            child: Container(
              width: 72,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: active
                    ? Theme.of(context).colorScheme.primary.withOpacity(.22)
                    : const Color(0xFF15151D),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: active
                      ? Theme.of(context).colorScheme.primary
                      : Colors.white10,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item.$2),
                  const SizedBox(height: 5),
                  Text(item.$1, style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void showEffectsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(18),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: effects.map((e) {
            return FilterChip(
              label: Text(e),
              selected: selectedEffect == e,
              onSelected: (_) {
                setState(() => selectedEffect = e);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void showTextSheet(BuildContext context) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => Padding(
        padding: EdgeInsets.fromLTRB(
          18, 10, 18, MediaQuery.of(context).viewInsets.bottom + 18,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Animated Text',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Enter text',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            const Wrap(
              spacing: 8,
              children: [
                Chip(label: Text('Pop')),
                Chip(label: Text('Bounce')),
                Chip(label: Text('Typewriter')),
                Chip(label: Text('Neon')),
                Chip(label: Text('Glitch')),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Add Text Layer'),
            ),
          ],
        ),
      ),
    );
  }

  void showAiSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(18),
        children: [
          const Text('AI Studio',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Connect your preferred AI backend to activate these tools.'),
          const SizedBox(height: 14),
          for (final item in [
            ('Auto Captions', Icons.closed_caption),
            ('Background Removal', Icons.person_remove),
            ('Object Tracking', Icons.track_changes),
            ('AI Voiceover', Icons.record_voice_over),
            ('Script to Video', Icons.auto_stories),
            ('Beat Sync', Icons.graphic_eq),
          ])
            ListTile(
              leading: Icon(item.$2),
              title: Text(item.$1),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(context),
            ),
        ],
      ),
    );
  }

  void showExportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Export'),
        content: const Text(
          'This starter includes the editing interface. '
          'Add an FFmpeg/native rendering layer to produce the final edited video.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}