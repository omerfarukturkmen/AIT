import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../models/pose_track.dart';

/// Skeleton colours: bright on any video, red where the form slipped.
const Color skeletonColor = Color(0xFFD9F94A);
const Color skeletonIssueColor = Color(0xFFFF453A);
const Color _shadowColor = Color(0x73000000);

/// Draws the skeleton of one moment over a box the size of the video.
/// Joint positions are fractions of the frame, so they scale with it.
class PosePainter extends CustomPainter {
  final PoseFrame? frame;
  final FlaggedParts flagged;

  /// `knee`, `elbow` or `hip`: where the angle label goes.
  final String? metricJoint;

  /// Plank: a straight shoulder-to-ankle guide shows how far the hips are
  /// off the line.
  final bool bodyLine;

  const PosePainter({
    required this.frame,
    this.flagged = FlaggedParts.none,
    this.metricJoint,
    this.bodyLine = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final frame = this.frame;
    if (frame == null || size.isEmpty) return;

    Offset? at(int joint) {
      final p = frame.joints[joint];
      return p == null ? null : Offset(p.dx * size.width, p.dy * size.height);
    }

    final stroke = math.max(2.5, size.shortestSide * 0.011);

    if (bodyLine) _paintBodyLine(canvas, at, stroke);

    final bones = <({Offset a, Offset b, bool bad})>[];
    for (final bone in skeletonBones) {
      final a = at(bone.a);
      final b = at(bone.b);
      if (a != null && b != null) {
        bones.add((a: a, b: b, bad: flagged.contains(bone.region)));
      }
    }
    final nose = at(Joint.nose);
    final left = at(Joint.lShoulder);
    final right = at(Joint.rShoulder);
    if (nose != null && left != null && right != null) {
      bones.add((
        a: nose,
        b: (left + right) / 2,
        bad: flagged.contains(BodyPart.head),
      ));
    }
    // Red on top of the rest.
    bones.sort((x, y) => (x.bad ? 1 : 0) - (y.bad ? 1 : 0));

    final shadow = Paint()
      ..color = _shadowColor
      ..strokeWidth = stroke + 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final bone in bones) {
      canvas.drawLine(bone.a, bone.b, shadow);
    }
    for (final bone in bones) {
      canvas.drawLine(
        bone.a,
        bone.b,
        Paint()
          ..color = bone.bad ? skeletonIssueColor : skeletonColor
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke,
      );
    }

    final dotShadow = Paint()..color = _shadowColor;
    for (var joint = 0; joint < Joint.count; joint++) {
      final p = at(joint);
      if (p == null) continue;
      final bad = flagged.contains(jointPart(joint));
      canvas.drawCircle(p, stroke * 1.35, dotShadow);
      canvas.drawCircle(
        p,
        stroke * 0.95,
        Paint()..color = bad ? skeletonIssueColor : skeletonColor,
      );
    }

    final angle = frame.angle;
    final anchor = _metricAnchor(at);
    if (angle != null && anchor != null) {
      _paintAngle(canvas, size, anchor, angle);
    }
  }

  void _paintBodyLine(Canvas canvas, Offset? Function(int) at, double stroke) {
    for (final (shoulder, ankle) in [
      (Joint.lShoulder, Joint.lAnkle),
      (Joint.rShoulder, Joint.rAnkle),
    ]) {
      final a = at(shoulder);
      final b = at(ankle);
      if (a == null || b == null) continue;
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = const Color(0x99FFFFFF)
          ..strokeWidth = math.max(1.5, stroke * 0.5)
          ..style = PaintingStyle.stroke,
      );
      return; // one guide is enough
    }
  }

  Offset? _metricAnchor(Offset? Function(int) at) {
    final (left, right) = switch (metricJoint) {
      'knee' => (Joint.lKnee, Joint.rKnee),
      'elbow' => (Joint.lElbow, Joint.rElbow),
      'hip' => (Joint.lHip, Joint.rHip),
      _ => (-1, -1),
    };
    if (left < 0) return null;
    return at(left) ?? at(right);
  }

  void _paintAngle(Canvas canvas, Size size, Offset anchor, double angle) {
    final fontSize = math.max(12.0, size.shortestSide * 0.045);
    final text = TextPainter(
      text: TextSpan(
        text: '${angle.round()}°',
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final pad = fontSize * 0.35;
    final width = text.width + 2 * pad;
    final height = text.height + pad;
    // Beside the joint, kept inside the video.
    var left = anchor.dx + fontSize * 0.8;
    if (left + width > size.width) left = anchor.dx - fontSize * 0.8 - width;
    left = left.clamp(0.0, math.max(0.0, size.width - width)).toDouble();
    final top = (anchor.dy - height / 2)
        .clamp(0.0, math.max(0.0, size.height - height))
        .toDouble();
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, width, height),
      Radius.circular(height / 2),
    );
    canvas.drawRRect(box, Paint()..color = const Color(0xB3000000));
    text.paint(canvas, Offset(box.left + pad, box.top + pad / 2));
  }

  @override
  bool shouldRepaint(PosePainter old) =>
      old.frame != frame ||
      old.flagged != flagged ||
      old.metricJoint != metricJoint ||
      old.bodyLine != bodyLine;
}
