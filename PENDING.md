## Crash/ANR monitoring eksikliği (2026-11-20 audit)

- **Durum**: `mobile/pubspec.yaml` içinde `sentry_flutter` **yok**, `firebase_crashlytics` **yok**. `lib/main.dart` içinde hiçbir crash reporter init çağrısı yok.
- **Risk**: Play Vitals düşük user sayılarında boş dönüyor (Google threshold); production crash/ANR sinyalini tamamen kaybediyoruz. Flutter engine Dart uncaught exception'ları veya platform channel crash'leri hiç görülmüyor.
- **Yapılacak**: [bir sonraki build'den önce — vc34+]
  - `pubspec.yaml` → `sentry_flutter: ^8.x` ekle
  - `lib/main.dart` → `main()` içinde:
    ```dart
    await SentryFlutter.init(
      (o) {
        o.dsn = const String.fromEnvironment('SENTRY_DSN');
        o.environment = kReleaseMode ? 'production' : 'dev';
        o.tracesSampleRate = 0.1;
        o.anrEnabled = true; // Android ANR default true, explicit yine de
      },
      appRunner: () => runApp(const MyApp()),
    );
    ```
  - `--dart-define=SENTRY_DSN=...` ile build (Codemagic env)
- **DSN**: Sentry dashboard → ickmk org → yeni project `pixreveal-mobile` (platform=dart-flutter) aç, DSN al, Codemagic'e `SENTRY_DSN` olarak ekle
- **Doğrulama**: Build sonrası ilk cihaz launch'tan 5 dk içinde `app:launch` breadcrumb Sentry'de görünmeli

---

## ~~Paywall artwork'ta "Custom Images" bakiyesi + metin koda taşıma~~ ✅ KAPATILDI (2026-12-02)

- **Çözüm**: Artwork'e dokunmadan Flutter overlay yoluyla kapatıldı — `paywall_screen.dart` `_buildOverlays` içine `_benefitsX/Y/W/H` (`6/24/88/26`) ile dark `DecoratedBox` + 4 benefit `Row` (`Icons.check_circle` cyan + `GoogleFonts.rajdhani` beyaz) eklendi.
- **Bullets (TR + EN)**: `Sınırsız Can / Tüm Tema Paketleri / Reklamsız / Tüm Power-up'lar` — `_subscribe()` success snackbar'ındaki vaatle birebir.
- **Commit**: `b47e3ed` — `fix(paywall): replace baked-in 'Custom Images' bullet with Flutter l10n overlay`.
- **Doğrulama**: Android emulator-5554 1290x2796 smoke, EN + TR paywall screenshot'ı (`rz_pw_tr2.png`, `en_69/06_paywall.png`) — Custom Images YOK, 4 doğru bullet var.
- **Artwork'e dokunulmadı**: Bir sonraki redesign tamamen Flutter'da kalır; WebP bullet layer'ı artık dark cover ile tamamen kapatılıyor, altında ne olduğu önemsiz.

---

# PixReveal / Reveal Zone — Durum

## ✅ UYGULANDI
### 2026-11-20 (önceki tur)
- Play metinleri TR + EN: title / shortDesc / fullDesc güncel
  - Play title TR: `PixReveal: Alan Kapma Arcade` / EN: `Reveal Zone: Area Capture Dash`
  - Rakip markalar (qix / volfied / jezzball / xonix) tüm Play metinlerinden kaldırıldı
  - "Hundreds of levels" → **72 bölüm, 6 tema**
  - Power-up list → gerçek: **Freeze, Speed Boost, Shield**
  - "Weekly plan" + "3-day trial" iddiası kaldırıldı — Monthly + Yearly
- Mobile code (`de25d61`): `GameCategory.ownImage` enum + categories_screen + l10n temizliği
- Pubspec: `1.0.4+32` → `1.0.5+33`

### 2026-11-21 (önceki tur)
- **Android vc33 production %100 rollout — Play `status=completed`**
- Smoke doğrulandı: ANR yok, categories ekranında 6 kategori (Own Image YOK), Flame game engine canlı, WebP render temiz
- Smoke screenshotları: `projeler-claude/_shared/aso/aso_current/smoke/pixreveal_smoke/` (10 PNG, 21KB–2.4MB)

### 2026-12-02 (bu tur) — iOS + Android birlikte paylaştı
- **iOS 1.0.5 (build 26) → WAITING_FOR_REVIEW** (submission `7cbb4519-830c-44ab-9210-413e87cd3ef8`, 2026-12-02T16:24Z). ASC version `aa153be0`, release type `AFTER_APPROVAL`. iOS 1.0 REJECTED submission'ı `881b8776` canceled.
  - Codemagic yaml: `xcode: 26.6` pin, `COCOAPODS_SKIP_REPO_UPDATE=true`, `pod install` repo-update'siz, build number floor 26. 3 deneme (CDN + bn 25 collision) sonra `6b103df4ea8299c683822b54` SUCCESS.
  - Metadata TR + EN `IOS_1_0_1_PREP.md § 1`'deki içerikle PATCH edildi. Kategori GAMES / GAMES_PUZZLE / GAMES_CASUAL; secondary ENTERTAINMENT silindi. Review notes `IOS_1_0_1_PREP.md § 3` + "Your Own Image REMOVED" açıklaması.
  - Screenshot'lar: 32 eski (Own Image içerenler) silindi, 24 yeni upload (6 sahne × 2 dil × iPhone 6.9" 1290x2796 + iPad 13" 2048x2732 pillar-boxed). Android emulator 1290x2796'da yakalandı, Pillow resize + pillar-box.
- **Android vc34 → Play production submitted** (1.0.5+34, `status=completed` %100 rollout, EN + TR release notes). Bu tur paywall fix ve "Own Photo" çıkarması Android'e de taşındı.
- **Paywall "Custom Images" vaadi** ✅ yukarıda detay.
- **Not**: `IOS_1_0_1_PREP.md` artık tamamlandı — gelecek referans için arşiv olarak duruyor, aktif plan değil.

## Build bekliyor (2026-12-25)
- `069c927`: Beach/Fitness kapısı + kilitli bölüm bildirimi. OTA yok, native build gerekir.

## Build bekliyor (2026-12-26): uygulama içi gizlilik bağlantısı
- `mobile/lib/screens/settings_screen.dart:166` → `https://cytbilisim.com/revealzone/privacy` yerine `https://pixreveal.app/privacy` (Play Console'daki adresle aynı). Eski adres 404 veriyordu; 2026-12-26'da orada da aynı metin yayınlandı, acil değil. OTA yok, native build gerekir.
