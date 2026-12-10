# App Store'a yükleme (iOS)

Hesap: bireysel Apple Developer Program üyeliği (Ömer Faruk Türkmen).
Uygulama kimliği: **`com.ait.fitness`**. Yalnızca iPhone (iPad desteği kapalı).

## Her sürümde

1. `pubspec.yaml` içindeki `version:` değerini artırın. Örnek: `1.0.0+1` →
   `1.0.1+2`. `+` sonrasındaki derleme numarası her yüklemede büyümeli;
   App Store Connect aynı numarayı ikinci kez kabul etmez.
2. Mac'te (Xcode 26 veya üstü gerekir, `xcodebuild -version`):
   ```bash
   flutter clean
   flutter pub get
   flutter build ipa --release
   ```
   Release derlemeleri `https://api.aitcoach.com` adresine bağlanır
   (`lib/core/api_config.dart`). Başka bir sunucu için
   `--dart-define=API_BASE_URL=...` ekleyin.
3. `build/ios/ipa/*.ipa` dosyasını **Transporter** uygulamasıyla yükleyin
   (ya da Xcode → Window → Organizer → Distribute App).
4. App Store Connect'te derleme işlenince (birkaç dakika–yarım saat)
   TestFlight'tan gerçek iPhone'da deneyin: kamera kaydı, galeriden video,
   analiz, bildirimler, çıkış, hesap silme.
5. Sürüm sayfasında derlemeyi seçip incelemeye gönderin.

## İlk sürümden önce

- **Veri sorumlusu bilgileri:** `lib/core/legal_info.dart` içindeki yer
  tutucular doldurulmadan yayın yapılmamalı.
- **Gizlilik politikası adresi:** App Store Connect herkese açık bir adres
  ister. Web uygulamasında şu an böyle bir sayfa yok.
- **İnceleme hesabı:** İnceleyici için e-postası doğrulanmış, içinde birkaç
  analiz olan bir test hesabı; şifresi "App Review Information" bölümüne
  yazılır. İnceleyici hesabı silebilir, yedek hesap hazır tutun.
- **Sunucu:** İnceleme süresince `api.aitcoach.com` çalışır olmalı.
- **AB tüccar beyanı:** App Store Connect → Business → Compliance.

## Google ve Apple ile giriş

Kimlikleri girilmemiş sağlayıcıların butonları gösterilmez
(`SocialSignIn.offered`). iOS'ta Google butonu yalnızca Apple ile giriş de
açıksa görünür (App Store Review Guideline 4.8). Kurulum için
`docs/SOSYAL_GIRIS_KURULUMU.md`. Apple ile giriş açılırsa hesap silinirken
Apple token'larının da iptal edilmesi gerekir (Guideline 5.1.1(v)); backend
bunu henüz yapmıyor.

## Bilinen ayarlar

- `ios/Runner/Info.plist`: `ITSAppUsesNonExemptEncryption = false`
  (uygulama yalnızca standart HTTPS kullanır), kamera/mikrofon/galeri izin
  metinleri.
- `ios/Runner.xcodeproj`: `TARGETED_DEVICE_FAMILY = 1` (yalnızca iPhone).
  iPad'i açmak 13 inç iPad ekran görüntüleri ve iPad'de test gerektirir.
