import 'package:flutter_application_1/l10n/legal_texts.dart';
import 'package:flutter_test/flutter_test.dart';

String _all(Map<String, List<(String, String)>> doc, String lang) =>
    doc[lang]!.map((s) => '${s.$1}\n${s.$2}').join('\n');

void main() {
  test(
    'the KVKK notice covers what Article 10 and the communiqués require',
    () {
      final tr = _all(kvkkNotice, 'tr');
      for (final required in [
        'Veri sorumlusu', // identity of the controller
        'işlenme amaçları', // purposes
        'Toplama yöntemi ve hukuki sebepler', // method and legal grounds
        'Yurt içi aktarım', // hosting in Turkey
        'TREAS',
        'Yurt dışı aktarım', // transfers
        'Resend, Inc.',
        'Saklama süreleri', // retention
        '30 gün',
        'Özel nitelikli', // health data
        'KVKK 11. madde', // rights a-ğ
        'ğ) Kişisel verilerinizin kanuna aykırı',
        'Kayıtlı elektronik posta', // application channels
        'en geç 30 gün',
        'Kurulu\'na şikâyet',
        'Biyometrik veri işlenmez',
      ]) {
        expect(tr, contains(required), reason: required);
      }
      expect(kvkkNotice['en']!.length, kvkkNotice['tr']!.length);
    },
  );

  test('explicit consent is a separate text that says how to withdraw', () {
    final tr = _all(explicitConsent, 'tr');
    expect(tr, contains('açık rıza veriyorum'));
    expect(tr, contains('geri alabileceğimi'));
    // Videos and health data stay in Turkey: nothing to consent to abroad.
    expect(tr, contains('yurt dışına aktarılmaz'));
    expect(tr, isNot(contains('yurt dışına aktarılması')));
    expect(explicitConsent['en']!.length, explicitConsent['tr']!.length);
  });
}
