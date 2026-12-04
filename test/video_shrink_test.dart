import 'package:flutter_application_1/data/exercise_catalog.dart';
import 'package:flutter_application_1/data/video_shrink/video_shrink.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the shrunk copy keeps the name with an .mp4 extension', () {
    expect(shrunkFileName('IMG_4763.MOV'), 'IMG_4763.mp4');
    expect(shrunkFileName('squat.set.1.mp4'), 'squat.set.1.mp4');
    expect(shrunkFileName('video'), 'video.mp4');
    expect(shrunkFileName(''), 'video.mp4');
  });

  test('off Android/iOS the original video is sent as it is', () async {
    // Tests run on a desktop host: nothing is re-encoded.
    expect(await shrinkVideo('/no/such/video.mov'), isNull);
  });

  test('video limit: 1:30 for reps, 3:00 for plank', () {
    expect(ExerciseId.squat.maxVideoDuration, const Duration(seconds: 90));
    expect(ExerciseId.lunge.maxVideoDuration, const Duration(seconds: 90));
    expect(ExerciseId.plank.maxVideoDuration, const Duration(minutes: 3));
  });

  test('a video stopped right at the limit still passes', () {
    const limit = Duration(seconds: 90);
    expect(isVideoTooLong(const Duration(seconds: 85), limit), isFalse);
    expect(isVideoTooLong(const Duration(milliseconds: 91500), limit), isFalse);
    expect(isVideoTooLong(const Duration(seconds: 252), limit), isTrue);
  });

  test('lengths are shown as minutes:seconds', () {
    expect(formatMinutes(const Duration(seconds: 90)), '1:30');
    expect(formatMinutes(const Duration(seconds: 252)), '4:12');
    expect(formatMinutes(const Duration(minutes: 3)), '3:00');
    expect(formatMinutes(const Duration(milliseconds: 17900)), '0:18');
  });

  test('off Android/iOS the length is left to the server', () async {
    expect(await videoDuration('/no/such/video.mov'), isNull);
  });
}
