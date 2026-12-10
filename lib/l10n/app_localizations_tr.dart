// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'AIT';

  @override
  String get appTagline => 'Formunu ölç. Daha iyi kaldır.';

  @override
  String get commonCancel => 'Vazgeç';

  @override
  String get commonClose => 'Kapat';

  @override
  String get commonContinue => 'Devam et';

  @override
  String get commonSave => 'Kaydet';

  @override
  String get commonDelete => 'Sil';

  @override
  String get commonRetry => 'Tekrar dene';

  @override
  String get commonOk => 'Tamam';

  @override
  String get commonSeeAll => 'Tümünü gör';

  @override
  String get commonComingSoon => 'Yakında';

  @override
  String get commonBack => 'Geri';

  @override
  String get commonDone => 'Bitti';

  @override
  String get commonEdit => 'Düzenle';

  @override
  String get commonAdd => 'Ekle';

  @override
  String get commonNotSet => 'Belirtilmedi';

  @override
  String get errorNetwork =>
      'Sunucuya ulaşılamadı. İnternet bağlantını kontrol et.';

  @override
  String get errorTimeout =>
      'Sunucu zamanında yanıt vermedi. Lütfen tekrar dene.';

  @override
  String get errorSessionExpired =>
      'Oturumun sona erdi. Lütfen tekrar giriş yap.';

  @override
  String get errorInvalidCredentials => 'E-posta veya şifre hatalı.';

  @override
  String get errorEmailTaken =>
      'Bu e-posta adresiyle kayıtlı bir hesap zaten var.';

  @override
  String get errorInvalidInput =>
      'Girilen bilgiler geçersiz. Lütfen kontrol et.';

  @override
  String get errorInvalidCode => 'Kod geçersiz veya süresi dolmuş.';

  @override
  String get errorTooLarge => 'Video dosyası çok büyük.';

  @override
  String errorVideoTooLong(String duration, String limit) {
    return 'Bu video $duration, en fazla $limit olabilir. Videoyu kısaltıp tekrar seç.';
  }

  @override
  String get errorUnsupportedMedia =>
      'Dosya geçerli bir video değil. MP4, MOV veya AVI yükle.';

  @override
  String get errorRateLimited =>
      'Çok fazla istek gönderildi. Lütfen biraz sonra tekrar dene.';

  @override
  String get errorNotConfigured => 'Bu özellik henüz yapılandırılmadı.';

  @override
  String get errorUnavailable =>
      'Hizmet şu anda kullanılamıyor. Lütfen daha sonra tekrar dene.';

  @override
  String get errorAnalysisFailed =>
      'Video analiz edilemedi. Tüm vücudunun göründüğü net bir video dene.';

  @override
  String get analysisErrorNoPerson =>
      'Videoda vücudun net görünmedi. Telefonu sabitle, tüm vücudun kadrajda olsun ve iyi ışıkta tekrar çek.';

  @override
  String get analysisErrorExerciseMismatch =>
      'Video seçtiğin harekete benzemiyor. Ana sayfada doğru hareketi seçip videoyu yeniden yükle.';

  @override
  String get analysisErrorLooksLikeSquat =>
      'Bu video lunge\'a değil squat\'a benziyor. Ana sayfada Squat\'ı seçip videoyu yeniden yükle.';

  @override
  String get analysisErrorLooksLikeLunge =>
      'Bu video squat\'a değil lunge\'a benziyor. Ana sayfada Lunge\'ı seçip videoyu yeniden yükle.';

  @override
  String get analysisErrorUnreadable =>
      'Video açılamadı ya da eksik. Dosya bozuk olabilir; telefonunun kamerasıyla yeniden çekip tekrar yükle.';

  @override
  String get analysisErrorTooShort =>
      'Video çok kısa. En az 2 saniyelik ve en az bir tam tekrar içeren bir video yükle.';

  @override
  String get analysisErrorBodyOutOfFrame =>
      'Vücudunun bir kısmı (çoğunlukla ayaklar veya dizler) kadraj dışında kaldı. Telefonu biraz uzaklaştır, baştan ayağa görünecek şekilde çek.';

  @override
  String get analysisErrorUnsupported => 'Bu hareket henüz analiz edilemiyor.';

  @override
  String get analysisErrorUnsuitable =>
      'Video okunamadı veya analiz için uygun değil. Net ve kısa bir video yükle.';

  @override
  String get analysisErrorUnavailable =>
      'Analiz servisi şu an hazır değil. Biraz sonra tekrar dene.';

  @override
  String get analysisErrorInterrupted =>
      'Analiz yarıda kaldı çünkü sunucu yeniden başlatıldı. Videoyu tekrar yükle.';

  @override
  String get warningTitle => 'Kayıt hakkında';

  @override
  String get warningCameraTooFar =>
      'Kamera çok uzaktaydı; bir dahaki sefere biraz yaklaş.';

  @override
  String get warningCameraTooClose =>
      'Kamera çok yakındı; bir dahaki sefere biraz uzaklaş.';

  @override
  String get warningLowPoseConfidence =>
      'Vücudun bazı anlarda net algılanamadı; tüm vücudunun kadrajda olduğundan emin ol.';

  @override
  String get warningBodyPartlyOut =>
      'Vücudun bazı karelerde tam görünmedi; sonuçları buna göre değerlendir.';

  @override
  String get warningLowFrameRate =>
      'Videonun kare hızı düşük; sonuçlar daha az güvenilir olabilir.';

  @override
  String get errorServer => 'Sunucuda bir hata oluştu. Lütfen tekrar dene.';

  @override
  String get errorUnknown => 'Bir şeyler ters gitti. Lütfen tekrar dene.';

  @override
  String get errorDeviceChangeRequired =>
      'Bu hesap başka bir cihaza kayıtlı. Bu cihaza taşımak için e-postana gönderilen kodu girmelisin.';

  @override
  String get errorDeviceLimit =>
      'Bu hesap son 30 günde cihaz değiştirme hakkını kullandı; şu an yeni bir cihaza taşınamaz. Üyelik kişiseldir. Yardım için bize yazabilirsin.';

  @override
  String get errorDeviceReplaced =>
      'Hesabın başka bir cihaza taşındı, bu cihazdaki oturumun kapandı. Bu sen değilsen hemen şifreni değiştir.';

  @override
  String get deviceChangeTitle => 'Yeni cihaz';

  @override
  String get deviceChangeBody =>
      'Üyelik kişiseldir ve tek bir cihazda kullanılabilir. Bu hesap şu an başka bir cihaza kayıtlı.';

  @override
  String get deviceChangeCodePrompt =>
      'Hesabını bu cihaza taşımak için e-posta adresine gönderdiğimiz kodu gir. Taşıdığında diğer cihazdaki oturumun kapanır.';

  @override
  String get deviceChangeLimitNote =>
      'Cihaz 30 günde en fazla 2 kez değiştirilebilir.';

  @override
  String get deviceChangeAction => 'Bu cihaza taşı';

  @override
  String get errorDailyLimit =>
      'Ücretsiz kullanım hakkın bugünlük doldu. Hakların yarın yenilenecek.';

  @override
  String quotaRemaining(int remaining, int limit) {
    return 'Bugün $remaining/$limit ücretsiz video hakkın kaldı.';
  }

  @override
  String quotaUsedUp(int limit) {
    return 'Ücretsiz kullanım hakkın bugünlük doldu. Her gün $limit ücretsiz video yükleyebilirsin; hakların yarın yenilenecek.';
  }

  @override
  String quotaNotEnough(int remaining, int count) {
    return 'Bugün $remaining ücretsiz video hakkın kaldı, $count set yükleyemezsin. Set sayısını azalt ya da yarın tekrar dene.';
  }

  @override
  String get exerciseSquat => 'Squat';

  @override
  String get exercisePushUp => 'Şınav';

  @override
  String get exerciseBicepsCurl => 'Biceps curl';

  @override
  String get exercisePlank => 'Plank';

  @override
  String get exerciseLunge => 'Lunge';

  @override
  String get exerciseDeadlift => 'Deadlift';

  @override
  String get exerciseShoulderPress => 'Omuz press';

  @override
  String get exerciseSquatDescription =>
      'Alt vücut kuvvetini geliştiren temel bir bileşik hareket. Kalça, diz ve ayak bileği kontrolü doğru form için belirleyicidir.';

  @override
  String get exercisePushUpDescription =>
      'Göğüs, omuz ve kol kuvvetini geliştirirken gövde stabilitesini çalıştıran fonksiyonel bir hareket.';

  @override
  String get exerciseBicepsCurlDescription =>
      'Ön kol kaslarını çalıştıran, dambılla yapılan bir izolasyon hareketi. Dirseklerin sabit kalması ve kontrollü tempo doğru form için belirleyicidir.';

  @override
  String get exercisePlankDescription =>
      'Core dayanıklılığını ve duruş stabilitesini geliştiren izometrik bir egzersiz.';

  @override
  String get exerciseLungeDescription =>
      'Tek bacak kuvveti, denge ve koordinasyon geliştiren bir alt vücut hareketi.';

  @override
  String get exerciseDeadliftDescription =>
      'Arka zincir kaslarını güçlendiren, kalçadan menteşe hareketine dayanan temel bir kuvvet egzersizi.';

  @override
  String get exerciseShoulderPressDescription =>
      'Omuz ve kol kuvvetini geliştiren, gövde kontrolü gerektiren bir itiş hareketi.';

  @override
  String get muscleCore => 'Core kasları';

  @override
  String get muscleCalves => 'Baldır kasları';

  @override
  String get muscleForearms => 'Ön kol kasları';

  @override
  String get squatMistake1 => 'Dizlerin içe çökmesi';

  @override
  String get squatMistake2 => 'Gövdenin fazla öne eğilmesi';

  @override
  String get squatMistake3 => 'Topukların yerden kalkması';

  @override
  String get squatMistake4 => 'Yetersiz derinlik';

  @override
  String get squatTip1 => 'Ayaklarını omuz genişliğinde aç.';

  @override
  String get squatTip2 => 'Dizlerini ayak parmaklarınla aynı hizada tut.';

  @override
  String get squatTip3 => 'İnerken ve kalkarken tempoyu kontrollü tut.';

  @override
  String get pushUpMistake1 => 'Kalçanın aşağı düşmesi';

  @override
  String get pushUpMistake2 => 'Dirseklerin fazla dışa açılması';

  @override
  String get pushUpMistake3 => 'Boynun öne uzatılması';

  @override
  String get pushUpMistake4 => 'Hareketin yarım bırakılması';

  @override
  String get pushUpTip1 => 'Omuz, kalça ve ayaklarını tek çizgide tut.';

  @override
  String get pushUpTip2 => 'Dirseklerini gövdene yaklaşık 45° açıyla bük.';

  @override
  String get pushUpTip3 =>
      'Göğsünü yere yakın indir, kolların tam açılana kadar it.';

  @override
  String get bicepsCurlMistake1 => 'Gövdeyi sallayarak güç almak';

  @override
  String get bicepsCurlMistake2 => 'Dirseklerin öne kayması';

  @override
  String get bicepsCurlMistake3 =>
      'Kolu tam açmadan ya da tam bükmeden yarım bırakmak';

  @override
  String get bicepsCurlTip1 => 'Dirseklerini gövdenin yanında sabit tut.';

  @override
  String get bicepsCurlTip2 =>
      'Dambılı omzuna kadar kaldır, inerken kolunu tam aç.';

  @override
  String get bicepsCurlTip3 =>
      'Kaldırırken ve indirirken tempoyu kontrollü tut.';

  @override
  String get plankMistake1 => 'Belin aşağı çökmesi';

  @override
  String get plankMistake2 => 'Kalçanın fazla yukarı kalkması';

  @override
  String get plankMistake3 => 'Boynun nötr tutulmaması';

  @override
  String get plankTip1 => 'Dirseklerini omuzlarının altında tut.';

  @override
  String get plankTip2 => 'Karın ve kalça kaslarını sık.';

  @override
  String get plankTip3 => 'Nefesini tutma, düzenli nefes al.';

  @override
  String get lungeMistake1 => 'Ön dizin ayak ucunu çok geçmesi';

  @override
  String get lungeMistake2 => 'Gövdenin öne düşmesi';

  @override
  String get lungeMistake3 => 'Dengenin kaybedilmesi';

  @override
  String get lungeTip1 => 'Adımını yeterince uzun at.';

  @override
  String get lungeTip2 => 'Gövdeni dik tut.';

  @override
  String get lungeTip3 => 'Arka dizini yere yakın indir.';

  @override
  String get deadliftMistake1 => 'Sırtın yuvarlanması';

  @override
  String get deadliftMistake2 => 'Barın vücuttan uzaklaşması';

  @override
  String get deadliftMistake3 => 'Hareketi bel ile başlatmak';

  @override
  String get deadliftTip1 => 'Hareketi kalçadan menteşe yaparak başlat.';

  @override
  String get deadliftTip2 => 'Barı bacaklarına yakın tut.';

  @override
  String get deadliftTip3 => 'Sırtını nötr ve sabit tut.';

  @override
  String get shoulderPressMistake1 => 'Belin aşırı çukurlaşması';

  @override
  String get shoulderPressMistake2 => 'Dirseklerin fazla dışa açılması';

  @override
  String get shoulderPressMistake3 => 'Hareketin yarım yapılması';

  @override
  String get shoulderPressTip1 => 'Karın kaslarını sıkarak gövdeni sabitle.';

  @override
  String get shoulderPressTip2 => 'Ağırlığı başının üzerine düz bir hatta it.';

  @override
  String get shoulderPressTip3 => 'İnişi kontrollü yap.';

  @override
  String get issueInsufficientDepth => 'Yeterince derine inmedin.';

  @override
  String get issueInsufficientDepthFix =>
      'Kalçanı dizlerinle aynı seviyeye kadar indirmeyi hedefle.';

  @override
  String get issueKneeAngle => 'Diz açın yeterli seviyeye ulaşmadı.';

  @override
  String get issueKneeAngleFix =>
      'Kalçanı geriye iterek dizlerini daha fazla bük.';

  @override
  String get issueTooDeep =>
      'Çok derine indin ya da alt noktada dengesizleştin.';

  @override
  String get issueTooDeepFix =>
      'Alt noktada kontrolü kaybetmeden durabileceğin derinlikte kal.';

  @override
  String get issueTooFast => 'Hareketi çok hızlı yaptın.';

  @override
  String get issueTooFastFix =>
      'İnişi yaklaşık 2 saniyede, kalkışı kontrollü yap.';

  @override
  String get issueIncompleteRep => 'Bazı tekrarları tamamlamadın.';

  @override
  String get issueIncompleteRepFix => 'Her tekrarda tam inip tam kalk.';

  @override
  String get issueTorsoLean => 'Gövden fazla öne eğildi.';

  @override
  String get issueTorsoLeanFix => 'Göğsünü açık tut ve bakışını ileriye ver.';

  @override
  String get issueHipHinge => 'Kalçan yeterince geride değildi.';

  @override
  String get issueHipHingeFix => 'İnişe kalçanı geriye iterek başla.';

  @override
  String get issueHeelRise => 'Topukların yerden kalktı.';

  @override
  String get issueHeelRiseFix =>
      'Ağırlığını topuklarına ver, topuklarını yere bastır.';

  @override
  String get issueKneeValgus => 'Dizlerin içeri çöktü.';

  @override
  String get issueKneeValgusFix =>
      'Dizlerini ayak parmaklarınla aynı yöne, hafif dışarı it.';

  @override
  String get issueKneeShift => 'Dizlerin bir yana kaydı.';

  @override
  String get issueKneeShiftFix =>
      'Ağırlığını iki ayağına eşit dağıt, dizlerini ortada tut.';

  @override
  String get issueHipsSagging => 'Kalçan aşağı düştü.';

  @override
  String get issueHipsSaggingFix =>
      'Karın ve kalça kaslarını sıkarak vücudunu düz tut.';

  @override
  String get issueHipsTooHigh => 'Kalçan fazla yukarıda kaldı.';

  @override
  String get issueHipsTooHighFix =>
      'Kalçanı omuz ve topukların hizasına indir.';

  @override
  String get issueBackBent => 'Sırtın bükülmüş görünüyor.';

  @override
  String get issueBackBentFix =>
      'Başından topuklarına kadar düz bir çizgi oluştur.';

  @override
  String get issueNotLowEnough => 'Göğsün yeterince yere yaklaşmadı.';

  @override
  String get issueNotLowEnoughFix =>
      'Dirseklerin yaklaşık 90° bükülene kadar in.';

  @override
  String get issueIncompleteUp => 'Kolların tam açılmadı.';

  @override
  String get issueIncompleteUpFix =>
      'Her tekrarın sonunda kollarını tamamen aç.';

  @override
  String get issueElbowsFlared => 'Dirseklerin fazla dışa açıldı.';

  @override
  String get issueElbowsFlaredFix =>
      'Dirseklerini gövdene yaklaşık 45° açıyla tut.';

  @override
  String get issueCurlPartialRange => 'Hareketi yarım yaptın.';

  @override
  String get issueCurlPartialRangeFix =>
      'Dambılı omzuna kadar kaldır, inerken kolunu tam aç.';

  @override
  String get issueCurlTooFast => 'Tekrarları çok hızlı yaptın.';

  @override
  String get issueCurlTooFastFix =>
      'Kaldırırken ve indirirken yavaş ve kontrollü ol.';

  @override
  String get issueCurlBodySwing => 'Gövdeni sallayarak güç aldın.';

  @override
  String get issueCurlBodySwingFix =>
      'Gövdeni sabit tut; ağırlık seni zorluyorsa daha hafif dambıl seç.';

  @override
  String get issueCurlElbowDrift => 'Dirseklerin gövdenden uzaklaştı.';

  @override
  String get issueCurlElbowDriftFix =>
      'Dirseklerini gövdenin yanında sabit tut, sadece ön kolun hareket etsin.';

  @override
  String get issueLungeShallow => 'Yeterince derine inmedin.';

  @override
  String get issueLungeShallowFix =>
      'Arka dizini yere yaklaşana kadar indir; ön dizin yaklaşık 90° olsun.';

  @override
  String get issueLungeKneePastToes => 'Ön dizin ayak ucunu fazla geçti.';

  @override
  String get issueLungeKneePastToesFix =>
      'Adımını biraz uzat ve ağırlığını ön ayağının topuğuna ver.';

  @override
  String get issuePlankHeadDropped => 'Başın aşağı düştü.';

  @override
  String get issuePlankHeadDroppedFix =>
      'Boynunu gövdenle aynı hizada tut, yere bak.';

  @override
  String get issueShoulders => 'Omuz hizan bozuldu.';

  @override
  String get issueShouldersFix =>
      'Ellerini omuzlarının hemen altına yerleştir.';

  @override
  String get issueGeneric => 'Formunda düzeltilmesi gereken bir nokta var.';

  @override
  String get issueGenericFix => 'Hareketi yavaş ve kontrollü tekrarla.';

  @override
  String get issueNoReps => 'Tamamlanmış tekrar bulunamadı.';

  @override
  String get issueNoRepsFix =>
      'Hareketi en az bir kez baştan sona tamamla ve kameranın tüm vücudunu gördüğünden emin ol.';

  @override
  String get issueNoneTitle => 'Belirgin bir form hatası bulunmadı.';

  @override
  String get issueNoneMessage =>
      'Aynı kontrolü koruyarak tekrar sayını kademeli artırabilirsin.';

  @override
  String programSetsReps(int sets, int reps) {
    return '$sets set × $reps tekrar';
  }

  @override
  String programSetsSeconds(int sets, int seconds) {
    return '$sets set × $seconds sn';
  }

  @override
  String get focusLowerBody => 'Alt vücut';

  @override
  String get focusUpperBody => 'Üst vücut';

  @override
  String get focusRecovery => 'Toparlanma';

  @override
  String get focusFullBody => 'Tüm vücut';

  @override
  String get focusPosterior => 'Arka zincir';

  @override
  String get focusCoreMobility => 'Core ve mobilite';

  @override
  String get focusRest => 'Dinlenme';

  @override
  String get noteKneesOverToes => 'Diz ve ayak hizasını koru.';

  @override
  String get noteTorsoUpright => 'Gövdeni dik tut.';

  @override
  String get noteCoreBraced => 'Core bölgeni aktif tut.';

  @override
  String get noteHipsShouldersLine => 'Kalça ve omuz hizasını koru.';

  @override
  String get noteNoLowerBackArch => 'Belini fazla çukurlaştırma.';

  @override
  String get noteControlledDescent => 'İnişi kontrollü yap.';

  @override
  String get noteCoreStability => 'Gövde stabilitesini koru.';

  @override
  String get noteNoSag => 'Belinin çökmesine izin verme.';

  @override
  String get noteNeutralBack => 'Sırtını nötr tut.';

  @override
  String get noteBalance => 'Dengene odaklan.';

  @override
  String get noteBreathing => 'Nefesini düzenli tut.';

  @override
  String get noteMobility => 'Hareket açıklığına odaklan.';

  @override
  String get noteElbowsStill => 'Dirseklerini sabit tut.';

  @override
  String get onboardingSkip => 'Atla';

  @override
  String get onboardingStart => 'Başla';

  @override
  String get onboardingCaptureTitle => 'Egzersizini kaydet';

  @override
  String get onboardingCaptureBody =>
      'Kamerayla kaydet ya da galeriden bir video seç. Tüm vücudunun göründüğü kısa bir video yeterli.';

  @override
  String get onboardingAnalyzeTitle => 'Formunu değerlendir';

  @override
  String get onboardingAnalyzeBody =>
      'Yapay zekâ tekrarlarını sayar, form puanını hesaplar ve düzeltmen gereken noktaları gösterir.';

  @override
  String get onboardingProgressTitle => 'Gelişimini takip et';

  @override
  String get onboardingProgressBody =>
      'Analizlerin hesabına kaydedilir. Puanının, kilonun ve ölçülerinin zaman içindeki değişimini gör.';

  @override
  String get commonPleaseWait => 'Lütfen bekle…';

  @override
  String get validationNameRequired => 'Ad soyad gerekli.';

  @override
  String get validationNameFull => 'Lütfen adını ve soyadını gir.';

  @override
  String get validationEmailRequired => 'E-posta adresi gerekli.';

  @override
  String get validationEmailInvalid =>
      'Geçerli bir e-posta adresi gir (ör. ad@ornek.com).';

  @override
  String get validationPasswordRequired => 'Şifre gerekli.';

  @override
  String validationPasswordMin(int min) {
    return 'Şifre en az $min karakter olmalı.';
  }

  @override
  String validationPasswordMax(int max) {
    return 'Şifre en fazla $max karakter olabilir.';
  }

  @override
  String get validationPasswordLetterDigit =>
      'Şifre en az bir harf ve bir rakam içermeli.';

  @override
  String get validationConfirmRequired => 'Şifreni tekrar gir.';

  @override
  String get validationPasswordsMismatch => 'Şifreler eşleşmiyor.';

  @override
  String get validationCode => '6 haneli kodu gir.';

  @override
  String get authShowPassword => 'Şifreyi göster';

  @override
  String get authHidePassword => 'Şifreyi gizle';

  @override
  String get authGoogleContinue => 'Google ile devam et';

  @override
  String get authGoogleSignUp => 'Google ile kayıt ol';

  @override
  String get authAppleContinue => 'Apple ile devam et';

  @override
  String get authAppleSignUp => 'Apple ile kayıt ol';

  @override
  String get authOr => 'veya';

  @override
  String authWelcomeBack(String name) {
    return 'Tekrar hoş geldin, $name!';
  }

  @override
  String authAccountCreated(String name) {
    return 'Hesabın oluşturuldu. Hoş geldin, $name!';
  }

  @override
  String get authEmail => 'E-posta adresi';

  @override
  String get authEmailHint => 'ad@ornek.com';

  @override
  String get authPassword => 'Şifre';

  @override
  String get authConfirmPassword => 'Şifre tekrarı';

  @override
  String get authFullName => 'Ad soyad';

  @override
  String get authFullNameHint => 'Ayşe Yılmaz';

  @override
  String get authRememberMe => 'Beni hatırla';

  @override
  String get authForgotPassword => 'Şifremi unuttum';

  @override
  String get authSignIn => 'Giriş yap';

  @override
  String get authSigningIn => 'Giriş yapılıyor…';

  @override
  String get authSignUp => 'Kayıt ol';

  @override
  String get authCreateAccount => 'Hesap oluştur';

  @override
  String get authCreatingAccount => 'Hesap oluşturuluyor…';

  @override
  String get authNoAccount => 'Hesabın yok mu?';

  @override
  String get authHaveAccount => 'Zaten hesabın var mı?';

  @override
  String get authTermsPrefix => '';

  @override
  String get authTermsMiddle => '\'nı ve ';

  @override
  String get authTermsSuffix => '\'nı okudum, kabul ediyorum.';

  @override
  String get authTermsRequired => 'Devam etmek için koşulları kabul etmelisin.';

  @override
  String get authConsentText => '';

  @override
  String get authConsentSuffix => '\'ni okudum ve açık rıza veriyorum.';

  @override
  String get authConsentRequired =>
      'Analiz için videolarının işlenmesine onay vermelisin.';

  @override
  String get authKvkkInfoPrefix => 'Kişisel verilerinin nasıl işlendiği ';

  @override
  String get authKvkkInfoSuffix => '\'nde anlatılıyor.';

  @override
  String authSocialNotConfigured(String provider) {
    return '$provider ile giriş bu cihazda henüz kullanılamıyor. Şimdilik e-posta ve şifre ile devam edebilirsin.';
  }

  @override
  String get authLoginTitle => 'Tekrar hoş geldin';

  @override
  String get authLoginSubtitle =>
      'Antrenmanlarına kaldığın yerden devam etmek için giriş yap.';

  @override
  String get authRegisterTitle => 'Hesabını oluştur';

  @override
  String get authRegisterSubtitle =>
      'Analizlerin hesabına kaydedilir; ilerlemeni her cihazdan takip edebilirsin.';

  @override
  String get authHeroTitle => 'Her tekrarda\ndaha doğru form.';

  @override
  String get authHeroBody =>
      'Videonu yükle; tekrarlarını sayalım, formunu ölçelim.';

  @override
  String get authFeatureCaptureTitle => 'Kaydet veya yükle';

  @override
  String get authFeatureCaptureBody =>
      'Kamerayla kaydet ya da galeriden video seç.';

  @override
  String get authFeatureFeedbackTitle => 'Net geri bildirim';

  @override
  String get authFeatureFeedbackBody =>
      'Form puanı, tekrar sayısı ve düzeltme önerileri.';

  @override
  String get authFeatureProgressTitle => 'Gelişim takibi';

  @override
  String get authFeatureProgressBody =>
      'Puanının ve ölçülerinin zaman içindeki değişimi.';

  @override
  String passwordRuleLength(int min) {
    return 'En az $min karakter';
  }

  @override
  String get passwordRuleLetter => 'Bir harf';

  @override
  String get passwordRuleDigit => 'Bir rakam';

  @override
  String get passwordRuleMet => 'karşılandı';

  @override
  String get passwordRuleUnmet => 'karşılanmadı';

  @override
  String get resetTitle => 'Şifre sıfırlama';

  @override
  String get resetIntro =>
      'Hesabının e-posta adresini gir; sana 6 haneli bir doğrulama kodu gönderelim.';

  @override
  String resetCodeSentBody(String email) {
    return '$email adresiyle kayıtlı bir hesap varsa kod gönderildi. Kodu ve yeni şifreni gir.';
  }

  @override
  String get resetSendCode => 'Kod gönder';

  @override
  String get resetCode => 'Doğrulama kodu';

  @override
  String get resetNewPassword => 'Yeni şifre';

  @override
  String get resetSetPassword => 'Şifreyi değiştir';

  @override
  String get resetResend => 'Kodu tekrar gönder';

  @override
  String resetResendIn(int seconds) {
    return '$seconds sn sonra tekrar gönderebilirsin';
  }

  @override
  String get resetSuccess =>
      'Şifren değiştirildi. Yeni şifrenle giriş yapabilirsin.';

  @override
  String get verifyTitle => 'E-posta adresini doğrula';

  @override
  String verifyBody(String email) {
    return '$email adresine gönderdiğimiz 6 haneli kodu gir.';
  }

  @override
  String get verifyAction => 'Doğrula';

  @override
  String get verifyResend => 'Yeni kod gönder';

  @override
  String get verifyCodeSent => 'Yeni kod e-posta adresine gönderildi.';

  @override
  String get verifySuccess => 'E-posta adresin doğrulandı.';

  @override
  String get legalTermsTitle => 'Kullanım Koşulları';

  @override
  String get legalPrivacyTitle => 'Gizlilik Politikası';

  @override
  String get navHome => 'Ana sayfa';

  @override
  String get navProgram => 'Program';

  @override
  String get navProgress => 'Gelişim';

  @override
  String get navHistory => 'Geçmiş';

  @override
  String get navProfile => 'Profil';

  @override
  String unitSeconds(int seconds) {
    return '$seconds sn';
  }

  @override
  String recordTitle(String exercise) {
    return '$exercise kaydı';
  }

  @override
  String get recordSwitchCamera => 'Kamerayı değiştir';

  @override
  String get recordFramingHint =>
      'Telefonu sabitle, 2-3 metre geri çekil ve tüm vücudunun çerçeveye girdiğinden emin ol.';

  @override
  String get filmSquat =>
      'Telefonu bel hizasında, önden ya da 45° çaprazdan koy; 2-3 metre geri çekil.';

  @override
  String get filmPushUp =>
      'Telefonu yere, tam yandan koy; baştan ayağa vücudun görünsün.';

  @override
  String get filmBicepsCurl =>
      'Telefonu göğüs hizasında, önden ya da yandan koy; kolların ve gövden görünsün.';

  @override
  String get filmPlank =>
      'Telefonu yere, tam yandan koy; omuz, kalça ve topukların görünsün.';

  @override
  String get filmLunge =>
      'Telefonu yandan, kalça hizasında koy; adım attığın alan da kadraja girsin.';

  @override
  String get checkTitle => 'Kayda başlamadan önce';

  @override
  String get checkWholeBody =>
      'Hareket boyunca tüm vücudun kadrajda kalsın (ekrandaki çerçeve rehber olur).';

  @override
  String get checkPhoneSteady => 'Telefonu bir yere yasla; elde tutma.';

  @override
  String get checkLight =>
      'Ortam aydınlık olsun, ışık arkandan değil önünden gelsin.';

  @override
  String get checkReady => 'Hazırım, kayda başla';

  @override
  String get recordGetReady => 'Hazırlan…';

  @override
  String get recordRecordingHint =>
      'Hareketi kontrollü yap. Bitirdiğinde durdur; en fazla 60 saniye kaydedilir.';

  @override
  String get recordGo => 'Başla';

  @override
  String get recordStart => 'Kaydı başlat';

  @override
  String get recordStop => 'Kaydı durdur';

  @override
  String get recordCameraError =>
      'Kameraya erişilemedi. Kamera iznini kontrol edip tekrar dene ya da galeriden video yükle.';

  @override
  String get progressTitle => 'Analiz';

  @override
  String get progressUploading => 'Video yükleniyor';

  @override
  String get progressQueued => 'Analiz sırasında';

  @override
  String get progressProcessing => 'Hareketin analiz ediliyor';

  @override
  String progressVideoSize(String size) {
    return '$size MB video';
  }

  @override
  String get progressLeaveHint =>
      'Bu ekrandan ayrılabilirsin; analiz bitince sonucu Geçmiş\'te görürsün.';

  @override
  String get progressFailedTitle => 'Analiz tamamlanamadı';

  @override
  String voiceResultSummary(int score, int reps, String issue) {
    return 'Analiz tamamlandı. Puanın $score. $reps tekrar. $issue';
  }

  @override
  String voicePlankSummary(int score, int seconds, String issue) {
    return 'Analiz tamamlandı. Puanın $score. $seconds saniye plank. $issue';
  }

  @override
  String get scoreExcellent => 'Mükemmel';

  @override
  String get scoreGood => 'İyi';

  @override
  String get scoreFair => 'Geliştirilebilir';

  @override
  String get scoreNeedsWork => 'Çalışılmalı';

  @override
  String get resultScoreCaption => 'form puanı';

  @override
  String get resultNotScored => 'Puanlanamadı';

  @override
  String get resultNotScoredBody =>
      'Videoda tamamlanmış bir tekrar bulunamadı, bu yüzden puan verilmedi. Hareketi en az bir kez baştan sona tamamlayıp tekrar dene.';

  @override
  String get resultNotScoredBodyPlank =>
      'Videoda en az birkaç saniye süren bir plank duruşu bulunamadı, bu yüzden puan verilmedi. Telefonu yana koy, tüm vücudun kadrajda olsun ve pozisyonu birkaç saniye koru.';

  @override
  String get resultReps => 'Tekrar';

  @override
  String get resultHoldTime => 'Tutma süresi';

  @override
  String get resultDuration => 'Süre';

  @override
  String get resultConfidence => 'Algılama';

  @override
  String resultValidRepsNote(int valid, int total) {
    return '$total tekrarın $valid tanesi geçerli sayıldı.';
  }

  @override
  String resultFormNoteReps(int count) {
    return 'Bunların $count tanesi geçersiz değil, ancak formun hatalıydı.';
  }

  @override
  String get issueFormNote => 'Tekrar geçerli sayıldı ama formun hatalıydı.';

  @override
  String get replayTitle => 'Analizi izle';

  @override
  String get replayHint =>
      'İskelet, formunun bozulduğu anlarda kırmızıya döner. Bir tekrara dokunup ağır çekimde izle.';

  @override
  String get replayHintSkeletonOnly =>
      'Video bu cihazda değil; hareketini iskelet olarak izliyorsun. Bir tekrara dokunup ağır çekimde izle.';

  @override
  String replayRepCounter(int done, int total) {
    return 'Tekrar $done/$total';
  }

  @override
  String replayRepIssue(int rep, String issue) {
    return 'Tekrar $rep · $issue';
  }

  @override
  String replayRepTooltip(int number) {
    return '$number. tekrarı ağır çekimde izle';
  }

  @override
  String get replayWorstMoment => 'En kötü an';

  @override
  String get replaySkeleton => 'İskeleti göster / gizle';

  @override
  String get replayPlay => 'Oynat';

  @override
  String get replayPause => 'Duraklat';

  @override
  String get replayWatch => 'Bu anı izle';

  @override
  String get resultSummaryClean =>
      'Belirgin bir form hatası bulunmadı. Harika iş!';

  @override
  String resultSummaryIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Düzeltmen gereken $count nokta var.',
      one: 'Düzeltmen gereken 1 nokta var.',
    );
    return '$_temp0';
  }

  @override
  String get resultDepthTitle => 'Derinlik';

  @override
  String get resultAvgKneeAngle => 'Ortalama en düşük diz açısı';

  @override
  String get resultAvgKneeAngleHelp =>
      'Düşük değer daha derin squat demektir; 90° civarı yaygın bir hedeftir.';

  @override
  String get resultRangeOfMotion => 'Hareket açıklığı';

  @override
  String get resultRangeOfMotionHelp =>
      'Dizinin en açık ve en kapalı hali arasındaki fark.';

  @override
  String get resultIssuesTitle => 'Düzeltilecekler';

  @override
  String get resultTipsTitle => 'İpuçları';

  @override
  String get resultNewAnalysis => 'Yeni analiz';

  @override
  String get resultDisclaimer =>
      'Bu değerlendirme yapay zekâ tarafından üretilir ve tıbbi tavsiye değildir. Ağrı hissedersen egzersizi bırak.';

  @override
  String get homeTitle => 'Ana sayfa';

  @override
  String homeGreeting(String name) {
    return 'Merhaba, $name';
  }

  @override
  String get homeVerifyEmail =>
      'E-posta adresini doğrula; şifreni unutursan hesabına bu adresle erişeceksin.';

  @override
  String get homeNewAnalysis => 'Yeni analiz';

  @override
  String get homeNewAnalysisBody =>
      'Hareketi seç, sonra aynı hareketin 1-3 setini yükle ya da kamerayla çek.';

  @override
  String get homeUploadVideo => 'Video yükle';

  @override
  String get homeRecordVideo => 'Kamerayla kaydet';

  @override
  String progressUploadingSet(int current, int total) {
    return 'Set $current/$total yükleniyor';
  }

  @override
  String progressProcessingSets(int done, int total) {
    return 'Setler analiz ediliyor ($done/$total tamamlandı)';
  }

  @override
  String sessionSetCount(int count) {
    return '$count set';
  }

  @override
  String sessionSet(int number) {
    return 'Set $number';
  }

  @override
  String get sessionSetsTitle => 'Setler';

  @override
  String get sessionAverageScore => 'Ortalama form puanı';

  @override
  String get sessionTotalReps => 'Toplam tekrar';

  @override
  String get sessionTotalHold => 'Toplam süre';

  @override
  String get sessionSetFailed => 'Bu set analiz edilemedi.';

  @override
  String get sessionFatigue =>
      'Son setlerde form puanın düştü. Setler arasında biraz daha dinlenmeyi ya da tekrar sayısını azaltmayı dene.';

  @override
  String voiceSessionSummary(int sets, int score, int reps) {
    return 'Analiz tamamlandı. $sets setin ortalama puanı $score. Toplam $reps tekrar.';
  }

  @override
  String recordSetSaved(int number) {
    return 'Set $number kaydedildi';
  }

  @override
  String get recordSetsHint =>
      'Aynı hareketin 3 setine kadar kaydedebilirsin; setler farklı açılardan da çekilebilir.';

  @override
  String recordAnotherSet(int number) {
    return 'Set $number\'i çek';
  }

  @override
  String recordAnalyzeSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seti analiz et',
      one: 'Analize gönder',
    );
    return '$_temp0';
  }

  @override
  String get uploadMaxSets =>
      'En fazla 3 set yükleyebilirsin; ilk 3 video alındı.';

  @override
  String get setsTitle => 'Setlerin';

  @override
  String get setsHint =>
      'Aynı hareketin 3 setine kadar videosunu ekle. Her set ayrı bir video; önden, yandan, arkadan ya da aynı açıdan çekebilirsin.';

  @override
  String get setsEmptySlot => 'Henüz video eklenmedi';

  @override
  String get setsChooseVideo => 'Video seç';

  @override
  String get setsRemove => 'Videoyu kaldır';

  @override
  String setsPreparing(int percent) {
    return 'Video hazırlanıyor %$percent';
  }

  @override
  String setsAnalyze(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seti analiz et',
      one: '1 seti analiz et',
      zero: 'Önce bir set ekle',
    );
    return '$_temp0';
  }

  @override
  String get homeCaptureTip =>
      'En iyi sonuç için tüm vücudun görünsün ve ortam aydınlık olsun.';

  @override
  String get homeSummary => 'Özet';

  @override
  String get homeThisWeek => 'Bu hafta';

  @override
  String get homeAverageScore => 'Ortalama';

  @override
  String get homeBestScore => 'En iyi';

  @override
  String get homeLatest => 'Son analiz';

  @override
  String get homeEmptyTitle => 'Henüz analiz yok';

  @override
  String get homeEmptyBody =>
      'İlk videonu analiz ettiğinde sonuçların burada görünecek.';

  @override
  String get homeToday => 'Bugünün programı';

  @override
  String get homeLibrary => 'Egzersizler';

  @override
  String get homeAiAnalysis => 'Form analizi';

  @override
  String get historyTitle => 'Geçmiş';

  @override
  String historyCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count analiz',
      one: '1 analiz',
    );
    return '$_temp0';
  }

  @override
  String historyReps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tekrar',
      one: '1 tekrar',
    );
    return '$_temp0';
  }

  @override
  String get historyAll => 'Tümü';

  @override
  String get historyErrorTitle => 'Geçmiş yüklenemedi';

  @override
  String get historyNoMatch => 'Bu harekete ait analiz yok';

  @override
  String get historyNoMatchBody => 'Başka bir filtre seç.';

  @override
  String get detailFavorite => 'Favorilere ekle';

  @override
  String get detailUnfavorite => 'Favorilerden çıkar';

  @override
  String get detailComingSoonBody =>
      'Bu hareketin analizi henüz hazır değil. Şimdilik squat ve şınav analiz edilebiliyor.';

  @override
  String get detailMuscles => 'Çalışan kaslar';

  @override
  String get detailMistakes => 'Sık yapılan hatalar';

  @override
  String get progressPageTitle => 'Gelişim';

  @override
  String get progressPageSubtitle =>
      'Form puanını, kilonu ve ölçülerini takip et.';

  @override
  String get progressLocalNote =>
      'Kilo ve ölçü bilgilerin, telefon değiştirdiğinde kaybolmaması için hesabınla birlikte Türkiye\'deki sunucularımızda saklanır.';

  @override
  String get progressScoreTitle => 'Form puanı';

  @override
  String get progressScoreEmptyTitle => 'Trend için en az 2 analiz gerekli';

  @override
  String get progressScoreEmptyBody =>
      'Birkaç analiz yaptıkça form puanının nasıl değiştiğini burada göreceksin.';

  @override
  String get progressWeightTitle => 'Kilo';

  @override
  String get progressGoalAndHeight => 'Hedef ve boy';

  @override
  String get progressWeightEmptyTitle => 'Kilonu kaydet';

  @override
  String get progressWeightEmptyBody =>
      'Düzenli tartılıp kaydettikçe değişimini grafikte görebilirsin.';

  @override
  String get progressAddWeight => 'Kilo ekle';

  @override
  String progressGoal(String target) {
    return 'Hedef: $target kg';
  }

  @override
  String get progressHeight => 'Boy';

  @override
  String get progressTargetWeight => 'Hedef kilo';

  @override
  String get progressCurrentWeight => 'Güncel kilo';

  @override
  String get bodySetupTitle => 'VKİ\'ni hesaplayalım';

  @override
  String get bodySetupBody =>
      'Boyunu ve şu anki kilonu gir; VKİ şu anki kilona göre hesaplanır. Hedef kilonu da eklersen her hafta kilonu yazdıkça hedefe ne kadar yaklaştığını görürsün.';

  @override
  String get bodySetupSave => 'Kaydet ve hesapla';

  @override
  String get progressTargetWeightOptional => 'Hedef kilo (isteğe bağlı)';

  @override
  String get progressRequired => 'Bu alan gerekli.';

  @override
  String progressToGoal(String kg) {
    return 'Hedefe $kg kg kaldı';
  }

  @override
  String get progressGoalReached => 'Hedef kilona ulaştın! 🎉';

  @override
  String progressLastWeighIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Son tartı: $days gün önce',
      one: 'Son tartı: dün',
      zero: 'Son tartı: bugün',
    );
    return '$_temp0';
  }

  @override
  String get progressWeighInDue =>
      'Haftalık tartı zamanı: bu haftaki kilonu yaz.';

  @override
  String get progressAddWeightThisWeek => 'Bu haftaki kilonu gir';

  @override
  String progressRangeError(String min, String max, String unit) {
    return '$min ile $max $unit arasında bir değer gir.';
  }

  @override
  String get progressMeasurementsTitle => 'Vücut ölçüleri';

  @override
  String get progressMeasurementsEmptyTitle => 'Ölçü eklenmedi';

  @override
  String get progressMeasurementsEmptyBody =>
      'Bel, kalça gibi ölçülerini ekleyerek değişimi takip edebilirsin.';

  @override
  String get progressAddMeasurement => 'Ölçü ekle';

  @override
  String progressMeasurementFrom(String value) {
    return 'Başlangıç: $value cm';
  }

  @override
  String get measureWaist => 'Bel';

  @override
  String get measureHip => 'Kalça';

  @override
  String get measureChest => 'Göğüs';

  @override
  String get measureArm => 'Kol';

  @override
  String get measureThigh => 'Bacak';

  @override
  String get bmiTitle => 'Vücut kitle indeksi';

  @override
  String get bmiUnder => 'Zayıf';

  @override
  String get bmiNormal => 'Normal';

  @override
  String get bmiOver => 'Fazla kilolu';

  @override
  String get bmiObese => 'Obez';

  @override
  String get bmiNote => 'VKİ kas kütlesini dikkate almaz.';

  @override
  String get programTitle => 'Program';

  @override
  String get programSubtitle =>
      'Antrenmanlarını haftanın günlerine yerleştir, tamamladıklarını işaretle.';

  @override
  String get programThisWeek => 'Bu hafta';

  @override
  String programDaysDone(int done, int total) {
    return '$done/$total antrenman';
  }

  @override
  String get programToday => 'Bugün';

  @override
  String get programMarkDone => 'Antrenmanı tamamlandı olarak işaretle';

  @override
  String get programAnalyze => 'Kaydet ve analiz et';

  @override
  String get programRestDayBody =>
      'Dinlenme günü. Hafif yürüyüş veya esneme yapabilirsin.';

  @override
  String programWorkoutTitle(int number) {
    return 'Antrenman $number';
  }

  @override
  String get programPickDay => 'Gün seç';

  @override
  String get programDayHint => 'Bu antrenmanı hangi gün yapacaksın?';

  @override
  String programStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hafta seri',
      zero: 'Henüz yıldız yok',
    );
    return '$_temp0';
  }

  @override
  String get programStarsHint =>
      'Haftanın bütün antrenmanlarını tamamla, yıldız kazan. Bir haftayı kaçırırsan seri sıfırlanır.';

  @override
  String get programCongratsTitle => 'Tebrikler!';

  @override
  String programCongratsBody(int stars) {
    return 'Bu haftanın bütün antrenmanlarını tamamladın ve bir yıldız kazandın. Serin: $stars hafta.';
  }

  @override
  String get programCongratsAction => 'Harika';

  @override
  String get programWeekCalendar => 'Haftalık takvim';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileAnalyses => 'Analiz';

  @override
  String get profileAchievements => 'Başarılar';

  @override
  String get profileFavorites => 'Favori egzersizler';

  @override
  String get profileVerified => 'Doğrulandı';

  @override
  String get profileNotVerified => 'Doğrulanmadı';

  @override
  String get profilePhotoChoose => 'Galeriden fotoğraf seç';

  @override
  String get profilePhotoRemove => 'Fotoğrafı kaldır';

  @override
  String get profilePhotoEdit => 'Profil fotoğrafını değiştir';

  @override
  String get profileSubtitle =>
      'Hesap bilgilerin, istatistiklerin ve başarıların burada.';

  @override
  String get profileAccountSettings => 'Hesap ayarları';

  @override
  String get historySubtitle => 'Tüm analizlerini incele, gelişimini takip et.';

  @override
  String get historyStatTotal => 'Toplam analiz';

  @override
  String get historyStatBest => 'En iyi puan';

  @override
  String get historyStatAverage => 'Ortalama puan';

  @override
  String get settingsSubtitle =>
      'Uygulama tercihlerini ve hesap ayarlarını yönet.';

  @override
  String get settingsAppearanceBody => 'Uygulama temasını seç.';

  @override
  String get settingsLanguageBody => 'Uygulama dilini seç.';

  @override
  String get setsFilmingTipTitle => 'Çekim önerisi';

  @override
  String get achievementUnlocked => 'kazanıldı';

  @override
  String get achievementLocked => 'kilitli';

  @override
  String get achievementFirstTitle => 'İlk adım';

  @override
  String get achievementFirstBody => 'İlk analizini tamamla.';

  @override
  String get achievementTenTitle => 'Kararlı';

  @override
  String achievementTenBody(int count) {
    return '10 analiz tamamla ($count/10).';
  }

  @override
  String get achievementNinetyTitle => 'Kusursuza yakın';

  @override
  String get achievementNinetyBody => 'Bir analizde 90 veya üzeri puan al.';

  @override
  String get achievementCleanTitle => 'Temiz form';

  @override
  String get achievementCleanBody => 'Hiç form hatası olmadan bir set tamamla.';

  @override
  String get achievementBothTitle => 'Çok yönlü';

  @override
  String get achievementBothBody => 'Hem squat hem şınav analiz et.';

  @override
  String get achievementStreakTitle => 'Haftalık seri';

  @override
  String achievementStreakBody(int count) {
    return 'Bir hafta içinde 3 farklı gün analiz yap ($count/3).';
  }

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsAppearance => 'Görünüm';

  @override
  String get settingsThemeSystem => 'Sistem';

  @override
  String get settingsThemeLight => 'Açık';

  @override
  String get settingsThemeDark => 'Koyu';

  @override
  String get settingsLanguage => 'Dil';

  @override
  String get settingsVoice => 'Ses';

  @override
  String get settingsVoiceTitle => 'Sesli yönlendirme';

  @override
  String get settingsVoiceBody =>
      'Kayıt geri sayımını ve analiz sonucunu sesli okur.';

  @override
  String get settingsReminders => 'Bildirimler';

  @override
  String get settingsRemindersTitle => 'Antrenman hatırlatıcısı';

  @override
  String get settingsRemindersBody =>
      'Antrenman günlerinde saat 09:00\'da \"Bugün antrenmanın var\" bildirimi gönderir.';

  @override
  String get settingsRemindersWebBody =>
      'Bildirimler Android ve iOS uygulamasında çalışır; tarayıcılar bildirim zamanlayamaz.';

  @override
  String get reminderChannelName => 'Antrenman hatırlatıcıları';

  @override
  String get reminderChannelDescription =>
      'Antrenman günlerinde sabah gelen hatırlatma';

  @override
  String get reminderTitle => 'Bugün antrenmanın var 💪';

  @override
  String reminderBody(int number, String focus) {
    return 'Antrenman $number: $focus. Hadi başlayalım!';
  }

  @override
  String get settingsAccount => 'Hesap';

  @override
  String get settingsSignOut => 'Çıkış yap';

  @override
  String get settingsSignOutBody => 'Bu cihazda oturumun kapatılacak.';

  @override
  String get settingsSignOutAll => 'Tüm cihazlardan çıkış yap';

  @override
  String get settingsSignOutAllBody =>
      'Hesabının açık olduğu tüm cihazlarda oturum kapatılacak.';

  @override
  String get settingsDeleteTitle => 'Hesabımı sil';

  @override
  String get settingsDeleteBody =>
      'Hesabın, yüklediğin tüm videolar ve analiz sonuçların kalıcı olarak silinecek. Bu işlem geri alınamaz.';

  @override
  String get settingsDeleteAction => 'Kalıcı olarak sil';

  @override
  String get settingsDeleted => 'Hesabın ve tüm verilerin silindi.';

  @override
  String get settingsDeletePasswordPrompt =>
      'Hesabın sana ait olduğunu doğrulamak için şifreni gir.';

  @override
  String settingsDeleteCodePrompt(String email) {
    return 'Hesabın sana ait olduğunu doğrulamak için $email adresine bir kod göndereceğiz.';
  }

  @override
  String get settingsDeleteCodeSent =>
      'Kod e-posta adresine gönderildi. 15 dakika geçerlidir.';

  @override
  String get settingsDeleteUseCode =>
      'Şifremi hatırlamıyorum, e-postama kod gönder';

  @override
  String get settingsDeleteUsePassword => 'Şifremle onayla';

  @override
  String get settingsLegal => 'Yasal';

  @override
  String settingsVersion(String version) {
    return 'AIT sürüm $version';
  }

  @override
  String get legalKvkkTitle => 'KVKK Aydınlatma Metni';

  @override
  String get legalConsentTitle => 'Açık Rıza Metni';

  @override
  String legalLastUpdated(String date) {
    return 'Son güncelleme: $date';
  }

  @override
  String homeGreetingMorning(String name) {
    return 'Günaydın, $name';
  }

  @override
  String homeGreetingEvening(String name) {
    return 'İyi akşamlar, $name';
  }

  @override
  String homeSubtitle(String date) {
    return '$date · Bugün formunu bir adım ileri taşıyalım.';
  }

  @override
  String homeHeroStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bu hafta $count analiz yaptın, harika gidiyorsun!',
      one: 'Bu hafta 1 analiz yaptın, harika gidiyorsun!',
    );
    return '$_temp0';
  }

  @override
  String get menuTitle => 'Menü';

  @override
  String get menuOpen => 'Menüyü aç';

  @override
  String get menuSubtitle => 'Bugün ne yapmak istersin?';

  @override
  String get menuProgressBody => 'Kilo, ölçüler ve VKİ';

  @override
  String get menuHistoryBody => 'Tüm analizlerin';

  @override
  String get menuSettingsBody => 'Tema, dil ve hesap';

  @override
  String get progressMyDetails => 'Bilgilerim';

  @override
  String get detailsTitle => 'Kişisel bilgilerin';

  @override
  String get detailsBody =>
      'Bu bilgiler yalnızca sana özel hesaplamalar için kullanılır ve hesabınla birlikte Türkiye\'deki sunucularımızda saklanır.';

  @override
  String get sexLabel => 'Cinsiyet';

  @override
  String get sexFemale => 'Kadın';

  @override
  String get sexMale => 'Erkek';

  @override
  String get birthYearLabel => 'Doğum yılı';

  @override
  String get bmiPersonalizeTitle => 'Sana özel değerlendirme';

  @override
  String get bmiPersonalizeBody =>
      'Cinsiyetini ve doğum yılını eklersen vücut yağ oranını cinsiyetine göre hesaplayalım.';

  @override
  String get bmiNeedHeight => 'VKİ\'ni hesaplamak için boyunu ekle.';

  @override
  String get bmiNeedWeight => 'VKİ\'ni hesaplamak için güncel kilonu ekle.';

  @override
  String bmiBasedOn(String weight, String height) {
    return 'Güncel kilon ($weight kg) ve boyunla ($height cm) hesaplandı.';
  }

  @override
  String get bmiBodyFat => 'Tahmini vücut yağı';

  @override
  String bmiBodyFatFor(String sex) {
    return '$sex için';
  }

  @override
  String bmiHealthyRange(String min, String max) {
    return 'Boyuna göre sağlıklı kilo: $min–$max kg';
  }

  @override
  String get bmiMethodNote =>
      'VKİ kadın ve erkekte aynı formülle hesaplanır. Vücut yağı ise cinsiyet ve yaşa göre tahmin edilir (Deurenberg formülü); ölçüm değildir.';

  @override
  String get bmiAdultsOnly =>
      'Vücut yağı tahmini 18 yaş ve üzeri için geçerlidir.';

  @override
  String get bodyFatEssential => 'Temel yağ';

  @override
  String get bodyFatAthletic => 'Atletik';

  @override
  String get bodyFatFitness => 'Fit';

  @override
  String get bodyFatAverage => 'Ortalama';

  @override
  String get bodyFatHigh => 'Yüksek';

  @override
  String get detailsSaved => 'Bilgilerin kaydedildi.';

  @override
  String get brandTagline => 'AI Training Intelligence';

  @override
  String homeDayStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count günlük seri',
      one: '1 günlük seri',
    );
    return '$_temp0';
  }

  @override
  String homeWeeklyGoal(int percent) {
    return 'Haftalık hedef: %$percent';
  }

  @override
  String get homeNewAnalysisShort =>
      'Hareketini kaydet, anında form analizi al.';

  @override
  String get homeMoreExercises => 'Diğer';

  @override
  String get homePerformanceScore => 'Performans skoru';

  @override
  String get homeMetricValidReps => 'Geçerli tekrar';

  @override
  String get homeMetricCleanForm => 'Temiz form';

  @override
  String get homeTrend => 'Performans trendi';

  @override
  String get homeCoachTitle => 'AI Koç yorumu';

  @override
  String get homeCoachEmpty =>
      'İlk analizini yap; AI koçun formunu burada yorumlasın.';

  @override
  String homeCoachFirst(String exercise) {
    return 'İlk $exercise analizin hazır. Birkaç analiz daha yap, gelişimini burada yorumlayalım.';
  }

  @override
  String homeCoachUp(String exercise, int diff) {
    return '$exercise skorun önceki ortalamana göre $diff puan yükseldi.';
  }

  @override
  String homeCoachDown(String exercise, int diff) {
    return '$exercise skorun önceki ortalamana göre $diff puan düştü.';
  }

  @override
  String homeCoachSame(String exercise) {
    return '$exercise skorun önceki ortalamanla aynı seviyede.';
  }

  @override
  String homeCoachFocus(String fix) {
    return 'Odak: $fix';
  }

  @override
  String get homeCoachClean => 'Son setinde form hatası yok, böyle devam!';

  @override
  String get homeProgramAll => 'Tüm programa git';

  @override
  String homeExerciseCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count egzersiz',
      one: '1 egzersiz',
    );
    return '$_temp0';
  }

  @override
  String get homeWeekActivity => 'Bu haftaki aktiviten';

  @override
  String homeWeekActivityCount(int count, int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count analiz',
      one: '1 analiz',
    );
    return '$_temp0 · $done/$total antrenman';
  }

  @override
  String homeLatestTitle(String exercise) {
    return 'Son analiz: $exercise';
  }

  @override
  String get navAnalyses => 'Analizler';

  @override
  String get homeTagline => 'Bugün formunu bir adım daha ileri taşıyalım.';

  @override
  String get homePerformanceInfo => 'Analizlerinin ortalama puanı';

  @override
  String get homeMetricTechnique => 'Teknik';

  @override
  String get homeMetricStrength => 'Kuvvet';

  @override
  String get homeMetricEndurance => 'Dayanıklılık';

  @override
  String homeWeekShort(int number) {
    return 'H$number';
  }

  @override
  String homeMinutes(int count) {
    return '~$count dk';
  }

  @override
  String get homeLevelBeginner => 'Başlangıç';

  @override
  String get homeAchievementsTitle => 'Başarımlar';

  @override
  String get programComingSoonTitle => 'Çok yakında';

  @override
  String get programComingSoonBody => 'Bu bölüm ileriki sürümde açılacaktır.';
}
