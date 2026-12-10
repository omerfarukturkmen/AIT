# Google ve Apple ile giriş kurulumu

Kod tarafı hazır: uygulama sağlayıcıdan aldığı kimlik token'ını backend'e
gönderir, backend token'ı sağlayıcının açık anahtarlarıyla doğrular (imza,
yayıncı, hedef kitle, süre) ve AIT oturumu açar. Aynı e-postayla kayıtlı bir
hesap varsa yeni hesap açılmaz, sağlayıcı o hesaba bağlanır.

Aşağıdaki kimlikler girilene kadar butonlar "henüz kullanılamıyor" mesajı
gösterir; hiçbir şey çalışıyormuş gibi görünmez.

Uygulama kimliği: **`com.ait.fitness`** (Android ve iOS).

| Platform | Google | Apple |
| --- | --- | --- |
| iOS | Yerel Google ekranı | Yerel Apple ekranı |
| Android | Yerel Google ekranı | Apple'ın web akışı (Chrome Custom Tab) |
| Web | Google'ın kendi butonu | Apple'ın açılır penceresi |

## 1. Google

1. [Google Cloud Console](https://console.cloud.google.com/) → yeni proje →
   **APIs & Services → OAuth consent screen**: uygulama adı "AIT", destek
   e-postası, gizlilik politikası adresi. Yayın durumunu **In production**
   yapın (test modunda yalnızca eklenen test kullanıcıları girebilir).
2. **Credentials → Create credentials → OAuth client ID** ile üç istemci:
   - **Web application**: bu, *server client ID* olur ve web sürümü de bunu
     kullanır. **Authorized JavaScript origins** alanına web uygulamasının
     adresini ekleyin (ör. `https://app.ornek.com`, yerelde
     `http://localhost` ve `http://localhost:<port>`).
   - **Android**: paket adı `com.ait.fitness` ve imzalama sertifikasının
     SHA-1 parmak izi (`cd android && ./gradlew signingReport`). Debug ve
     release anahtarları için ayrı ayrı ekleyin; Play Store'un uygulama
     imzalama anahtarının SHA-1'ini de ekleyin.
   - **iOS**: bundle ID `com.ait.fitness`.
3. iOS: `ios/Flutter/SocialSignIn.xcconfig` dosyasındaki
   `GOOGLE_REVERSED_CLIENT_ID` değerini iOS istemcisinin **iOS URL scheme**
   değeriyle değiştirin (`com.googleusercontent.apps.…`). `Info.plist` bu
   değeri URL şeması olarak kullanır.
4. Backend: `GOOGLE_CLIENT_IDS=<web istemci kimliği>,<iOS istemci kimliği>`
5. Uygulamayı derlerken:
   ```bash
   flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<web istemci kimliği> \
               --dart-define=GOOGLE_IOS_CLIENT_ID=<iOS istemci kimliği>
   # Web:
   flutter build web --dart-define=GOOGLE_SERVER_CLIENT_ID=<web istemci kimliği>
   ```

Web'de Google girişi yalnızca Google'ın kendi çizdiği butonla yapılabilir;
bu yüzden web'de "Google ile devam et" butonu Google'ın butonudur.

## 2. Apple

Apple Developer Program üyeliği gerekir.

### iOS

1. **Certificates, Identifiers & Profiles → Identifiers** → `com.ait.fitness`
   App ID'sinde **Sign in with Apple** yeteneğini açın ve provisioning
   profile'ı yenileyin.
2. "Sign in with Apple" yetkisi projeye eklendi
   (`ios/Runner/Runner.entitlements`). Xcode'da Runner → **Signing &
   Capabilities** altında göründüğünü kontrol edin.
3. Backend: `APPLE_CLIENT_IDS=com.ait.fitness`
4. Uygulamayı derlerken: `--dart-define=APPLE_SIGN_IN_ENABLED=true`

### Web ve Android

1. **Identifiers → + → Services IDs** ile bir Services ID oluşturun (ör.
   `com.ait.fitness.signin`). Bu kimlik `APPLE_SERVICE_ID` olur.
2. Services ID'de **Sign in with Apple → Configure**:
   - Primary App ID: `com.ait.fitness`
   - **Domains and Subdomains**: web uygulamasının alan adı (ör.
     `app.ornek.com`) ve API alan adı (ör. `api.ornek.com`).
   - **Return URLs**:
     - Web: `https://app.ornek.com/` (web sayfasının kök adresi)
     - Android: `https://api.ornek.com/auth/apple/callback`
3. Backend: `APPLE_CLIENT_IDS=com.ait.fitness,<Services ID>`
   (Android paket adı farklıysa `APPLE_ANDROID_PACKAGE` da verilir.)
4. Uygulamayı derlerken:
   ```bash
   --dart-define=APPLE_SERVICE_ID=<Services ID>
   # İsteğe bağlı; verilmezse web'de sayfanın kök adresi, Android'de
   # <API_BASE_URL>/auth/apple/callback kullanılır:
   --dart-define=APPLE_REDIRECT_URI=<Return URL>
   ```

Android akışı: Apple, girişin sonucunu backend'in `/auth/apple/callback`
adresine gönderir; backend bunu `signinwithapple://callback` ile uygulamaya
geri yönlendirir, uygulama da token'ı `/auth/apple` ile doğrulatır.

**App Store notu:** iOS'ta Google ile giriş sunan bir uygulamanın, Apple
kuralları gereği gizliliği koruyan eşdeğer bir giriş seçeneği de sunması
gerekir; "Apple ile giriş" bunu karşılar.

## 3. Doğrulama

- Backend testleri gerçek doğrulama yolunu sahte anahtarlarla dener:
  `cd backend && pytest tests/test_product_features.py -k "google or apple"`.
- Kimlikleri girdikten sonra gerçek cihazda ve web'de giriş yapıp Profil'de
  e-postanın "Doğrulandı" göründüğünü kontrol edin.
