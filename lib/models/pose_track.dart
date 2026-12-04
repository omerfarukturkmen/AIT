import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../l10n/form_issues.dart';

/// Body parts the replay colours when a form issue happens.
enum BodyPart { head, torso, arms, legs }

/// Joint indices of the server payload (ai/src/pose_track.py, JOINTS).
abstract final class Joint {
  static const nose = 0;
  static const lShoulder = 1;
  static const rShoulder = 2;
  static const lElbow = 3;
  static const rElbow = 4;
  static const lWrist = 5;
  static const rWrist = 6;
  static const lHip = 7;
  static const rHip = 8;
  static const lKnee = 9;
  static const rKnee = 10;
  static const lAnkle = 11;
  static const rAnkle = 12;
  static const count = 13;

  static const names = [
    'nose',
    'l_shoulder',
    'r_shoulder',
    'l_elbow',
    'r_elbow',
    'l_wrist',
    'r_wrist',
    'l_hip',
    'r_hip',
    'l_knee',
    'r_knee',
    'l_ankle',
    'r_ankle',
  ];
}

/// One bone of the drawn skeleton and the body part it belongs to.
typedef Bone = ({int a, int b, BodyPart region});

/// Bones drawn between joints. The head is drawn separately (nose to the
/// middle of the shoulders).
const List<Bone> skeletonBones = [
  (a: Joint.lShoulder, b: Joint.rShoulder, region: BodyPart.torso),
  (a: Joint.lShoulder, b: Joint.lHip, region: BodyPart.torso),
  (a: Joint.rShoulder, b: Joint.rHip, region: BodyPart.torso),
  (a: Joint.lHip, b: Joint.rHip, region: BodyPart.torso),
  (a: Joint.lShoulder, b: Joint.lElbow, region: BodyPart.arms),
  (a: Joint.lElbow, b: Joint.lWrist, region: BodyPart.arms),
  (a: Joint.rShoulder, b: Joint.rElbow, region: BodyPart.arms),
  (a: Joint.rElbow, b: Joint.rWrist, region: BodyPart.arms),
  (a: Joint.lHip, b: Joint.lKnee, region: BodyPart.legs),
  (a: Joint.lKnee, b: Joint.lAnkle, region: BodyPart.legs),
  (a: Joint.rHip, b: Joint.rKnee, region: BodyPart.legs),
  (a: Joint.rKnee, b: Joint.rAnkle, region: BodyPart.legs),
];

/// Body part of each joint (for colouring the joint dots).
BodyPart jointPart(int joint) => switch (joint) {
  Joint.nose => BodyPart.head,
  Joint.lShoulder || Joint.rShoulder || Joint.lHip || Joint.rHip =>
    BodyPart.torso,
  Joint.lElbow || Joint.rElbow || Joint.lWrist || Joint.rWrist =>
    BodyPart.arms,
  _ => BodyPart.legs,
};

/// Which parts an issue marks; [whole] marks the whole skeleton (tempo).
class FlaggedParts {
  final Set<BodyPart> parts;
  final bool whole;

  const FlaggedParts(this.parts, {this.whole = false});

  static const none = FlaggedParts(<BodyPart>{});

  bool get isEmpty => !whole && parts.isEmpty;

  bool contains(BodyPart part) => whole || parts.contains(part);

  static FlaggedParts fromCodes(Iterable<String> names) {
    final parts = <BodyPart>{};
    var whole = false;
    for (final name in names) {
      switch (name) {
        case 'all':
          whole = true;
        case 'head':
          parts.add(BodyPart.head);
        case 'torso':
          parts.add(BodyPart.torso);
        case 'arms':
          parts.add(BodyPart.arms);
        case 'legs':
          parts.add(BodyPart.legs);
      }
    }
    return FlaggedParts(parts, whole: whole);
  }
}

/// One rep (for a plank: one hold) with its video times in milliseconds.
class PoseRep {
  final int number;
  final int start;
  final int end;

  /// Deepest moment of the rep, when known.
  final int? bottom;
  final bool valid;

  /// Canonical issue codes, as on the result screen.
  final List<String> errors;
  final FlaggedParts flagged;

  const PoseRep({
    required this.number,
    required this.start,
    required this.end,
    this.bottom,
    this.valid = true,
    this.errors = const [],
    this.flagged = FlaggedParts.none,
  });

  bool get hasIssues => errors.isNotEmpty;
}

/// A timed plank issue (hips sagging from 14.8 s to 18.0 s...).
class PoseEvent {
  final String code;
  final int start;
  final int end;
  final FlaggedParts flagged;

  const PoseEvent({
    required this.code,
    required this.start,
    required this.end,
    this.flagged = FlaggedParts.none,
  });
}

/// The set's worst moment, shown as a still frame.
class PoseHighlight {
  final int time;
  final int? rep;
  final String? code;

  const PoseHighlight({required this.time, this.rep, this.code});
}

/// Joints at one moment: normalized (0-1) image positions, null when the
/// joint is not drawn, and the exercise's joint angle in degrees.
class PoseFrame {
  final List<Offset?> joints;
  final double? angle;

  const PoseFrame(this.joints, this.angle);
}

/// What is wrong at one moment of the replay.
class ActiveIssue {
  final FlaggedParts flagged;

  /// Canonical issue code to name, when there is one.
  final String? code;

  /// Rep the moment belongs to (null for a plank).
  final int? rep;

  const ActiveIssue(this.flagged, {this.code, this.rep});
}

/// Joint positions over the video, from GET /analysis/{id}/pose.
class PoseTrack {
  /// Size of the analyzed (upright) frame; its aspect ratio sizes the
  /// replay so the skeleton sits exactly on the video.
  final int width;
  final int height;

  /// Sample times (ms) and, per sample, x/y per joint in 0-1000 (-1:
  /// hidden).
  final List<int> times;
  final List<List<int>> points;

  /// Joint the angle is shown next to (`knee`, `elbow`, `hip`) and one
  /// angle per sample.
  final String? metricJoint;
  final List<int?> angles;

  /// A plank: one hold, timed issues ([events]) instead of reps.
  final bool hold;
  final List<PoseRep> reps;
  final List<PoseEvent> events;
  final PoseHighlight? highlight;

  const PoseTrack({
    required this.width,
    required this.height,
    required this.times,
    required this.points,
    this.metricJoint,
    this.angles = const [],
    this.hold = false,
    this.reps = const [],
    this.events = const [],
    this.highlight,
  });

  /// Samples further apart than this are a gap: nothing is drawn there.
  static const int maxGapMs = 400;

  /// How far before the first / after the last sample a pose is still shown.
  static const int edgeMs = 150;

  /// Milliseconds before a rep's start where "jump to rep" begins, so the
  /// movement is seen from its start.
  static const int leadInMs = 600;

  double get aspectRatio =>
      width > 0 && height > 0 ? width / height : 9 / 16;

  /// Length of the tracked part of the video.
  int get durationMs => times.isEmpty ? 0 : times.last;

  /// Parses the payload; null when it is missing, of another version or
  /// malformed (the replay is then simply not shown).
  static PoseTrack? fromJson(Object? json) {
    if (json is! Map) return null;
    try {
      if (json['v'] != 1) return null;
      final joints = json['joints'];
      if (joints is! List ||
          joints.length != Joint.count ||
          !_sameNames(joints)) {
        return null;
      }
      final times = [for (final t in json['t'] as List) (t as num).toInt()];
      final points = [
        for (final row in json['p'] as List)
          [for (final v in row as List) (v as num).toInt()],
      ];
      if (times.isEmpty ||
          times.length != points.length ||
          points.any((row) => row.length != 2 * Joint.count)) {
        return null;
      }
      final metric = json['metric'];
      List<int?> angles = const [];
      String? metricJoint;
      if (metric is Map && metric['a'] is List) {
        final raw = metric['a'] as List;
        if (raw.length == times.length) {
          angles = [for (final a in raw) a is num ? a.toInt() : null];
          metricJoint = metric['joint']?.toString();
        }
      }
      final highlight = json['highlight'];
      return PoseTrack(
        width: (json['w'] as num?)?.toInt() ?? 0,
        height: (json['h'] as num?)?.toInt() ?? 0,
        times: times,
        points: points,
        metricJoint: metricJoint,
        angles: angles,
        hold: json['hold'] == true,
        reps: [
          for (final rep in (json['reps'] as List?) ?? const [])
            if (rep is Map) _rep(rep),
        ],
        events: [
          for (final event in (json['events'] as List?) ?? const [])
            if (event is Map) _event(event),
        ],
        highlight: highlight is Map && highlight['t'] is num
            ? PoseHighlight(
                time: (highlight['t'] as num).toInt(),
                rep: (highlight['rep'] as num?)?.toInt(),
                code: highlight['code'] == null
                    ? null
                    : canonicalIssueCode(highlight['code'].toString()),
              )
            : null,
      );
    } catch (_) {
      return null;
    }
  }

  static bool _sameNames(List<dynamic> joints) {
    for (var i = 0; i < Joint.count; i++) {
      if (joints[i] != Joint.names[i]) return false;
    }
    return true;
  }

  static List<String> _codes(Object? raw) {
    final out = <String>[];
    if (raw is! List) return out;
    for (final code in raw) {
      final canonical = canonicalIssueCode(code.toString());
      if (!out.contains(canonical)) out.add(canonical);
    }
    return out;
  }

  static PoseRep _rep(Map<dynamic, dynamic> rep) {
    final start = (rep['start'] as num).toInt();
    return PoseRep(
      number: (rep['n'] as num).toInt(),
      start: start,
      end: math.max(start, (rep['end'] as num).toInt()),
      bottom: (rep['bottom'] as num?)?.toInt(),
      valid: rep['valid'] != false,
      errors: _codes(rep['errors']),
      flagged: FlaggedParts.fromCodes([
        for (final p in (rep['parts'] as List?) ?? const []) p.toString(),
      ]),
    );
  }

  static PoseEvent _event(Map<dynamic, dynamic> event) {
    final start = (event['start'] as num).toInt();
    return PoseEvent(
      code: canonicalIssueCode(event['code'].toString()),
      start: start,
      end: math.max(start, (event['end'] as num).toInt()),
      flagged: FlaggedParts.fromCodes([
        for (final p in (event['parts'] as List?) ?? const []) p.toString(),
      ]),
    );
  }

  /// Joints at [timeMs], interpolated between samples; null where nothing
  /// was tracked (before / after the person is seen, or a gap).
  PoseFrame? frameAt(double timeMs) {
    if (times.isEmpty) return null;
    if (timeMs <= times.first) {
      return times.first - timeMs <= edgeMs ? _sample(0) : null;
    }
    if (timeMs >= times.last) {
      return timeMs - times.last <= edgeMs ? _sample(times.length - 1) : null;
    }
    // Last sample at or before timeMs.
    var lo = 0;
    var hi = times.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      if (times[mid] <= timeMs) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final t0 = times[lo];
    final t1 = times[hi];
    if (t1 - t0 > maxGapMs) {
      if (timeMs - t0 <= edgeMs) return _sample(lo);
      if (t1 - timeMs <= edgeMs) return _sample(hi);
      return null;
    }
    final f = t1 == t0 ? 0.0 : (timeMs - t0) / (t1 - t0);
    final a = points[lo];
    final b = points[hi];
    final joints = List<Offset?>.generate(Joint.count, (j) {
      final pa = _point(a, j);
      final pb = _point(b, j);
      if (pa != null && pb != null) return Offset.lerp(pa, pb, f);
      // Appearing / disappearing joint: keep the nearer sample's state.
      return f < 0.5 ? pa : pb;
    });
    double? angle;
    if (angles.isNotEmpty) {
      final x = angles[lo];
      final y = angles[hi];
      angle = x != null && y != null
          ? x + (y - x) * f
          : (f < 0.5 ? x : y)?.toDouble();
    }
    return PoseFrame(joints, angle);
  }

  PoseFrame _sample(int i) => PoseFrame(
    List<Offset?>.generate(Joint.count, (j) => _point(points[i], j)),
    angles.isEmpty ? null : angles[i]?.toDouble(),
  );

  static Offset? _point(List<int> row, int joint) {
    final x = row[2 * joint];
    final y = row[2 * joint + 1];
    if (x < 0 || y < 0) return null;
    return Offset(x / 1000, y / 1000);
  }

  /// The rep (hold) playing at [timeMs], if any.
  PoseRep? repAt(double timeMs) {
    for (final rep in reps) {
      if (rep.start <= timeMs && timeMs <= rep.end) return rep;
    }
    return null;
  }

  PoseRep? repNumber(int number) {
    for (final rep in reps) {
      if (rep.number == number) return rep;
    }
    return null;
  }

  /// What the skeleton marks at [timeMs]: a plank's timed issue, or the
  /// current rep's issues. Null when the form is fine there.
  ActiveIssue? issueAt(double timeMs) {
    if (hold) {
      var flagged = <BodyPart>{};
      var whole = false;
      String? code;
      for (final event in events) {
        if (event.start <= timeMs && timeMs <= event.end) {
          flagged = {...flagged, ...event.flagged.parts};
          whole = whole || event.flagged.whole;
          code ??= event.code;
        }
      }
      if (code == null) return null;
      return ActiveIssue(FlaggedParts(flagged, whole: whole), code: code);
    }
    final rep = repAt(timeMs);
    if (rep == null || !rep.hasIssues) return null;
    final flagged = rep.flagged.isEmpty
        ? const FlaggedParts(<BodyPart>{}, whole: true)
        : rep.flagged;
    return ActiveIssue(flagged, code: rep.errors.first, rep: rep.number);
  }

  /// Reps finished by [timeMs] (the on-screen counter).
  int repsDoneAt(double timeMs) =>
      reps.where((rep) => rep.end <= timeMs).length;

  /// Plank: seconds held by [timeMs].
  double heldSecondsAt(double timeMs) {
    var held = 0.0;
    for (final rep in reps) {
      final upTo = math.min(timeMs, rep.end.toDouble());
      held += math.max(0.0, upTo - rep.start);
    }
    return held / 1000;
  }

  /// Where "jump to rep" starts playing.
  int jumpTime(PoseRep rep) => math.max(0, rep.start - leadInMs);
}
