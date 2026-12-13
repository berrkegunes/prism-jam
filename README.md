# Prism Jam — Mobil Bulmaca Oyunu (Flutter)

Flutter ve Dart ile tamamen özel `CustomPainter` render motoru, kendi seviye üreticisi ve çözücüsü (`solver.dart`) ile geliştirilmiş, yüksek cilalı mobil renk-prizma bulmaca oyunudur.

## Öne Çıkan Özellikler

- **Özel Oyun Motoru & Çözücü (`lib/engine/`):** `board_logic.dart`, prosedürel `level_generator.dart` ve her üretilen bölümün çözülebilirliğini doğrulayan `solver.dart`.
- **Zengin İçerik & Bölümler (`lib/levels/`):** El yapımı seviyeler (`handcrafted_levels.dart`) ve bölüm yolculuğu haritası (`level_journey_screen.dart`).
- **Oyuncu Bağlılık Sistemleri (`lib/core/`):** Günlük lig sıralaması (`daily_league.dart`), giriş serisi ödülleri (`login_streak.dart`, `daily_streak_screen.dart`), avatar/profil sistemi (`player_avatars.dart`, `profile_sheet.dart`) ve çoklu dil desteği (`l10n.dart`).
- **Taktil Arayüz & Ses (`lib/ui/`):** Özel `board_painter.dart`, dokunsal butonlar (`tactile_widgets.dart`), ses efektleri (`sound_service.dart`) ve kalıcı ilerleme kaydı (`progress_store.dart`).
- **Monetizasyon Altyapısı (`lib/monetization/`):** Google Mobile Ads (AdMob) ve Uygulama İçi Satın Alma (`in_app_purchase`) entegrasyonu (güvenlik nedeniyle varsayılan olarak Google test reklam kimlikleriyle yapılandırılmıştır).
- **Testler:** `test/widget_test.dart` birim ve widget testleri.

## Teknoloji Yığını

- **Framework:** Flutter / Dart 3
- **Paketler:** `shared_preferences`, `audioplayers`, `google_mobile_ads`, `in_app_purchase`

## Kurulum ve Çalıştırma

```bash
flutter pub get
flutter test
flutter run
```

> **Not:** Yayın (release) derlemeleri için `android/key.properties`, keystore dosyası ve canlı AdMob kimlikleri güvenlik nedeniyle repoya dahil edilmemiştir; `--dart-define` parametreleriyle enjekte edilebilir.
