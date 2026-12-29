
import 'package:go_router/go_router.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:learn_relay/core/network/api_error.dart';
import 'package:learn_relay/core/routes/route_name.dart';
import 'package:learn_relay/core/theme/theme.dart';
import 'package:learn_relay/core/utils/common_widget/common_widgets.dart';
import 'package:learn_relay/core/utils/json.dart';
import 'package:learn_relay/features/learning/riverpod/learning_controller.dart';
import 'package:learn_relay/features/notes/presentation/widgets/note_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'lesson_format.dart';

class LessonScreen extends StatefulWidget {
  final LearningController vm;
  final J lesson;
  const LessonScreen(this.vm, this.lesson, {super.key});
  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen>
    with WidgetsBindingObserver {
  VideoPlayerController? player;
  PdfControllerPinch? pdf;
  String? error, pdfUrl;
  bool loading = false, done = false;
  int lastSaved = -1;
  Timer? timer;
  bool lowData = false, closing = false;

  LearningController get vm => widget.vm;
  J get l => widget.lesson;
  String get id => s(l, 'id');
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (l['type'] != 'article') unawaited(load());
    timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => unawaited(savePosition()),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      player?.pause();
      unawaited(savePosition());
    }
  }

  Future<void> savePosition({bool force = false}) async {
    final p = player;
    if (p == null || !p.value.isInitialized) return;
    final seconds = p.value.position.inSeconds;
    final duration = p.value.duration.inSeconds;
    final finished = duration > 0 && seconds >= duration - 1 && seconds > 0;
    if (force ||
        finished ||
        lastSaved < 0 ||
        (seconds - lastSaved).abs() >= 5) {
      lastSaved = seconds;
      try {
        await vm.saveProgress(id, seconds, complete: finished);
      } catch (_) {
        if (mounted) {
          setState(
            () => error = 'Progress could not be saved to device storage.',
          );
        }
      }
    }
  }

  Future<void> load() async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await savePosition(force: true);
      await player?.dispose();
      player = null;
      pdf?.dispose();
      pdf = null;
      pdfUrl = null;
      final local = await vm.localPath(id);
      J info = {};
      if (local == null) info = await vm.playback(l);
      if (!mounted) return;
      if (l['type'] == 'pdf') {
        if (kIsWeb) {
          pdfUrl = s(info, 'url');
        } else if (local != null) {
          pdf = PdfControllerPinch(document: PdfDocument.openFile(local));
        } else {
          final bytes = await vm.readPdf(info);
          if (!mounted) return;
          pdf = PdfControllerPinch(document: PdfDocument.openData(bytes));
        }
      } else {
        final url = lowData && s(info, 'hlsUrl').isNotEmpty
            ? s(info, 'hlsUrl')
            : s(info, 'url');
        final controller = local != null
            ? VideoPlayerController.file(File(local))
            : VideoPlayerController.networkUrl(Uri.parse(url));
        player = controller;
        await controller.initialize().timeout(const Duration(seconds: 24));
        if (!mounted) {
          await controller.dispose();
          return;
        }
        final localProgress = vm.progress(id);
        final position = localProgress.isNotEmpty
            ? n(localProgress, 'positionSeconds')
            : n(info, 'resumeAtSeconds');
        if (position > 0 && controller.value.duration.inSeconds > position) {
          await controller.seekTo(Duration(seconds: position));
        }
        controller.addListener(_playerChanged);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error =
              'Couldn’t open this lesson. ${e is ApiError ? e.message : 'Check your connection or use an offline copy.'}',
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _playerChanged() {
    if (!mounted) return;
    if (player?.value.hasError == true) {
      setState(
        () => error =
            'Playback stopped. Retry to refresh the media link, or use a saved copy.',
      );
      unawaited(savePosition(force: true));
    } else {
      setState(() {});
    }
  }

  Future<void> complete() async {
    if (done) return;
    setState(() => done = true);
    try {
      await vm.saveProgress(
        id,
        player?.value.position.inSeconds ??
            n(vm.progress(id), 'positionSeconds'),
        complete: true,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              vm.online
                  ? 'Lesson completed. Syncing your progress.'
                  : 'Lesson completed and saved on this device.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => done = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    unawaited(savePosition(force: true));
    player?.removeListener(_playerChanged);
    player?.dispose();
    pdf?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          final current = vm.progress(id);
          final isDone = vm.completed(id);
          final canSave = vm.enrolled(s(l, 'courseId'));
          final next = vm
              .lessons(s(l, 'courseId'))
              .where(
                (x) => n(x, 'position') > n(l, 'position') && vm.canAccess(x),
              )
              .firstOrNull;
          return Scaffold(
            appBar: AppBar(
              title: Text('Lesson ${n(l, 'position')}'),
              actions: [
                if (canSave)
                  IconButton(
                    tooltip: 'Add a study note',
                    onPressed: () => noteDialog(
                      context,
                      vm,
                      l,
                      at: player?.value.position.inSeconds,
                    ),
                    icon: const Icon(Icons.note_add_outlined, color: green),
                  ),
              ],
            ),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Row(
                      children: [
                        Tag(lessonLabel(l), icon: lessonIcon(l)),
                        const SizedBox(width: 8),
                        if (isDone)
                          const Tag('Completed',
                              icon: Icons.check_circle_outline)
                        else if (vm.readyOffline(l))
                          const Tag(
                            'Offline ready',
                            icon: Icons.cloud_done_outlined,
                          ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Text(
                      s(l, 'title'),
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 7),
                    Text(
                      s(vm.course(s(l, 'courseId')), 'title'),
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(height: 20),
                    if (l['type'] == 'article')
                      Panel(
                        child: SelectableText(
                          s(l, 'content',
                              'This article has no available text.'),
                          style: const TextStyle(
                            fontSize: 17,
                            height: 1.65,
                            color: ink,
                          ),
                        ),
                      )
                    else if (loading)
                      const Panel(
                        child: Column(
                          children: [
                            SizedBox(height: 30),
                            CircularProgressIndicator(),
                            SizedBox(height: 15),
                            Text('Opening learning material…'),
                            SizedBox(height: 30),
                          ],
                        ),
                      )
                    else if (error != null)
                      Empty(
                        Icons.wifi_off_rounded,
                        'Unable to open lesson',
                        error!,
                        action: FilledButton.icon(
                          onPressed: load,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      )
                    else if (l['type'] == 'pdf') ...[
                      if (pdf != null)
                        SizedBox(
                            height: 480, child: PdfViewPinch(controller: pdf!))
                      else if (pdfUrl != null)
                        Panel(
                          child: FilledButton.icon(
                            onPressed: () => launchUrl(
                              Uri.parse(pdfUrl!),
                              mode: LaunchMode.externalApplication,
                            ),
                            icon: const Icon(Icons.open_in_new),
                            label: const Text('Open PDF'),
                          ),
                        ),
                    ] else if (player != null && player!.value.isInitialized)
                      mediaPanel(),
                    const SizedBox(height: 16),
                    if (l['type'] == 'video' && !vm.readyOffline(l))
                      SwitchListTile(
                        value: lowData,
                        onChanged: (v) {
                          setState(() => lowData = v);
                          unawaited(load());
                        },
                        title: const Text('Prefer adaptive stream'),
                        subtitle: const Text(
                          'Uses HLS when offered by the server.',
                        ),
                        secondary:
                            const Icon(Icons.data_saver_on, color: green),
                      ),
                    if (canSave) ...[
                      Panel(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Icon(
                              vm.pending > 0
                                  ? Icons.cloud_upload_outlined
                                  : Icons.cloud_done_outlined,
                              color: green,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                vm.storageError ??
                                    (vm.pending > 0
                                        ? 'Saved locally • waiting for sync'
                                        : 'Your progress is stored on this device'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            if (n(current, 'positionSeconds') > 0)
                              Text(
                                timeLabel(n(current, 'positionSeconds')),
                                style: const TextStyle(color: muted),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: isDone || done ? null : complete,
                        icon: Icon(
                          isDone ? Icons.check_circle : Icons.task_alt_rounded,
                        ),
                        label: Text(
                          isDone ? 'Lesson completed' : 'Mark as completed',
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed:
                            vm.readyOffline(l) || vm.downloading.containsKey(id)
                                ? null
                                : () => report(
                                      context,
                                      () => vm.download(l),
                                      success: 'Saved for offline learning',
                                    ),
                        icon: Icon(
                          vm.readyOffline(l)
                              ? Icons.download_done
                              : Icons.download_outlined,
                        ),
                        label: Text(
                          vm.readyOffline(l)
                              ? 'Available offline'
                              : vm.downloading.containsKey(id)
                                  ? 'Downloading…'
                                  : 'Download for offline',
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => noteDialog(
                          context,
                          vm,
                          l,
                          at: player?.value.position.inSeconds,
                        ),
                        icon: const Icon(Icons.edit_note),
                        label: const Text('Make a study note'),
                      ),
                    ],
                    if (next != null) ...[
                      const SizedBox(height: 9),
                      TextButton.icon(
                        onPressed: () async {
                          await savePosition(force: true);
                          if (context.mounted) {
                            await vm.openLesson(s(next, 'id'));
                            if (context.mounted) {
                              context.pushReplacementNamed(RouteName.lesson,
                                  pathParameters: {'lessonId': s(next, 'id')});
                            }
                          }
                        },
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Next lesson'),
                      ),
                    ],
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          );
        },
      );
  Widget mediaPanel() {
    final p = player!,
        v = p.value,
        dur = v.duration.inMilliseconds,
        position = v.position.inMilliseconds.clamp(0, dur > 0 ? dur : 1);
    return Panel(
      color: ink,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          if (l['type'] == 'video')
            AspectRatio(
              aspectRatio: v.aspectRatio > 0 ? v.aspectRatio : 16 / 9,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: VideoPlayer(p),
                  ),
                  if (v.isBuffering)
                    const CircularProgressIndicator(color: Colors.white),
                ],
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.all(24),
              child: Icon(Icons.graphic_eq, size: 66, color: Color(0xFFD7EF92)),
            ),
          Slider(
            value: position.toDouble(),
            max: dur > 0 ? dur.toDouble() : 1,
            onChanged: (x) => p.seekTo(Duration(milliseconds: x.round())),
            activeColor: const Color(0xFFD7EF92),
            inactiveColor: const Color(0xFF41675D),
          ),
          Row(
            children: [
              Text(
                timeLabel(v.position.inSeconds),
                style: const TextStyle(color: Colors.white70),
              ),
              const Spacer(),
              IconButton(
                color: Colors.white,
                tooltip: 'Back 10 seconds',
                onPressed: () => p.seekTo(
                  Duration(
                    seconds: (v.position.inSeconds - 10).clamp(
                      0,
                      v.duration.inSeconds,
                    ),
                  ),
                ),
                icon: const Icon(Icons.replay_10),
              ),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFD7EF92),
                  foregroundColor: ink,
                ),
                tooltip: v.isPlaying ? 'Pause' : 'Play',
                onPressed: () async {
                  if (v.isPlaying) {
                    await p.pause();
                    await savePosition(force: true);
                  } else {
                    await p.play();
                  }
                },
                icon: Icon(v.isPlaying ? Icons.pause : Icons.play_arrow),
              ),
              IconButton(
                color: Colors.white,
                tooltip: 'Forward 10 seconds',
                onPressed: () => p.seekTo(
                  Duration(
                    seconds: (v.position.inSeconds + 10).clamp(
                      0,
                      v.duration.inSeconds,
                    ),
                  ),
                ),
                icon: const Icon(Icons.forward_10),
              ),
              const Spacer(),
              Text(
                timeLabel(v.duration.inSeconds),
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
