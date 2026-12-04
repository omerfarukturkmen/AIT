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
}
