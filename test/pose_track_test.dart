import 'package:flutter/material.dart';
import 'package:flutter_application_1/features/result/replay/pose_replay.dart';
import 'package:flutter_application_1/models/pose_track.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Every joint at (x, y) per mille, except [hidden].
List<int> _row(int x, int y, {Set<int> hidden = const {}}) => [
  for (var j = 0; j < Joint.count; j++)
    ...(hidden.contains(j) ? [-1, -1] : [x, y]),
];

Map<String, Object?> _payload({
  bool hold = false,
  List<Object?> reps = const [],
  List<Object?> events = const [],
  Object? highlight,
}) => {
  'v': 1,
  'w': 720,
  'h': 1280,
  'joints': Joint.names,
  't': [0, 100, 200, 900],
  'p': [
    _row(100, 500),
    _row(200, 500, hidden: {Joint.lKnee}),
    _row(300, 500),
    _row(400, 500),
  ],
  'metric': {
    'joint': 'knee',
    'a': [170, 150, null, 160],
  },
  'hold': hold,
  'reps': reps,
  'events': events,
  'highlight': highlight,
};

void main() {
  test('a payload of another version or shape is not replayed', () {
    expect(PoseTrack.fromJson(null), isNull);
    expect(PoseTrack.fromJson({..._payload(), 'v': 2}), isNull);
    expect(
      PoseTrack.fromJson({
        ..._payload(),
        'joints': ['nose'],
      }),
      isNull,
    );
    expect(
      PoseTrack.fromJson({
        ..._payload(),
        't': [0, 100],
      }),
      isNull,
    );
    expect(PoseTrack.fromJson(_payload()), isNotNull);
  });

  test('joints are interpolated between samples and hidden in gaps', () {
    final track = PoseTrack.fromJson(_payload())!;
    expect(track.aspectRatio, closeTo(720 / 1280, 1e-9));

    final mid = track.frameAt(50)!;
    expect(mid.joints[Joint.nose]!.dx, closeTo(0.15, 1e-9));
    expect(mid.joints[Joint.nose]!.dy, closeTo(0.5, 1e-9));
    expect(mid.angle, closeTo(160, 1e-9));

    // The left knee is hidden at 100 ms: it disappears near that sample.
    expect(track.frameAt(80)!.joints[Joint.lKnee], isNull);
    expect(track.frameAt(20)!.joints[Joint.lKnee], isNotNull);

    // 200 -> 900 ms is a gap: nothing in its middle, the edges stay.
    expect(track.frameAt(550), isNull);
    expect(track.frameAt(300), isNotNull);
    expect(track.frameAt(850), isNotNull);
    // Before / after the tracked part.
    expect(track.frameAt(-500), isNull);
    expect(track.frameAt(2000), isNull);
  });

  test('reps: counter, issue of the playing rep and jump time', () {
    final track = PoseTrack.fromJson(
      _payload(
        reps: [
          {
            'n': 1,
            'start': 1000,
            'end': 2000,
            'bottom': 1500,
            'valid': false,
            'errors': ['squat_depth_reach', 'knee_angle_insufficient'],
            'parts': ['legs'],
          },
          {
            'n': 2,
            'start': 3000,
            'end': 4000,
            'valid': true,
            'errors': ['too_fast'],
            'parts': ['all'],
          },
          {'n': 3, 'start': 5000, 'end': 6000, 'errors': [], 'parts': []},
        ],
        highlight: {'t': 1500, 'rep': 1, 'code': 'squat_depth_reach'},
      ),
    )!;

    expect(track.repsDoneAt(500), 0);
    expect(track.repsDoneAt(2500), 1);
    expect(track.repsDoneAt(7000), 3);

    final first = track.issueAt(1500)!;
    expect(first.code, 'insufficient_depth'); // aliases merged
    expect(first.rep, 1);
    expect(first.flagged.contains(BodyPart.legs), isTrue);
    expect(first.flagged.contains(BodyPart.arms), isFalse);
    expect(track.issueAt(3500)!.flagged.whole, isTrue);
    expect(track.issueAt(5500), isNull); // clean rep
    expect(track.issueAt(2500), isNull); // between reps

    expect(track.jumpTime(track.repNumber(1)!), 400);
    expect(track.jumpTime(track.repNumber(1)!) >= 0, isTrue);
    expect(track.highlight!.code, 'insufficient_depth');
  });

  test('plank: timed issues and seconds held', () {
    final track = PoseTrack.fromJson(
      _payload(
        hold: true,
        reps: [
          {'n': 1, 'start': 1000, 'end': 21000, 'errors': [], 'parts': []},
        ],
        events: [
          {
            'code': 'plank_hips_sagging',
            'start': 5000,
            'end': 8000,
            'parts': ['torso', 'legs'],
          },
        ],
      ),
    )!;
    expect(track.hold, isTrue);
    expect(track.heldSecondsAt(500), 0);
    expect(track.heldSecondsAt(11000), closeTo(10, 1e-9));
    expect(track.heldSecondsAt(30000), closeTo(20, 1e-9));
    final issue = track.issueAt(6000)!;
    expect(issue.code, 'plank_hips_sagging');
    expect(issue.flagged.contains(BodyPart.torso), isTrue);
    expect(issue.flagged.contains(BodyPart.head), isFalse);
    expect(track.issueAt(9000), isNull);
  });

  testWidgets('the replay shows the skeleton without a video', (tester) async {
    setScreenSize(tester, const Size(400, 900));
    final track = PoseTrack.fromJson(
      _payload(
        reps: [
          {
            'n': 1,
            'start': 0,
            'end': 300,
            'valid': true,
            'errors': ['too_fast'],
            'parts': ['all'],
          },
        ],
        highlight: {'t': 100, 'rep': 1, 'code': 'too_fast'},
      ),
    )!;
    final controller = PoseReplayController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      wrapApp(
        Scaffold(
          body: SingleChildScrollView(
            child: PoseReplay(track: track, controller: controller),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('replay_counter')), findsOneWidget);
    expect(find.text(trL10n.replayRepCounter(0, 1)), findsOneWidget);
    expect(find.byKey(const Key('replay_rep_1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('replay_worst')));
    await tester.pump();
    expect(find.byKey(const Key('replay_issue')), findsOneWidget);
    expect(find.text(trL10n.replayWorstMoment), findsNWidgets(2));

    await tester.tap(find.byKey(const Key('replay_rep_1')));
    await tester.pump(const Duration(milliseconds: 50));
    controller.playIssue('too_fast');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byKey(const Key('replay_skeleton')));
    await tester.tap(find.byKey(const Key('replay_speed')));
    await tester.tap(find.byKey(const Key('replay_play')));
    await tester.pump(const Duration(milliseconds: 50));

    // Closing the screen while it plays stops cleanly.
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });
}
