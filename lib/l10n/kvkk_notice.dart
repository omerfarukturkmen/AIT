import '../core/legal_info.dart';

/// A legal document as headed sections (same shape as legal_texts.dart).
typedef KvkkSection = (String heading, String body);

const _c = LegalInfo.controllerName;
const _a = LegalInfo.address;
const _e = LegalInfo.contactEmail;
const _k = LegalInfo.kepAddress;

/// KVKK Article 10 information notice ("Aydınlatma Metni"), written to the
/// Communiqué on the Procedures and Principles of the Obligation to Inform
/// and the Communiqué on Applications to the Data Controller.
///
/// It must describe what the app really does. Keep it in step with the
/// code (data kept, retention, providers) and have it reviewed by a lawyer
/// before launch; see LegalInfo for the details still to be filled in.
final Map<String, List<KvkkSection>> kvkkNotice = {
  'tr': [
    (
      '1. Veri sorumlusu',
      'Bu aydınlatma metni, 6698 sayılı Kişisel Verilerin Korunması Kanunu ("KVKK") 10. maddesi ile Aydınlatma Yükümlülüğünün Yerine Getirilmesinde Uyulacak Usul ve Esaslar Hakkında Tebliğ uyarınca, AIT COACH mobil uygulaması ve app.aitcoach.com web uygulaması ("Uygulama") kullanıcılarını bilgilendirmek amacıyla hazırlanmıştır.\n\n'
          'Veri sorumlusu: $_c\n'
          'Adres: $_a\n'
          'E-posta: $_e\n'
          'KEP adresi: $_k',
    ),
    (
      '2. İşlenen kişisel veri kategorileri',
      'Uygulamayı kullanmanız hâlinde aşağıdaki kişisel verileriniz işlenir:\n\n'
          '• Kimlik: ad soyad.\n'
          '• İletişim: e-posta adresi.\n'
          '• Müşteri işlem: analiz sonuçları (form puanı, tekrar sayısı, eklem açısı ölçümleri, tespit edilen form hataları ve hatanın görüldüğü tekrarlar), analiz geçmişi, set bilgileri, antrenman programınız ve gün tercihleriniz, tamamlanan antrenmanlar ve yıldız serisi, favori egzersizler, uygulama tercihleri (dil, tema, bildirim ve sesli yönlendirme ayarları).\n'
          '• İşlem güvenliği: şifrenizin geri döndürülemez özeti (şifrenin kendisi saklanmaz), oturum kayıtları (oturum açma ve kapama zamanları, oturum kimliği), IP adresi, sunucu istek ve hata kayıtları, e-posta doğrulama ve şifre sıfırlama kodlarının özeti ve deneme sayıları, hesabınızın kayıtlı olduğu cihazı tanımak için uygulamanın kurulumda ürettiği rastgele cihaz kimliğinin geri döndürülemez özeti (cihazınıza ait başka bir bilgi içermez) ve cihaz değişikliği tarihleri.\n'
          '• Görsel kayıtlar: analiz için yüklediğiniz ya da kaydettiğiniz egzersiz videoları (vücut görüntünüzü içerir; ses kaydedilmez) ve isteğe bağlı profil fotoğrafınız.\n'
          '• Özel nitelikli kişisel veri (sağlık): boy, kilo, hedef kilo, vücut kitle indeksi, tahmini vücut yağ oranı, vücut ölçüleri ile bu hesaplamalar için kullanılan cinsiyet ve doğum yılı. Videolardan elde edilen duruş ve hareket ölçümleri de sağlık verisi niteliği taşıyabilir.\n'
          '• Google veya Apple ile giriş yapmayı seçerseniz: ilgili sağlayıcının doğruladığı e-posta adresi, adınız ve sağlayıcıdaki hesap kimliğiniz.\n\n'
          'Biyometrik veri işlenmez: videolardaki eklem noktaları yalnızca hareketin analizi için kullanılır; kimliğinizi tespit etmek veya doğrulamak için kullanılmaz. Kamera önizlemesi, video yalnızca siz kaydı başlattığınızda kaydedilir.',
    ),
    (
      '3. Kişisel verilerin işlenme amaçları',
      'Kişisel verileriniz aşağıdaki amaçlarla işlenir:\n\n'
          '• Üyelik kaydınızın oluşturulması, hesabınızın yönetilmesi ve kimliğinizin doğrulanması,\n'
          '• Egzersiz videolarınızın yapay zekâ ile analiz edilerek form puanı, tekrar sayısı, form hataları ve düzeltme önerilerinin size sunulması,\n'
          '• Seçtiğiniz hareketin videoda gerçekten yapılıp yapılmadığının kontrol edilmesi,\n'
          '• Analiz geçmişinizin, gelişiminizin, antrenman programınızın ve vücut takibinizin (kilo, VKİ, ölçüler, hedefe yaklaşma) saklanması ve cihaz değiştirdiğinizde yeni cihazınıza taşınması,\n'
          '• Üyeliğin kişisel kullanımının sağlanması için hesabın tek bir kayıtlı cihazda kullanılması ve cihaz değişikliğinin e-posta adresinize gönderilen kodla doğrulanması,\n'
          '• Antrenman günlerinizde hatırlatma bildirimlerinin gönderilmesi (tercihinize bağlı),\n'
          '• E-posta doğrulama ve şifre sıfırlama kodlarının gönderilmesi,\n'
          '• Bilgi güvenliğinin sağlanması, yetkisiz erişimin ve kötüye kullanımın önlenmesi (hız sınırları, hatalı giriş takibi),\n'
          '• Hizmetin işleyişindeki hataların tespiti ve giderilmesi,\n'
          '• Talep ve şikâyetlerinizin yanıtlanması,\n'
          '• Mevzuattan kaynaklanan yükümlülüklerin yerine getirilmesi ve yetkili kurumların taleplerinin karşılanması.\n\n'
          'Kişisel verileriniz reklam veya pazarlama amacıyla işlenmez, üçüncü kişilere satılmaz.',
    ),
    (
      '4. Toplama yöntemi ve hukuki sebepler',
      'Kişisel verileriniz, Uygulama üzerinden elektronik ortamda; tarafınızca girilen bilgiler, yüklediğiniz veya kaydettiğiniz videolar, Uygulama kullanımı sırasında otomatik olarak oluşan kayıtlar ve (tercih etmeniz hâlinde) Google veya Apple giriş hizmetleri aracılığıyla toplanır.\n\n'
          'Genel nitelikli kişisel verileriniz KVKK 5. maddesinde yer alan şu hukuki sebeplere dayanılarak işlenir:\n'
          '• Bir sözleşmenin kurulması veya ifasıyla doğrudan ilgili olması (m.5/2-c): üyelik, hesap yönetimi, analiz hizmeti, program ve bildirimler.\n'
          '• Veri sorumlusunun hukuki yükümlülüğünü yerine getirebilmesi (m.5/2-ç): yetkili kurumların talepleri ve mevzuattan doğan kayıt yükümlülükleri.\n'
          '• Bir hakkın tesisi, kullanılması veya korunması (m.5/2-e): olası uyuşmazlıklarda delil olarak kullanılması.\n'
          '• Temel hak ve özgürlüklerinize zarar vermemek kaydıyla veri sorumlusunun meşru menfaati (m.5/2-f): bilgi güvenliği, kötüye kullanımın önlenmesi ve hataların giderilmesi.\n\n'
          'Sağlık verileriniz ile vücut görüntünüzü içeren videolarınız, KVKK 6. maddesi uyarınca açık rızanıza dayanılarak işlenir. Açık rıza, bu aydınlatma metninden ayrı olarak "Açık Rıza Metni" ile alınır. Video analizi ve vücut takibi bu verileri gerektirdiğinden, açık rıza vermemeniz hâlinde bu özellikler sunulamaz.',
    ),
    (
      '5. Kişisel verilerin aktarılması',
      'Yurt içi aktarım: Uygulama, Türkiye\'de (İstanbul) bulunan TREAS (Dokunmatik Ekran Teknolojileri Bilişim İnşaat Tic. Ltd. Şti.) veri merkezindeki sunucularda barındırılır. Hesap bilgileri, videolar, analiz sonuçları, vücut takibi ve uygulama verileri bu sunucularda, yurt içinde saklanır; barındırma hizmeti sağlayıcısı veri işleyen sıfatıyla hareket eder. Bunun dışında kişisel verileriniz, KVKK 8. maddesine uygun olarak ve yalnızca kanuni bir talep veya yükümlülük bulunması hâlinde yetkili kamu kurum ve kuruluşları ile yargı mercilerine aktarılabilir.\n\n'
          'Yurt dışı aktarım: Videolarınız, sağlık verileriniz ve analiz sonuçlarınız yurt dışına aktarılmaz. Yalnızca aşağıdaki sınırlı durumlarda, hizmetin sunulabilmesi için kişisel verileriniz yurt dışına aktarılır:\n'
          '• Resend, Inc. (Amerika Birleşik Devletleri): E-posta gönderimi. Yalnızca e-posta adresiniz, adınız ve gönderilen doğrulama veya şifre sıfırlama kodu aktarılır.\n'
          '• Google LLC ve Apple Inc. (Amerika Birleşik Devletleri): Yalnızca bu sağlayıcılarla giriş yapmayı seçmeniz hâlinde, kimlik doğrulaması için.\n\n'
          'Bu ülkeler hakkında Kişisel Verileri Koruma Kurulu tarafından ilan edilmiş bir yeterlilik kararı bulunmadığından aktarımlar, KVKK 9. maddesinde öngörülen uygun güvencelerden Kurul tarafından ilan edilen standart sözleşmeler esas alınarak gerçekleştirilir; standart sözleşmeler imzalandıktan sonra beş iş günü içinde Kurum\'a bildirilir.\n\n'
          'Kişisel verileriniz bunlar dışında üçüncü kişilere aktarılmaz.',
    ),
    (
      '6. Saklama süreleri ve imha',
      'Kişisel verileriniz, işlenme amaçlarının gerektirdiği süre boyunca ve aşağıdaki sürelerle saklanır:\n\n'
          '• Egzersiz videoları: yüklenmesinden itibaren 30 gün; ardından otomatik olarak silinir. Dilediğiniz an Uygulama içinden de silebilirsiniz.\n'
          '• Analiz sonuçları, hesap bilgileri, vücut takibi ve uygulama verileri (program, yıldızlar, favoriler, profil fotoğrafı): hesabınızı silene kadar.\n'
          '• E-posta doğrulama ve şifre sıfırlama kodları: 15 dakika geçerlidir, kullanılmayanlar süre sonunda geçersiz olur.\n'
          '• Oturumlar: "Beni hatırla" seçiliyse 30 gün, değilse 12 saat; çıkış yaptığınızda hemen sonlandırılır.\n'
          '• Güvenlik ve hata kayıtları: en fazla 6 ay.\n\n'
          'Hesabınızı Ayarlar → Hesabımı sil yoluyla sildiğinizde hesabınız, videolarınız, analiz sonuçlarınız ve uygulama verileriniz kalıcı olarak silinir. Saklama süresi dolan veya işlenme sebebi ortadan kalkan veriler, Kişisel Verilerin Silinmesi, Yok Edilmesi veya Anonim Hale Getirilmesi Hakkında Yönetmelik uyarınca silinir, yok edilir veya anonim hâle getirilir. Mevzuatta daha uzun bir saklama süresi öngörülmesi ya da bir uyuşmazlık bulunması hâlinde ilgili veriler yalnızca bu amaçla ve gerekli süre boyunca saklanabilir.',
    ),
    (
      '7. Otomatik analiz',
      'Form puanı, tekrar sayısı, form hataları ve hareket kontrolü, videolarınızın yapay zekâ ile otomatik olarak analiz edilmesiyle üretilir. Bu sonuçlar bilgilendirme amaçlıdır; tıbbi teşhis, tedavi veya profesyonel antrenör değerlendirmesi yerine geçmez. Sağlık sorununuz varsa egzersize başlamadan önce bir sağlık profesyoneline danışınız. Otomatik analiz sonucunda aleyhinize bir sonuç ortaya çıktığını düşünüyorsanız, KVKK 11. maddesi uyarınca buna itiraz edebilirsiniz.',
    ),
    (
      '8. Veri güvenliği',
      'KVKK 12. maddesi uyarınca kişisel verilerinizin güvenliği için idari ve teknik tedbirler alınmaktadır. Bunlar arasında: tüm bağlantıların şifreli (HTTPS/TLS) olması; şifrelerin yalnızca geri döndürülemez özet olarak saklanması; oturum anahtarının cihazınızda şifreli tutulması; her kullanıcının yalnızca kendi verilerine erişebilmesi; videoların rastgele adlarla saklanması ve 30 gün sonra silinmesi; hatalı giriş ve istek sayılarının sınırlandırılması; kayıtlarda şifre, oturum anahtarı ve e-posta adresi gibi bilgilerin yer almaması bulunmaktadır.',
    ),
    (
      '9. Çocukların kişisel verileri',
      'Uygulama 18 yaşından küçüklere yönelik değildir. 18 yaşından küçüklerin Uygulamayı yalnızca veli veya vasilerinin onayıyla kullanması gerekir. 18 yaşından küçük bir kullanıcıya ait verilerin onaysız işlendiğinin fark edilmesi hâlinde bu veriler silinir.',
    ),
    (
      '10. KVKK 11. madde kapsamındaki haklarınız',
      'Veri sorumlusuna başvurarak:\n'
          'a) Kişisel verilerinizin işlenip işlenmediğini öğrenme,\n'
          'b) Kişisel verileriniz işlenmişse buna ilişkin bilgi talep etme,\n'
          'c) Kişisel verilerinizin işlenme amacını ve bunların amacına uygun kullanılıp kullanılmadığını öğrenme,\n'
          'ç) Yurt içinde veya yurt dışında kişisel verilerinizin aktarıldığı üçüncü kişileri bilme,\n'
          'd) Kişisel verilerinizin eksik veya yanlış işlenmiş olması hâlinde bunların düzeltilmesini isteme,\n'
          'e) KVKK 7. maddesinde öngörülen şartlar çerçevesinde kişisel verilerinizin silinmesini veya yok edilmesini isteme,\n'
          'f) (d) ve (e) bentleri uyarınca yapılan işlemlerin, kişisel verilerinizin aktarıldığı üçüncü kişilere bildirilmesini isteme,\n'
          'g) İşlenen verilerinizin münhasıran otomatik sistemler vasıtasıyla analiz edilmesi suretiyle aleyhinize bir sonucun ortaya çıkmasına itiraz etme,\n'
          'ğ) Kişisel verilerinizin kanuna aykırı olarak işlenmesi sebebiyle zarara uğramanız hâlinde zararın giderilmesini talep etme\n'
          'haklarına sahipsiniz.\n\n'
          'Açık rızanızı dilediğiniz zaman geri alabilirsiniz. Geri alma, o tarihe kadar açık rızaya dayanılarak yapılan işlemleri etkilemez; ancak video analizi ve vücut takibi özellikleri bundan sonra sunulamaz.',
    ),
    (
      '11. Başvuru yöntemi',
      'Haklarınıza ilişkin taleplerinizi, Veri Sorumlusuna Başvuru Usul ve Esasları Hakkında Tebliğ uyarınca Türkçe ve yazılı olarak:\n'
          '• Islak imzalı dilekçe ile $_a adresine şahsen veya noter aracılığıyla,\n'
          '• Kayıtlı elektronik posta (KEP) adresiniz, güvenli elektronik imzanız veya mobil imzanız ile $_k adresine,\n'
          '• Uygulamada kayıtlı e-posta adresinizden $_e adresine\n'
          'iletebilirsiniz.\n\n'
          'Başvurunuzda adınız soyadınız, imzanız (yazılı başvurularda), T.C. kimlik numaranız (yabancılar için uyruk ve pasaport ya da kimlik numarası), tebligata esas yerleşim yeri veya iş yeri adresiniz, varsa bildirime esas e-posta adresiniz, telefon numaranız ve talep konunuz bulunmalıdır.\n\n'
          'Başvurunuz, talebin niteliğine göre en kısa sürede ve en geç 30 gün içinde ücretsiz olarak sonuçlandırılır. İşlemin ayrıca bir maliyet gerektirmesi hâlinde Kişisel Verileri Koruma Kurulu tarafından belirlenen tarifedeki ücret alınabilir. Başvurunuzun reddedilmesi, verilen cevabı yetersiz bulmanız veya süresinde cevap verilmemesi hâlinde; cevabı öğrendiğiniz tarihten itibaren 30 gün ve her hâlde başvuru tarihinden itibaren 60 gün içinde Kişisel Verileri Koruma Kurulu\'na şikâyette bulunabilirsiniz (KVKK m.14).\n\n'
          'Hesabınızı ve tüm verilerinizi dilediğiniz an Uygulama içinde Ayarlar → Hesabımı sil yoluyla da silebilirsiniz.',
    ),
    (
      '12. Değişiklikler',
      'Bu aydınlatma metni, işleme faaliyetlerindeki veya mevzuattaki değişikliklere göre güncellenebilir. Güncel metin her zaman Uygulama içinde yayımlanır; önemli değişiklikler Uygulama üzerinden ayrıca bildirilir.',
    ),
  ],
  'en': [
    (
      '1. Data controller',
      'This notice is provided under Article 10 of Turkish Law No. 6698 on the Protection of Personal Data ("KVKK") and the Communiqué on the Procedures and Principles of the Obligation to Inform, to inform users of the AIT COACH mobile app and the app.aitcoach.com web app (the "App").\n\n'
          'Data controller: $_c\n'
          'Address: $_a\n'
          'E-mail: $_e\n'
          'Registered e-mail (KEP): $_k',
    ),
    (
      '2. Categories of personal data',
      'When you use the App, the following personal data is processed:\n\n'
          '• Identity: full name.\n'
          '• Contact: e-mail address.\n'
          '• Customer transactions: analysis results (form score, repetition count, joint angle measurements, detected form issues and the repetitions they occurred in), analysis history, set details, your workout program and chosen days, completed workouts and star streak, favorite exercises, app preferences (language, theme, notification and voice settings).\n'
          '• Transaction security: a one-way hash of your password (the password itself is never stored), session records (sign-in and sign-out times, session ID), IP address, server request and error logs, hashes of e-mail verification and password reset codes and attempt counts, a one-way hash of the random device ID the app creates when installed, used to recognise the device your account is registered to (it holds no other information about your device), and the dates of device changes.\n'
          '• Visual records: exercise videos you upload or record for analysis (they show your body; no sound is recorded) and your optional profile photo.\n'
          '• Special category data (health): height, weight, target weight, body mass index, estimated body fat, body measurements, and the sex and birth year used for these calculations. Posture and movement measurements derived from videos may also qualify as health data.\n'
          '• If you choose to sign in with Google or Apple: the e-mail address, name and account ID verified by that provider.\n\n'
          'No biometric data is processed: body landmarks in videos are used only to analyze the movement, never to identify or verify you. The camera preview is not stored; a video is recorded only when you start recording.',
    ),
    (
      '3. Purposes of processing',
      'Your personal data is processed to:\n\n'
          '• create your membership, manage your account and verify your identity;\n'
          '• analyze your exercise videos with artificial intelligence and show you your form score, repetitions, form issues and how to fix them;\n'
          '• check that the video shows the exercise you selected;\n'
          '• keep your analysis history, progress, workout program and body tracking (weight, BMI, measurements, progress toward your target) and move them to your new device when you change devices;\n'
          '• keep memberships personal: your account works on one registered device, and moving it to another device is confirmed with a code sent to your e-mail address;\n'
          '• send workout reminders on your workout days (if you turn them on);\n'
          '• send e-mail verification and password reset codes;\n'
          '• keep the service secure and prevent unauthorized access and abuse (rate limits, failed sign-in tracking);\n'
          '• find and fix errors in the service;\n'
          '• answer your requests and complaints;\n'
          '• meet legal obligations and respond to requests from competent authorities.\n\n'
          'Your personal data is not used for advertising or marketing and is never sold.',
    ),
    (
      '4. Collection method and legal grounds',
      'Your personal data is collected electronically through the App: from what you enter, the videos you upload or record, records created automatically while you use the App and, if you choose, through Google or Apple sign-in.\n\n'
          'General personal data is processed on these grounds of KVKK Article 5:\n'
          '• necessary for the establishment or performance of a contract (Art. 5/2-c): membership, account, analysis service, program and reminders;\n'
          '• necessary to comply with a legal obligation (Art. 5/2-ç): requests from authorities and statutory record-keeping;\n'
          '• necessary to establish, exercise or protect a right (Art. 5/2-e): evidence in a possible dispute;\n'
          '• legitimate interest, provided it does not harm your fundamental rights and freedoms (Art. 5/2-f): information security, abuse prevention and fixing errors.\n\n'
          'Your health data and videos showing your body are processed on the basis of your explicit consent under KVKK Article 6. Explicit consent is obtained separately from this notice, through the "Explicit Consent Text". Video analysis and body tracking need this data, so without your consent these features cannot be offered.',
    ),
    (
      '5. Transfers of personal data',
      'Within Turkey: the App is hosted on servers in a data center of TREAS (Dokunmatik Ekran Teknolojileri Bilişim İnşaat Tic. Ltd. Şti.) in Istanbul, Turkey. Account details, videos, analysis results, body tracking and app data are stored on these servers, within Turkey; the hosting provider acts as a data processor. Apart from this, your personal data may be transferred to competent public authorities and courts only where there is a legal request or obligation, in line with KVKK Article 8.\n\n'
          'Abroad: your videos, health data and analysis results are not transferred abroad. Your personal data is transferred abroad only in the following limited cases, so that the service can be provided:\n'
          '• Resend, Inc. (United States): e-mail delivery. Only your e-mail address, name and the verification or reset code are transferred.\n'
          '• Google LLC and Apple Inc. (United States): only if you choose to sign in with them, for authentication.\n\n'
          'As the Personal Data Protection Board has not announced an adequacy decision for these countries, the transfers rely on the appropriate safeguards of KVKK Article 9, namely the standard contracts announced by the Board; signed standard contracts are notified to the Authority within five business days.\n\n'
          'Your personal data is not transferred to any other third party.',
    ),
    (
      '6. Retention and deletion',
      'Your personal data is kept for as long as its purposes require, and in particular:\n\n'
          '• Exercise videos: 30 days from upload, then deleted automatically. You can also delete them at any time in the App.\n'
          '• Analysis results, account details, body tracking and app data (program, stars, favorites, profile photo): until you delete your account.\n'
          '• E-mail verification and password reset codes: valid for 15 minutes; unused codes expire.\n'
          '• Sessions: 30 days with "Remember me", otherwise 12 hours; ended immediately when you sign out.\n'
          '• Security and error logs: at most 6 months.\n\n'
          'Deleting your account in Settings → Delete account permanently deletes your account, videos, analysis results and app data. Data whose retention period has ended or whose purpose no longer applies is deleted, destroyed or anonymized under the Regulation on the Deletion, Destruction or Anonymization of Personal Data. If the law requires a longer period or there is a dispute, the data concerned may be kept only for that purpose and for as long as necessary.',
    ),
    (
      '7. Automated analysis',
      'Your form score, repetition count, form issues and the exercise check are produced by automated analysis of your videos with artificial intelligence. They are for information only and do not replace a medical diagnosis, treatment or a professional coach. If you have a health condition, consult a health professional before exercising. If you believe an automated result works against you, you may object under KVKK Article 11.',
    ),
    (
      '8. Data security',
      'Under KVKK Article 12, administrative and technical measures protect your personal data, including: encrypted connections (HTTPS/TLS); passwords stored only as one-way hashes; the session key stored encrypted on your device; each user can access only their own data; videos stored under random names and deleted after 30 days; limits on failed sign-ins and requests; and logs that never contain passwords, session keys or e-mail addresses.',
    ),
    (
      '9. Children',
      'The App is not intended for people under 18. Users under 18 may use the App only with the consent of their parent or guardian. If we learn that data of a user under 18 is processed without such consent, it is deleted.',
    ),
    (
      '10. Your rights under KVKK Article 11',
      'By applying to the data controller you may:\n'
          'a) learn whether your personal data is processed;\n'
          'b) request information if it is processed;\n'
          'c) learn the purpose of processing and whether it is used accordingly;\n'
          'ç) know the third parties in Turkey or abroad to whom it is transferred;\n'
          'd) request correction if it is incomplete or inaccurate;\n'
          'e) request deletion or destruction under the conditions of KVKK Article 7;\n'
          'f) request that actions under (d) and (e) be notified to third parties to whom the data was transferred;\n'
          'g) object to a result against you arising exclusively from automated analysis of your data;\n'
          'ğ) claim compensation for damages arising from unlawful processing.\n\n'
          'You may withdraw your explicit consent at any time. Withdrawal does not affect processing carried out before it, but video analysis and body tracking can no longer be offered afterwards.',
    ),
    (
      '11. How to apply',
      'You can send requests in Turkish and in writing, under the Communiqué on Applications to the Data Controller:\n'
          '• with a wet-signed letter, in person or through a notary, to $_a;\n'
          '• from your registered e-mail (KEP) address, or with a secure electronic or mobile signature, to $_k;\n'
          '• from the e-mail address registered in the App, to $_e.\n\n'
          'Your application must include your full name, signature (for written applications), Turkish ID number (for foreigners: nationality and passport or ID number), address for notifications, e-mail address if any, telephone number and the subject of your request.\n\n'
          'Your application is concluded free of charge as soon as possible and within 30 days at the latest. If the action involves an additional cost, the fee in the tariff set by the Personal Data Protection Board may be charged. If your application is rejected, you find the answer insufficient or no answer is given in time, you may complain to the Personal Data Protection Board within 30 days of learning the answer and in any case within 60 days of your application (KVKK Art. 14).\n\n'
          'You can also delete your account and all your data at any time in the App under Settings → Delete account.',
    ),
    (
      '12. Changes',
      'This notice may be updated to reflect changes in processing or in the law. The current version is always published in the App; significant changes are also announced in the App.',
    ),
  ],
};

/// Explicit consent text (KVKK Art. 6 and 9), kept separate from the
/// information notice as the Board expects: it names exactly what the
/// consent covers and how to withdraw it.
final Map<String, List<KvkkSection>> explicitConsent = {
  'tr': [
    (
      'Açık Rıza Metni',
      '$_c tarafından hazırlanan KVKK Aydınlatma Metni\'ni okudum ve anladım. Bu kapsamda, özgür irademle ve bilgilendirilmiş olarak aşağıdaki işlemlere açık rıza veriyorum:\n\n'
          '1. Vücut görüntümü içeren egzersiz videolarımın, hareket formumun yapay zekâ ile analiz edilmesi amacıyla işlenmesi ve 30 gün boyunca saklanması.\n\n'
          '2. Boy, kilo, hedef kilo, vücut kitle indeksi, tahmini vücut yağ oranı, vücut ölçüleri ile cinsiyet ve doğum yılı gibi sağlık verilerimin vücut takibi ve gelişimimin gösterilmesi amacıyla işlenmesi ve hesabımla birlikte saklanması.\n\n'
          'Bu veriler Türkiye\'deki sunucularda saklanır ve yurt dışına aktarılmaz.',
    ),
    (
      'Rızanın geri alınması',
      'Açık rızamı dilediğim zaman, Uygulamada Ayarlar → Hesabımı sil yoluyla ya da $_e adresine bildirerek geri alabileceğimi biliyorum. Geri almanın, o tarihe kadar yapılan işlemleri etkilemeyeceğini; geri almamdan sonra video analizi ve vücut takibi özelliklerinin sunulamayacağını biliyorum.',
    ),
  ],
  'en': [
    (
      'Explicit Consent Text',
      'I have read and understood the KVKK Privacy Notice prepared by $_c. On this basis I freely give my informed, explicit consent to:\n\n'
          '1. the processing of my exercise videos, which show my body, to analyze my form with artificial intelligence, and their storage for 30 days;\n\n'
          '2. the processing of my health data such as height, weight, target weight, body mass index, estimated body fat, body measurements, sex and birth year, to track my body and show my progress, and its storage with my account.\n\n'
          'This data is stored on servers in Turkey and is not transferred abroad.',
    ),
    (
      'Withdrawing consent',
      'I know I can withdraw my explicit consent at any time in the App under Settings → Delete account, or by writing to $_e. Withdrawal does not affect processing carried out before it; after withdrawal, video analysis and body tracking can no longer be offered.',
    ),
  ],
};
