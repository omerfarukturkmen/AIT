import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:video_player/video_player.dart';

import '../../../app.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/form_issues.dart';
import '../../../models/pose_track.dart';
import '../../../models/set_video.dart';
import 'pose_painter.dart';
import 'replay_video.dart';

/// Lets the result screen ask the replay to show an issue (issue cards).
class PoseReplayController extends ChangeNotifier {
  String? _issue;

  /// Plays the first rep (or plank moment) with [code], in slow motion.
  void playIssue(String code) {
    _issue = code;
    notifyListeners();
  }

  String? _take() {
    final issue = _issue;
    _issue = null;
    return issue;
  }
}

/// The analyzed set played back with the skeleton drawn on it.
///
/// With [video] (the set just analyzed, still in memory) the user's own
/// video plays under the skeleton; without it (history) the skeleton moves
/// on a dark background. The skeleton turns red where the form slipped,
/// a counter follows the reps, and any rep can be replayed in slow motion.
class PoseReplay extends StatefulWidget {
  final PoseTrack track;
  final SetVideo? video;
  final PoseReplayController? controller;

  /// Tallest the video box gets; portrait videos are narrower then.
  final double maxHeight;

  const PoseReplay({
    super.key,
    required this.track,
    this.video,
    this.controller,
    this.maxHeight = 460,
  });

  @override
  State<PoseReplay> createState() => _PoseReplayState();
}

class _PoseReplayState extends State<PoseReplay>
    with SingleTickerProviderStateMixin {
  static const double _slow = 0.5;

  /// Drives the redraws while playing; the time comes from [_clock].
  late final Ticker _ticker;
  final Stopwatch _clock = Stopwatch()..start();

  /// Current replay time in milliseconds.
  final ValueNotifier<double> _position = ValueNotifier(0.0);

  ReplayVideo? _video;
  bool _videoReady = false;
  bool _loadingVideo = false;
  bool _playing = false;
  bool _showSkeleton = true;
  bool _atWorstMoment = false;
  double _speed = 1.0;

  // The player reports its position only a few times a second; between
  // reports the time is carried forward from the last one.
  double _reportedMs = 0;
  Duration _reportedAt = Duration.zero;
  Duration _lastTick = Duration.zero;

  VideoPlayerController? get _player =>
      _videoReady ? _video?.controller : null;

  double get _durationMs {
    final player = _player;
    if (player != null) {
      final ms = player.value.duration.inMilliseconds;
      if (ms > 0) return ms.toDouble();
    }
    return widget.track.durationMs + 300.0;
  }

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    widget.controller?.addListener(_onRequest);
    _loadingVideo = widget.video != null;
    _openVideo();
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onRequest);
    _ticker.dispose();
    _position.dispose();
    final video = _video;
    if (video != null) {
      video.controller.removeListener(_onVideoValue);
      unawaited(video.dispose());
    }
    super.dispose();
  }

  Future<void> _openVideo() async {
    final video = widget.video;
    if (video == null) return;
    ReplayVideo? opened;
    try {
      opened = await openReplayVideo(video.bytes, video.fileName);
      await opened.controller.initialize();
      if (!mounted) {
        await opened.dispose();
        return;
      }
      await opened.controller.setLooping(false);
      opened.controller.addListener(_onVideoValue);
      setState(() {
        _video = opened;
        _videoReady = true;
        _loadingVideo = false;
      });
    } catch (_) {
      // The video cannot be played here (e.g. a format the browser does
      // not support): the skeleton is shown on its own.
      try {
        await opened?.dispose();
      } catch (_) {
        // Nothing more to free.
      }
      if (mounted) setState(() => _loadingVideo = false);
    }
  }

  void _onVideoValue() {
    final value = _video?.controller.value;
    if (value == null) return;
    final ms = value.position.inMilliseconds.toDouble();
    if (ms != _reportedMs) {
      _reportedMs = ms;
      _reportedAt = _clock.elapsed;
    }
    final ended =
        !value.isPlaying &&
        value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(milliseconds: 100);
    if (_playing && ended) {
      setState(() => _playing = false);
      _syncTicker();
      _position.value = _durationMs;
    }
  }

  void _onTick(Duration _) {
    final now = _clock.elapsed;
    final dt = (now - _lastTick).inMicroseconds / 1000.0;
    _lastTick = now;
    final player = _player;
    if (player != null) {
      final value = player.value;
      var ms = _reportedMs;
      if (value.isPlaying) {
        ms += (now - _reportedAt).inMicroseconds / 1000.0 * value.playbackSpeed;
      }
      ms = ms.clamp(0.0, _durationMs).toDouble();
      // A late position report must not pull the skeleton back.
      final current = _position.value;
      if (value.isPlaying && ms < current && current - ms < 150) {
        ms = current;
      }
      _position.value = ms;
      return;
    }
    if (!_playing) return;
    var ms = _position.value + dt * _speed;
    if (ms >= _durationMs) {
      ms = _durationMs;
      setState(() => _playing = false);
      _syncTicker();
    }
    _position.value = ms;
  }

  void _syncTicker() {
    if (_playing && !_ticker.isActive) {
      _lastTick = _clock.elapsed;
      _ticker.start();
    } else if (!_playing && _ticker.isActive) {
      _ticker.stop();
    }
  }

  Future<void> _seek(double ms) async {
    final target = ms.clamp(0.0, _durationMs).toDouble();
    _position.value = target;
    _reportedMs = target;
    _reportedAt = _clock.elapsed;
    final player = _player;
    if (player != null) {
      await player.seekTo(Duration(milliseconds: target.round()));
    }
  }

  Future<void> _play() async {
    if (_position.value >= _durationMs - 50) await _seek(0);
    final player = _player;
    if (player != null) {
      await player.setPlaybackSpeed(_speed);
      await player.play();
    }
    _reportedMs = _position.value;
    _reportedAt = _clock.elapsed;
    if (!mounted) return;
    setState(() {
      _playing = true;
      _atWorstMoment = false;
    });
    _syncTicker();
  }

  Future<void> _pause() async {
    await _player?.pause();
    if (!mounted) return;
    setState(() => _playing = false);
    _syncTicker();
  }

  Future<void> _togglePlay() => _playing ? _pause() : _play();

  Future<void> _setSpeed(double speed) async {
    _reportedMs = _position.value;
    _reportedAt = _clock.elapsed;
    setState(() => _speed = speed);
    await _player?.setPlaybackSpeed(speed);
  }

  /// Plays from just before [startMs], in slow motion.
  Future<void> _playFrom(int startMs) async {
    await _pause();
    await _setSpeed(_slow);
    await _seek(startMs.toDouble());
    await _play();
  }

  Future<void> _playRep(PoseRep rep) => _playFrom(widget.track.jumpTime(rep));

  void _onRequest() {
    final code = widget.controller?._take();
    if (code == null) return;
    final track = widget.track;
    if (track.hold) {
      for (final event in track.events) {
        if (event.code == code) {
          _playFrom(
            (event.start - PoseTrack.leadInMs).clamp(0, event.start).toInt(),
          );
          return;
        }
      }
      return;
    }
    for (final rep in track.reps) {
      if (rep.errors.contains(code)) {
        _playRep(rep);
        return;
      }
    }
  }

  Future<void> _showWorstMoment() async {
    final highlight = widget.track.highlight;
    if (highlight == null) return;
    await _pause();
    await _seek(highlight.time.toDouble());
    if (mounted) setState(() => _atWorstMoment = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final track = widget.track;
    final highlight = track.highlight;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final aspect = track.aspectRatio;
            var width = constraints.maxWidth;
            var height = width / aspect;
            if (height > widget.maxHeight) {
              height = widget.maxHeight;
              width = height * aspect;
            }
            return Center(
              child: SizedBox(
                width: width,
                height: height,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.lg),
                  child: _stage(context),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: Gap.sm),
        Row(
          children: [
            IconButton.filledTonal(
              key: const Key('replay_play'),
              tooltip: _playing ? l10n.replayPause : l10n.replayPlay,
              onPressed: _togglePlay,
              icon: Icon(
                _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
            const SizedBox(width: Gap.xs),
            Expanded(
              child: ValueListenableBuilder<double>(
                valueListenable: _position,
                builder: (context, ms, _) => _Timeline(
                  track: track,
                  positionMs: ms,
                  durationMs: _durationMs,
                  onSeek: (target) {
                    setState(() => _atWorstMoment = false);
                    _seek(target);
                  },
                ),
              ),
            ),
            TextButton(
              key: const Key('replay_speed'),
              onPressed: () => _setSpeed(_speed == 1.0 ? _slow : 1.0),
              child: Text(_speed == 1.0 ? '1x' : '0.5x'),
            ),
            IconButton(
              key: const Key('replay_skeleton'),
              tooltip: l10n.replaySkeleton,
              onPressed: () => setState(() => _showSkeleton = !_showSkeleton),
              icon: Icon(
                _showSkeleton
                    ? Icons.accessibility_new_rounded
                    : Icons.person_off_outlined,
              ),
            ),
          ],
        ),
        if ((!track.hold && track.reps.isNotEmpty) || highlight != null)
          Wrap(
            spacing: Gap.xs,
            runSpacing: Gap.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (highlight != null)
                ActionChip(
                  key: const Key('replay_worst'),
                  avatar: const Icon(
                    Icons.center_focus_strong_rounded,
                    size: 18,
                    color: skeletonIssueColor,
                  ),
                  label: Text(l10n.replayWorstMoment),
                  onPressed: _showWorstMoment,
                ),
              if (!track.hold)
                for (final rep in track.reps)
                  ActionChip(
                    key: Key('replay_rep_${rep.number}'),
                    tooltip: l10n.replayRepTooltip(rep.number),
                    avatar: CircleAvatar(
                      radius: 5,
                      backgroundColor: _repColor(context, rep),
                    ),
                    label: Text('${rep.number}'),
                    onPressed: () => _playRep(rep),
                  ),
            ],
          ),
      ],
    );
  }

  Widget _stage(BuildContext context) {
    final player = _player;
    final track = widget.track;
    return GestureDetector(
      onTap: _togglePlay,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (player != null)
            VideoPlayer(player)
          else
            const ColoredBox(color: Color(0xFF101418)),
          ValueListenableBuilder<double>(
            valueListenable: _position,
            builder: (context, ms, _) {
              final issue = track.issueAt(ms);
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (_showSkeleton)
                    CustomPaint(
                      painter: PosePainter(
                        frame: track.frameAt(ms),
                        flagged: issue?.flagged ?? FlaggedParts.none,
                        metricJoint: track.metricJoint,
                        bodyLine: track.hold,
                      ),
                    ),
                  Positioned(
                    left: Gap.sm,
                    top: Gap.sm,
                    child: _Badge(
                      key: const Key('replay_counter'),
                      text: track.hold
                          ? _clockText(track.heldSecondsAt(ms))
                          : context.l10n.replayRepCounter(
                              track.repsDoneAt(ms),
                              track.reps.length,
                            ),
                    ),
                  ),
                  if (issue?.code case final code?)
                    Positioned(
                      top: Gap.sm,
                      right: Gap.sm,
                      left: 96,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: _Badge(
                          key: const Key('replay_issue'),
                          color: skeletonIssueColor,
                          text: _issueText(context, code, issue!.rep),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          if (_atWorstMoment)
            Positioned(
              left: Gap.sm,
              right: Gap.sm,
              bottom: Gap.sm,
              child: Center(
                child: _Badge(text: context.l10n.replayWorstMoment),
              ),
            ),
          if (_loadingVideo)
            const Center(child: CircularProgressIndicator())
          else if (!_playing)
            const Center(
              child: IgnorePointer(
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0x8A000000),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _issueText(BuildContext context, String code, int? rep) {
    final title = formIssue(context.l10n, code).title;
    return rep == null ? title : context.l10n.replayRepIssue(rep, title);
  }

  static String _clockText(double seconds) {
    final whole = seconds.floor();
    return '${whole ~/ 60}:${(whole % 60).toString().padLeft(2, '0')}';
  }

  static Color _repColor(BuildContext context, PoseRep rep) {
    if (!rep.valid) return context.tokens.danger;
    if (rep.hasIssues) return context.tokens.warning;
    return context.tokens.success;
  }
}

/// Small rounded label over the video.
class _Badge extends StatelessWidget {
  final String text;
  final Color? color;

  const _Badge({super.key, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color ?? const Color(0xB3000000),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Seek bar with the reps marked on it: green fine, amber a form note,
/// red a rep that did not count (plank: red where the form slipped).
class _Timeline extends StatelessWidget {
  final PoseTrack track;
  final double positionMs;
  final double durationMs;
  final ValueChanged<double> onSeek;

  const _Timeline({
    required this.track,
    required this.positionMs,
    required this.durationMs,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void seekAt(double dx) {
          if (width <= 0 || durationMs <= 0) return;
          onSeek((dx / width).clamp(0.0, 1.0).toDouble() * durationMs);
        }

        return GestureDetector(
          key: const Key('replay_timeline'),
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => seekAt(details.localPosition.dx),
          onHorizontalDragUpdate: (details) =>
              seekAt(details.localPosition.dx),
          child: SizedBox(
            height: 36,
            width: double.infinity,
            child: CustomPaint(
              painter: _TimelinePainter(
                track: track,
                progress: durationMs <= 0
                    ? 0
                    : (positionMs / durationMs).clamp(0.0, 1.0).toDouble(),
                durationMs: durationMs,
                base: tokens.border,
                good: tokens.success,
                note: tokens.warning,
                bad: tokens.danger,
                head: context.colors.primary,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TimelinePainter extends CustomPainter {
  final PoseTrack track;
  final double progress;
  final double durationMs;
  final Color base;
  final Color good;
  final Color note;
  final Color bad;
  final Color head;

  const _TimelinePainter({
    required this.track,
    required this.progress,
    required this.durationMs,
    required this.base,
    required this.good,
    required this.note,
    required this.bad,
    required this.head,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    const inset = 8.0;
    final width = size.width - 2 * inset;
    if (width <= 0 || durationMs <= 0) return;
    double x(num ms) =>
        inset + (ms / durationMs).clamp(0.0, 1.0).toDouble() * width;

    final line = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(inset, y),
      Offset(inset + width, y),
      line
        ..color = base
        ..strokeWidth = 4,
    );

    void span(int start, int end, Color color) {
      canvas.drawLine(
        Offset(x(start), y),
        Offset(x(end), y),
        Paint()
          ..color = color
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
    }

    if (track.hold) {
      for (final rep in track.reps) {
        span(rep.start, rep.end, good);
      }
      for (final event in track.events) {
        span(event.start, event.end, bad);
      }
    } else {
      for (final rep in track.reps) {
        span(
          rep.start,
          rep.end,
          !rep.valid
              ? bad
              : rep.hasIssues
              ? note
              : good,
        );
      }
    }

    final px = inset + progress * width;
    canvas.drawLine(
      Offset(px, y - 10),
      Offset(px, y + 10),
      Paint()
        ..color = head
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(px, y), 6, Paint()..color = head);
  }

  @override
  bool shouldRepaint(_TimelinePainter old) =>
      old.progress != progress ||
      old.durationMs != durationMs ||
      old.track != track ||
      old.base != base;
}
