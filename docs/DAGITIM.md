# Sunucuya dağıtım

`deploy/` klasörü backend'i ve web uygulamasını HTTPS ile yayınlamak için
hazır bir yapı içerir: API (FastAPI), PostgreSQL ve sertifikaları otomatik
alan Caddy.

> **Not:** Bu yapı henüz gerçek bir sunucuda denenmedi. İlk kurulumda her
> adımın sonucunu kontrol edin.

## Gereksinimler

- Docker kurulu bir Linux sunucu (Ubuntu 24.04). Demo için 2 vCPU / 4 GB,
  ~50 kullanıcı için 4 vCPU / 8 GB önerilir; video analizi CPU kullanır.
- Alan adı. Yoksa sunucunun IP'si ile ücretsiz `sslip.io` adresleri
  kullanılabilir (aşağıda).
- E-posta için bir SMTP hesabı (şifre sıfırlama ve doğrulama kodları).
  Gmail'de iki adımlı doğrulamayı açıp bir "uygulama şifresi" almak yeterli.

## 1. Sunucuyu oluşturma (Hetzner örneği)

1. Kendi bilgisayarınızda bir SSH anahtarı oluşturun (bir kez):
   `ssh-keygen -t ed25519` → `~/.ssh/id_ed25519.pub` içeriğini kopyalayın.
2. Hetzner Cloud → **Add Server**: konum Almanya/Finlandiya, imaj
   **Ubuntu 24.04**, tip 2 vCPU / 4 GB, SSH anahtarı olarak kopyaladığınızı
   ekleyin.
3. **Firewall** oluşturup yalnızca 22 (SSH), 80 ve 443 portlarını açın.
4. Sunucunun IP adresini not edin (ör. `203.0.113.10`). Alan adı yoksa
   adresler: `api.203.0.113.10.sslip.io` ve `app.203.0.113.10.sslip.io`.

## 2. Backend'i kurma

```bash
ssh root@203.0.113.10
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
scp -r build/web/* root@203.0.113.10:AIT/deploy/web/

# iOS (Apple Developer hesabı ve Mac/Codemagic gerekir)
flutter build ipa --release --dart-define=API_BASE_URL=https://api.203.0.113.10.sslip.io
```

Web uygulaması `https://app.203.0.113.10.sslip.io` adresinde açılır; bu
adres `.env` içindeki `WEB_ORIGINS` ile aynı olmalıdır.

## İşletim notları

- **Güncelleme:** `git pull` → `docker compose -f deploy/docker-compose.yml
  --env-file deploy/.env up -d --build`. Bekleyen veritabanı değişiklikleri
  açılışta uygulanır. Web için `flutter build web` ve `scp` adımını tekrarlayın.
- **Sunucuyu büyütme:** Hetzner'de sunucuyu kapatıp **Rescale** ile üst pakete
  geçin ("yalnızca CPU ve RAM" seçilirse geri küçültülebilir). Ardından
  `.env` içinde `ANALYSIS_WORKERS` değerini artırıp (2 çekirdek başına ~1)
  `up -d` komutunu çalıştırın.
- **Yedekleme:** `pgdata` biriminde hesaplar ve analiz sonuçları bulunur;
  canlıda her gece `pg_dump` ile sunucu dışına yedekleyin.
- **Dikkat:** `docker compose down -v` birimleri, yani veritabanını ve
  videoları **siler**. Durdurmak için yalnızca `down` kullanın.
- **Ölçekleme:** Analizler API sürecinin içindeki iş parçacıklarında çalışır.
  Birden fazla API kopyası için analizi bir iş kuyruğuna (Celery/RQ) ve hız
  sınırlarını Redis'e taşıyın.
- **Gizli değerler:** `deploy/.env` git'e eklenmez; `AUTH_SECRET_KEY`
  değiştirilirse tüm oturumlar kapanır.
