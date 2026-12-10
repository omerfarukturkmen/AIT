import '../core/legal_info.dart';

export 'kvkk_notice.dart' show kvkkNotice, explicitConsent;

/// A legal document as headed sections. Kept in code (not ARB) because the
/// texts are long and versioned together.
typedef LegalSection = (String heading, String body);

const _c = LegalInfo.controllerName;
const _e = LegalInfo.contactEmail;

final Map<String, List<LegalSection>> privacyPolicy = {
  'tr': [
    (
      'Kapsam',
      'Bu politika, AIT uygulamasını kullanırken hangi kişisel verilerinin işlendiğini, neden işlendiğini ve haklarını açıklar. Veri sorumlusu: $_c.',
    ),
    (
      'Topladığımız veriler',
      '• Hesap bilgileri: ad soyad, e-posta adresi ve şifrenin geri döndürülemez özeti (şifrenin kendisi saklanmaz).\n'
          '• Egzersiz videoları: analiz için yüklediğin ya da kaydettiğin videolar. Videolar vücut görüntünü içerir.\n'
          '• Analiz sonuçları: form puanı, tekrar sayısı, açı ölçümleri ve tespit edilen form hataları.\n'
          '• Güvenlik kayıtları: hatalı giriş denemelerinde IP adresi.\n'
          '• Cihaz kimliği: hesabının kayıtlı olduğu cihazı tanımak için uygulamanın kurulumda ürettiği rastgele bir kimliğin geri döndürülemez özeti ve cihaz değişikliği tarihleri. Cihazına ait başka bir bilgi içermez.\n'
          '• Google veya Apple ile giriş yaparsan bu sağlayıcının doğruladığı e-posta adresi, adın ve hesap kimliği.',
    ),
    (
      'Hesabınla saklanan uygulama verileri',
      'Kilo, boy, hedef kilo, vücut ölçüleri, cinsiyet ve doğum yılın, antrenman programın ve yıldızların, favori egzersizlerin ve isteğe bağlı profil fotoğrafın, telefon değiştirdiğinde ya da web sürümünü kullandığında kaybolmaması için hesabınla birlikte sunucularımızda saklanır. Oturum anahtarın cihazında şifreli olarak tutulur.',
    ),
    (
      'Verileri ne için kullanıyoruz',
      'Hesabını yönetmek, videolarını analiz edip sonuçları sana göstermek, analiz geçmişini saklamak, şifre sıfırlama ve e-posta doğrulama kodlarını göndermek ve hizmeti kötüye kullanıma karşı korumak için. Verilerini reklam amacıyla kullanmayız ve satmayız.',
    ),
    (
      'Saklama süreleri',
      'Videolar yüklendikten 30 gün sonra otomatik olarak silinir. Analiz sonuçları, hesap bilgileri ve uygulama verilerin (kilo, program, fotoğraf) hesabını silene kadar saklanır. Doğrulama kodları 15 dakika geçerlidir.',
    ),
    (
      'Paylaşım',
      'Verilerin yalnızca hizmeti çalıştırmak için gereken altyapı sağlayıcılarıyla ve yasal zorunluluk hâlinde yetkili makamlarla paylaşılır. Sunucularımız Türkiye\'de (İstanbul, TREAS) bulunur; hesap bilgilerin, videoların, sağlık ve analiz verilerin yurt içinde saklanır. E-postalar Resend (ABD) altyapısıyla gönderildiğinden yalnızca e-posta adresin, adın ve gönderilen kod yurt dışına aktarılır (KVKK m.9).',
    ),
    (
      'Hakların',
      'Verilerine erişme, düzeltme ve silme hakkına sahipsin. Hesabını ve tüm verilerini uygulamada Ayarlar → Hesabımı sil ile kalıcı olarak silebilirsin. Diğer talepler için: $_e.',
    ),
  ],
  'en': [
    (
      'Scope',
      'This policy explains which personal data is processed when you use the AIT app, why, and what your rights are. Data controller: $_c.',
    ),
    (
      'Data we collect',
      '• Account details: full name, e-mail address and a one-way hash of your password (the password itself is never stored).\n'
          '• Exercise videos: videos you upload or record for analysis. They contain images of your body.\n'
          '• Analysis results: form score, repetition count, angle measurements and detected form issues.\n'
          '• Security records: your IP address after failed sign-in attempts.\n'
          '• Device ID: a one-way hash of a random ID the app creates when installed, used to recognise the device your account is registered to, and the dates of device changes. It holds no other information about your device.\n'
          '• If you sign in with Google or Apple: the e-mail address, name and account ID verified by that provider.',
    ),
    (
      'App data stored with your account',
      'Weight, height, target weight, body measurements, sex and birth year, your workout program and stars, favorite exercises and your optional profile photo are stored with your account on our servers, so they are not lost when you change phones or use the web app. Your session key is stored encrypted on your device.',
    ),
    (
      'How we use your data',
      'To manage your account, analyze your videos and show you the results, keep your analysis history, send password reset and e-mail verification codes, and protect the service from abuse. We don\'t use your data for advertising and we don\'t sell it.',
    ),
    (
      'Retention',
      'Videos are deleted automatically 30 days after upload. Analysis results, account details and your app data (weight, program, photo) are kept until you delete your account. Verification codes are valid for 15 minutes.',
    ),
    (
      'Sharing',
      'Your data is shared only with infrastructure providers needed to run the service and with authorities where required by law. Our servers are in Turkey (Istanbul, TREAS); your account details, videos, health and analysis data are stored within Turkey. E-mails are sent through Resend (USA), so only your e-mail address, name and the code sent are transferred abroad (KVKK Art. 9).',
    ),
    (
      'Your rights',
      'You can access, correct and delete your data. You can permanently delete your account and all of its data in Settings → Delete account. For other requests: $_e.',
    ),
  ],
};

final Map<String, List<LegalSection>> termsOfUse = {
  'tr': [
    (
      'Hizmet',
      'AIT, yüklediğin egzersiz videolarını yapay zekâ ile analiz ederek form puanı ve geri bildirim sunar. Ücretsiz kullanımda her gün 2 video yükleyebilirsin; hakların her gün gece yarısı (Türkiye saati) yenilenir, analizi başarısız olan video hakkından düşmez. Hizmeti kullanarak bu koşulları kabul etmiş olursun.',
    ),
    (
      'Sağlık uyarısı',
      'Analizler bilgilendirme amaçlıdır; tıbbi tavsiye, teşhis veya fizyoterapist/antrenör değerlendirmesinin yerini tutmaz. Bir sağlık sorunun varsa egzersize başlamadan önce bir uzmana danış ve ağrı hissedersen egzersizi bırak.',
    ),
    (
      'Hesabın',
      'Hesap bilgilerinin doğru olmasından ve şifreni gizli tutmaktan sen sorumlusun. Üyelik kişiseldir: hesabın tek bir kayıtlı cihazda kullanılabilir ve başkalarıyla paylaşılamaz. Hesabını başka bir cihaza taşımak için e-postana gönderilen kod gerekir; bu en fazla 30 günde 2 kez yapılabilir. Hesabın paylaşıldığını tespit edersek hesabı askıya alabiliriz. Hesabını dilediğin zaman uygulamadan silebilirsin.',
    ),
    (
      'Kabul edilebilir kullanım',
      'Yalnızca kendine ait ya da paylaşma iznin olan videoları yükle. Başkalarını rızaları olmadan kaydetmek, hizmeti aksatmaya çalışmak veya otomatik araçlarla aşırı istek göndermek yasaktır.',
    ),
    (
      'Sorumluluğun sınırı',
      'Hizmet "olduğu gibi" sunulur. Analiz sonuçlarının her zaman doğru olacağı garanti edilmez; sonuçlara dayanarak yapılan antrenmanlardan doğan zararlardan, yasaların izin verdiği ölçüde, sorumluluk kabul edilmez.',
    ),
    ('İletişim', 'Sorularını $_e adresine iletebilirsin.'),
  ],
  'en': [
    (
      'The service',
      'AIT analyzes the exercise videos you upload with AI and provides a form score and feedback. On the free plan you can upload 2 videos a day; they renew every day at midnight (Turkey time), and a video whose analysis fails does not count. By using the service you accept these terms.',
    ),
    (
      'Health notice',
      'Analyses are for information only and don\'t replace medical advice, diagnosis or an assessment by a physiotherapist or coach. If you have a health condition, consult a professional before exercising, and stop if you feel pain.',
    ),
    (
      'Your account',
      'You are responsible for keeping your account details accurate and your password secret. Memberships are personal: your account works on one registered device and may not be shared. Moving it to another device needs a code sent to your e-mail, at most twice in 30 days. If we find that an account is shared, we may suspend it. You can delete your account in the app at any time.',
    ),
    (
      'Acceptable use',
      'Only upload videos of yourself or that you have permission to share. Recording others without consent, attempting to disrupt the service or sending excessive automated requests is prohibited.',
    ),
    (
      'Limitation of liability',
      'The service is provided "as is". Analysis results are not guaranteed to be accurate; to the extent permitted by law, no liability is accepted for harm arising from training based on them.',
    ),
    ('Contact', 'Send questions to $_e.'),
  ],
};
