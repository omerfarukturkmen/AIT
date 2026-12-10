# Sunucuya dağıtım

`deploy/` klasörü backend'i ve web uygulamasını HTTPS ile yayınlamak için
hazır bir yapı içerir: API (FastAPI), PostgreSQL ve sertifikaları otomatik
alan Caddy.

Canlı ortam: **TREAS** (Dokunmatik Ekran Teknolojileri Bilişim İnşaat Tic.
Ltd. Şti.) İstanbul veri merkezinde bir sanal sunucu (TR-9950X-32GB: 8
çekirdek, 32 GB RAM, 200 GB NVMe, Ubuntu 24.04). `app.aitcoach.com` ve
`api.aitcoach.com` bu sunucuya bakar. Alan adının DNS kayıtları
İsimtescil panelindedir.

## Gereksinimler

- Docker kurulu bir Linux sunucu (Ubuntu 24.04 LTS). En az 4 vCPU / 8 GB;
  video analizi CPU kullanır (bir analiz ≈ 1 çekirdek, ≈ 220 MB RAM).
- Alan adı. Yoksa sunucunun IP'si ile ücretsiz `sslip.io` adresleri
  kullanılabilir (aşağıda).
- E-posta için bir SMTP hesabı (şifre sıfırlama ve doğrulama kodları).
  Gmail'de iki adımlı doğrulamayı açıp bir "uygulama şifresi" almak yeterli.

## 1. Sunucuyu oluşturma (TREAS)

Kullanıcılar yalnızca Türkiye'de olduğu için sunucu Türkiye'dedir. Böylece
hesap bilgileri, videolar ve analiz sonuçları yurt dışına aktarılmaz (KVKK
m.9). Yalnızca e-postalar Resend (ABD) üzerinden gider.

1. Kendi bilgisayarınızda bir SSH anahtarı oluşturun (bir kez):
   `ssh-keygen -t ed25519`.
2. TREAS panelinden bir bulut sunucu sipariş edin: şablon **Ubuntu Server
   24.04** (LTS; 24.10 / 25.04 gibi kısa ömürlü sürümleri seçmeyin). Pakette
   bir genel IPv4 adresi vardır, ek IP gerekmez.
3. Panelde "Bağlantı detayları"ndaki IP ve SSH portunu not edin. TREAS
   SSH'yi 22 değil **özel bir portta** açar (canlı sunucuda 2062).
4. Anahtarınızı sunucuya ekleyin (root şifresini bir kez sorar; Git Bash'te
   şifreyi Ctrl+V ile değil sağ tık → Paste ile yapıştırın):
   `ssh-copy-id -p 2062 root@<IP>`
5. Sunucuda güvenlik duvarını açın ve şifreyle girişi kapatın:

```bash
ssh -p 2062 root@<IP>
apt-get update && apt-get -y upgrade
apt-get -y install ufw git
ufw allow 2062/tcp && ufw allow 80/tcp && ufw allow 443/tcp && ufw allow 443/udp
ufw --force enable
printf "PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
"   > /etc/ssh/sshd_config.d/00-hardening.conf
sshd -t && systemctl reload ssh
timedatectl set-timezone Europe/Istanbul
```

> Şifreyle girişi kapatmadan önce anahtarla girebildiğinizi doğrulayın.
> Anahtarınız kaybolursa TREAS panelindeki konsoldan girebilirsiniz.

6. İsimtescil DNS panelinde `app` ve `api` A kayıtlarını sunucunun IP'sine
   yönlendirin. Alan adı yoksa sslip.io adresleri kullanılabilir:
   `api.<IP>.sslip.io` ve `app.<IP>.sslip.io`.

## 2. Backend'i kurma

```bash
ssh -p 2062 root@203.0.113.10
curl -fsSL https://get.docker.com | sh
git clone <repo-adresi> AIT && cd AIT
cp deploy/.env.example deploy/.env
python3 -c "import secrets; print(secrets.token_urlsafe(48))"   # AUTH_SECRET_KEY
python3 -c "import secrets; print(secrets.token_urlsafe(24))"   # POSTGRES_PASSWORD
nano deploy/.env                                                # değerleri doldurun
mkdir -p deploy/web
docker compose -f deploy/docker-compose.yml --env-file deploy/.env up -d --build
```

İlk derleme birkaç dakika sürer. Kontrol:

```bash
curl https://api.203.0.113.10.sslip.io/    # {"message": "Backend çalışıyor"}
docker compose -f deploy/docker-compose.yml logs -f api   # hata varsa burada
```

Veritabanı şeması ilk açılışta Alembic ile otomatik oluşturulur. Videolar
`uploads` biriminde tutulur ve `VIDEO_RETENTION_DAYS` (varsayılan 30) gün
sonra silinir.

## 3. Uygulamaları canlı API'ye bağlama

Kendi bilgisayarınızda, proje kökünde:

```bash
# Android APK (dosya: build/app/outputs/flutter-apk/app-release.apk)
flutter build apk --release --dart-define=API_BASE_URL=https://api.203.0.113.10.sslip.io

# Web (iPhone'da Safari → Paylaş → Ana Ekrana Ekle ile de kullanılabilir)
flutter build web --release --dart-define=API_BASE_URL=https://api.203.0.113.10.sslip.io
scp -P 2062 -r build/web/* root@203.0.113.10:AIT/deploy/web/

# iOS (Apple Developer hesabı ve Mac/Codemagic gerekir)
flutter build ipa --release --dart-define=API_BASE_URL=https://api.203.0.113.10.sslip.io
```

Web uygulaması `https://app.203.0.113.10.sslip.io` adresinde açılır; bu
adres `.env` içindeki `WEB_ORIGINS` ile aynı olmalıdır.

## İşletim notları

- **Güncelleme:** `git pull` → `docker compose -f deploy/docker-compose.yml
  --env-file deploy/.env up -d --build`. Bekleyen veritabanı değişiklikleri
  açılışta uygulanır. Web için `flutter build web` ve `scp` adımını tekrarlayın.
- **Analiz kapasitesi:** `.env` içindeki `ANALYSIS_WORKERS` aynı anda kaç
  analiz yapılacağını belirler (çekirdek başına en fazla ~1; canlıda 8
  çekirdek için 4). Değiştirdikten sonra `up -d` komutunu çalıştırın.
  Daha fazlası için TREAS panelinden daha büyük bir pakete geçin.
- **Yedekleme:** `pgdata` biriminde hesaplar ve analiz sonuçları bulunur.
  Elle yedek: `docker exec deploy-db-1 pg_dump -U ait -Fc ait > ait.dump`.
  Canlıda bunu her gece çalıştırıp yedeği sunucu dışına da kopyalayın.
- **Dikkat:** `docker compose down -v` birimleri, yani veritabanını ve
  videoları **siler**. Durdurmak için yalnızca `down` kullanın.
- **Sunucu taşıma:** Yeni sunucuyu kurup `.env` dosyasını kopyalayın.
  Eski sunucuda `stop api` yapın, ardından veritabanını
  (`pg_dump -Fc` → `pg_restore --clean --if-exists --no-owner`) ve `uploads`
  birimini (`tar`) aktarın. DNS'i değiştirmeden önce eski sunucunun
  Caddyfile'ında `reverse_proxy` hedefini yeni sunucunun sslip adresine
  çevirin; böylece DNS yayılırken gelen istekler de yeni veritabanına gider.
- **Ölçekleme:** Analizler API sürecinin içindeki iş parçacıklarında çalışır.
  Birden fazla API kopyası için analizi bir iş kuyruğuna (Celery/RQ) ve hız
  sınırlarını Redis'e taşıyın.
- **Gizli değerler:** `deploy/.env` git'e eklenmez; `AUTH_SECRET_KEY`
  değiştirilirse tüm oturumlar kapanır ve her hesap kayıtlı cihazında da
  yeniden e-posta koduyla giriş yapmak zorunda kalır (cihaz kimlikleri bu
  anahtarla özetlenir).
- **Tek cihaz kuralı (destek):** Her hesap tek bir kayıtlı cihaza bağlıdır;
  yeni cihaza geçiş e-posta koduyla olur ve 30 günde `MAX_DEVICE_CHANGES`
  (varsayılan 2) kez yapılabilir. Telefonu bozulup hakkı dolan bir kullanıcı
  için, kimliğini doğruladıktan sonra:
  ```bash
  docker exec -i deploy-db-1 psql -U ait ait <<'SQL'
  UPDATE users SET device_hash = NULL WHERE username = 'kullanici@ornek.com';
  DELETE FROM device_changes WHERE user_id =
    (SELECT id FROM users WHERE username = 'kullanici@ornek.com');
  SQL
  ```
  Bir sonraki girişi yaptığı cihaz kayıtlı cihazı olur.
- **Ücretsiz kullanım (günlük video hakkı):** Ücretli üyeliği olmayan
  kullanıcılar günde `FREE_DAILY_VIDEOS` (varsayılan 2) video yükleyebilir;
  gün Türkiye saatiyle gece yarısı yenilenir, analizi başarısız olan video
  hakkı geri verir. Ödeme sistemi gelene kadar bir kullanıcıya elle ücretli
  üyelik tanımlamak için (bitiş tarihi UTC):
  ```bash
  docker exec -i deploy-db-1 psql -U ait ait <<'SQL'
  UPDATE users SET premium_until = now() + interval '30 days'
  WHERE username = 'kullanici@ornek.com';
  SQL
  ```
  Kaldırmak için `premium_until = NULL`.
