import 'package:flutter_application_1/features/analysis/record_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the camera preview is always upright', () {
    // Phones report the sensor's landscape size (16:9 -> 9:16 upright).
    expect(portraitAspectRatio(16 / 9), closeTo(9 / 16, 1e-9));
    // Browsers report the real stream, already portrait on a phone.
    expect(portraitAspectRatio(9 / 16), closeTo(9 / 16, 1e-9));
    expect(portraitAspectRatio(4 / 3), closeTo(3 / 4, 1e-9));
    // Unknown sizes fall back to a portrait 3:4 box.
    expect(portraitAspectRatio(0), 3 / 4);
    expect(portraitAspectRatio(double.nan), 3 / 4);
  });

  test('camera recordings are named after their real format', () {
    expect(recordingExtension('video/webm;codecs=vp9'), 'webm');
    expect(recordingExtension('video/mp4'), 'mp4');
    expect(recordingExtension('video/quicktime'), 'mov');
    expect(recordingExtension(null), 'mp4');
  });
}
