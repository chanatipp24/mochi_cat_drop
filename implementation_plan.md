# แผนพัฒนาเกม Mochi Cat Drop (ตั้งแต่ 0 จน Go Live)

## Goal Description

พัฒนาเกมมือถือแนว **Merge Physics (Suika-style)** ชื่อ **Mochi Cat Drop** สำหรับเผยแพร่บน **Google Play Store (Android)** และ **Apple App Store (iOS)** จากโค้ดเบสเดียว โดยใช้ **Flutter + Flame (`flame_forge2d`)** เพื่อเป้าหมาย:

1. **เล่นง่าย ติดลมบน เล่นได้เรื่อยๆ (Endless Time-Killer):** หย่อนน้องแมวโมจิกลมลงกล่อง รวมร่างครบ 11 ขั้น พร้อมระบบ **Chain Combo**, **Fever Bar**, ไอเทมตัวช่วย 3 อย่าง (**Shake / Remove / Upgrade**) และ **สมุดสะสมแมว (Cat Book)**
2. **สร้างรายได้จาก Ads อย่างยั่งยืน (User-Friendly Monetization):** เน้น **Rewarded Ads** เป็นรายได้หลัก (~70%) ควบคู่ **Banner** (วางห่างปุ่มกด), **Interstitial** (คุม Cooldown ไม่ให้รบกวน) และ **No-Ads IAP** (ซื้อลบโฆษณาบังคับ)
3. **ผ่านมาตรฐาน Store ปี 2026 ครบถ้วน:** รองรับ Android API 36, 16KB Memory Page Size, Google UMP Consent (GDPR), iOS App Tracking Transparency (ATT) และเงื่อนไข Closed Testing

![Mochi Cat Drop Visual Target](./docs/mochi_cat_drop_mockup.jpg)

---

## User Review Required

> [!IMPORTANT]
> **ผลการตรวจสอบเครื่อง Mac ปัจจุบัน (Apple Silicon `arm64`, macOS 27.2.1):**
> - มีพร้อมแล้ว: `Homebrew`, `Android Studio`, `Android SDK` (ปัจจุบันมี `android-34`), `CocoaPods`, `Node.js`
> - สิ่งที่ต้องติดตั้งเพิ่มเติมในเฟส 0:
>   1. **Flutter SDK (Stable)** — ติดตั้งผ่าน Homebrew หรือ Official Zip (ใช้เวลา ~3–5 นาที)
>   2. **Android SDK Platform 36 (Android 16) + NDK r28+** — จำเป็นตามกฎ Google Play Store ปี 2026 (บังคับ `targetSdk = 36` และรองรับ 16KB Memory Page Size)
>   3. **Java Runtime:** ใช้ JBR ที่มากับ Android Studio หรือติดตั้ง `openjdk@17`
>   4. **Xcode (เฉพาะตอนจะ Build/ส่งขึ้น Apple App Store):** ปัจจุบันในเครื่องยังไม่มี `Xcode.app` — เราสามารถพัฒนาและทดสอบ **Android (Play Store) ให้เสร็จก่อน** แล้วค่อยติดตั้ง Xcode (~12GB) เพื่อ Build ขึ้น iOS ได้โดยไม่ต้องแก้โค้ดเกมหลัก

> [!WARNING]
> **ข้อกำหนดสำคัญด้านเวลาของ Google Play & App Store (วางแผนล่วงหน้า):**
> - **Google Play Personal Account:** บัญชีบุคคลทั่วไปที่สร้างหลัง พ.ย. 2023 ต้องผ่าน **Closed Testing** โดยมี **ผู้ทดสอบอย่างน้อย 12 คน กด Opt-in และทดสอบต่อเนื่อง 14 วัน** ก่อนจึงจะกดขอสิทธิ์เปิด Production (Go Live) ได้
> - **ค่าใช้จ่ายบัญชี Store (จ่ายตรงกับ Google/Apple):** Google Play Console $25 (จ่ายครั้งเดียว), Apple Developer Program $99/ปี, Google AdMob ฟรี
> - **ระหว่างพัฒนา (เฟส 0–4):** ใช้ **AdMob Test ID** ฟรีทั้งหมด ยังไม่จำเป็นต้องมีบัญชี Store ก็พัฒนาและทดสอบระบบโฆษณาได้ 100%

---

## Confirmed Decisions

- **ชื่อแอป (App Name):** `Mochi Cat Drop`
- **Package ID / Bundle ID:** `com.kenstudio.mochicatsdrop`
- **ลำดับการปล่อย Store:** รองรับโค้ดทั้ง Android + iOS ตั้งแต่แรก โดยโฟกัส Build & ทดสอบบน Android (Play Store Closed Testing) ให้จบก่อน แล้วค่อยติดตั้ง Xcode เพื่อส่ง iOS (App Store) ตามทีหลัง
- **ขอบเขต v1.0:** รวม AdMob ครบ 3 แบบ (Banner / Interstitial / Rewarded) + No-Ads IAP + สมุดสะสมแมว (Cat Book) โดยยกสกินกล่องหลายธีมและ Leaderboard ออนไลน์ไป v1.1

---

## Architecture & Game Flow

```mermaid
flowchart TD
    Launch["App Launch & Splash"] --> Consent["Privacy Consent (UMP GDPR / iOS ATT)"]
    Consent --> InitAds["Initialize AdMob SDK & IAP"]
    InitAds --> Home["Home Screen (Play / Cat Book / No-Ads / Settings)"]
    Home --> Game["Gameplay Screen (Flame + Forge2D)"]

    subgraph CoreLoop ["Core Gameplay Loop (60fps)"]
        Game --> Aim["Drag to Aim & Drop Cat"]
        Aim --> Physics["Forge2D Collision & Physics"]
        Physics --> MergeCheck{"Same Tier Collide?"}
        MergeCheck -- Yes --> Merge["Spawn Tier+1 + Combo VFX + Fever + Score"]
        Merge --> BookUnlock["Unlock in Cat Book (SharedPrefs)"]
        MergeCheck -- No --> DangerCheck{"Above Red Line > 2.5s?"}
        DangerCheck -- No --> Aim
        DangerCheck -- Yes --> GameOverCheck{"Revive Used?"}
    end

    Game --> PowerUps["Power-Ups: Shake / Remove / Upgrade"]
    PowerUps -->|"Free quota = 0"| RewardAd["Watch Rewarded Ad"]
    RewardAd -->|"Reward Granted"| ApplyPower["Execute Power-Up"]

    GameOverCheck -- No --> ReviveModal["Revive Prompt (Watch Rewarded Ad)"]
    ReviveModal -- Watch --> ClearTop["Clear Top 30% Cats & Resume"]
    ReviveModal -- Skip --> Summary["Game Over Summary (Score / Best / x2 Coins Ad)"]
    GameOverCheck -- Yes --> Summary
    Summary -->|"Play Again (Cooldown >= 150s & Session >= 3)"| InterAd["Interstitial Ad (Skipped if No-Ads)"]
    InterAd --> Game
    Summary -->|"No Cooldown / No-Ads"| Game
```

### ตารางวิวัฒนาการน้องแมวโมจิ 11 ขั้น (Game Balance Design)

| Tier | ชื่อน้องแมว (ธีมโมจิ) | รัศมี (World Unit) | แต้มรวมร่าง | โอกาสสุ่มตอนหย่อน |
| :---: | :--- | :---: | :---: | :---: |
| 1 | **White Bean** (ลูกแมวขาวจิ๋ว) | `0.42` | 2 | 30% |
| 2 | **Gray Mochi** (แมวเทาตาปรือ) | `0.55` | 4 | 26% |
| 3 | **Sakura Tabby** (แมวลายชมพู) | `0.70` | 8 | 22% |
| 4 | **Tangerine** (แมวส้มอ้วน) | `0.86` | 16 | 14% |
| 5 | **Calico** (แมวสามสี) | `1.05` | 32 | 8% |
| 6 | **Siamese** (แมววิเชียรมาศ) | `1.26` | 64 | *(รวมร่างเท่านั้น)* |
| 7 | **Tuxedo** (แมวทักซิโด้) | `1.50` | 128 | *(รวมร่างเท่านั้น)* |
| 8 | **Matcha Cream** (แมวมัทฉะ) | `1.76` | 256 | *(รวมร่างเท่านั้น)* |
| 9 | **Ragdoll Fluff** (แมวขนฟูแร็กดอลล์) | `2.05` | 512 | *(รวมร่างเท่านั้น)* |
| 10 | **Golden Taiyaki** (แมวทองอุ้มปลา) | `2.38` | 1,024 | *(รวมร่างเท่านั้น)* |
| 11 | **Royal Mochi King** (ราชันย์แมวมงกุฎ) | `2.75` | 2,048 | *(ขั้นสูงสุด! ถ้าชนกัน 2 ตัว = แตกเป็นโบนัส +5,000)* |

---

## Proposed Changes

โครงสร้างโปรเจกต์ทั้งหมดจะถูกสร้างภายใน `/Users/chanatiph/Ken/Games/mochi_cat_drop` แบ่งเป็นโมดูลชัดเจนเพื่อให้ดูแลและขยายต่อในอนาคตได้ง่าย:

---

### Phase 0: Environment & Project Bootstrap

#### [NEW] `pubspec.yaml`
กำหนด Dependencies เวอร์ชันเสถียรล่าสุดที่ผ่านการทดสอบร่วมกัน:
```yaml
dependencies:
  flutter:
    sdk: flutter
  flame: ^1.38.2
  flame_forge2d: ^0.20.0
  flame_audio: ^2.11.0
  google_mobile_ads: ^9.2.0
  in_app_purchase: ^3.2.0
  shared_preferences: ^2.3.5
  app_tracking_transparency: ^2.0.6
  url_launcher: ^6.3.1
```

#### [NEW] `lib/main.dart` & `lib/app.dart`
- ล็อกหน้าจอแนวตั้ง (`DeviceOrientation.portraitUp`)
- กำหนด Theme พาสเทลคาเฟ่ญี่ปุ่น (Cream / Sakura Peach / Warm Wood Brown) + ฟอนต์มนอ่านง่าย (เช่น `Fredoka` / `Nunito`)

---

### Phase 1: Core Physics & Gameplay Engine (`lib/game/`)

#### [NEW] `lib/game/config/cat_tiers.dart`
- นิยามข้อมูลแมวทั้ง 11 ขั้น (id, ชื่อ, รัศมี, คะแนน, สี, พาธสไปรต์, น้ำหนักการสุ่ม) และค่าคงที่ฟิสิกส์ (แรงโน้มถ่วง, restitution, friction, ความสูงเส้นแดง)

#### [NEW] `lib/game/mochi_cat_game.dart`
- คลาสหลัก `Forge2DGame` คุมกล้อง Responsive ให้อัตราส่วนกล่องพอดีทุกขนาดจอ (iPhone SE, 16 Pro Max, Android 20:9, แท็บเล็ต)
- จัดการ Input (แตะ/ลากเพื่อเลื่อนจุดเล็ง + ปล่อยเพื่อหย่อน + Cooldown 0.5 วินาทีป้องกันการสแปม)
- จัดการ **Merge Queue** (รวมร่างนอก step callback ของ Box2D เพื่อป้องกัน crash จากการลบ Body ระหว่าง physics tick)

#### [NEW] `lib/game/components/cat_body.dart`
- `BodyComponent` วงกลมของแมวแต่ละตัว พร้อม `ContactCallbacks` ตรวจจับการชนของ Tier เดียวกัน
- ป้องกัน **Double-Merge Bug** ด้วย flag `isMerging`
- แอนิเมชัน **Squash & Stretch** ตอนตกกระทบและตอนเกิดใหม่จากการรวมร่าง

#### [NEW] `lib/game/components/box_container.dart`
- ผนังกล่อง 3 ด้าน (ซ้าย/ขวา/พื้น) เป็น `StaticBody` + กราฟิกกล่องไม้กระจกมน + เส้นประแดงด้านบนพร้อมตัวจับเวลา 2.5 วินาที (แสดงสัญญาณเตือนกระพริบก่อน Game Over)

#### [NEW] `lib/game/state/game_controller.dart`
- `ChangeNotifier` เชื่อมระหว่าง Flame Engine กับ Flutter HUD: คะแนน, สถิติสูงสุด, หลอด Fever, Chain Combo window (1.8 วินาที), โควตาไอเทมฟรี/โฆษณา, สถานะ Revive, และตัวนับจำนวนรอบ

---

### Phase 2: Kawaii Visuals, Sprites, VFX & Audio

#### [NEW] `assets/images/cats/cat_01.png` ... `cat_11.png`
- สร้างชุดภาพน้องแมวโมจิทั้ง 11 ขั้น (พื้นหลังโปร่งใส, ขอบคมชัด, อารมณ์น่ารักแตกต่างกันในแต่ละขั้น) โดยใช้แนวศิลปะเดียวกับภาพ Mockup

#### [NEW] `lib/game/components/merge_vfx.dart`
- Particle burst ดาวพาสเทล + ข้อความลอย `+120 COMBO x3!` + แสงแฟลช Fever ตอนหลอดเต็ม

#### [NEW] `lib/services/audio_service.dart` & `assets/audio/`
- เสียงเอฟเฟกต์ (Drop thud, Merge pop ไล่ระดับ Pitch ตาม Combo, Fever fanfare, Button click, Game over) + เพลง BGM แนว Lo-fi คาเฟ่ พร้อมปุ่มเปิด/ปิดแยก SFX และ BGM

---

### Phase 3: UI Overlays, Power-Ups & Cat Book (`lib/ui/`)

#### [NEW] `lib/ui/screens/game_screen.dart`
- ประกอบ `GameWidget` คู่กับ HUD ด้านบน (`SCORE`, `BEST`, `FEVER`, แถบวิวัฒนาการ, `NEXT`, Settings) และแถบปุ่มไอเทมด้านล่าง (**Shake**, **Remove**, **Upgrade**) + พื้นที่ **Ad Banner** ที่เว้นระยะปลอดภัย

#### [NEW] `lib/ui/overlays/remove_upgrade_mode.dart`
- โหมดเลือกเป้าหมายเมื่อกด **Remove** (อุ้มแมว 1 ตัวออก) หรือ **Upgrade** (เสกแมว 1 ตัวขึ้นขั้นถัดไป) พร้อมปุ่มยกเลิก

#### [NEW] `lib/ui/screens/cat_book_screen.dart`
- สมุดสะสมน้องแมวทั้ง 11 ตัว แสดงภาพเงาสำหรับตัวที่ยังไม่เคยรวมร่างถึง และปลดล็อกพร้อมคำบรรยายน่ารักเมื่อทำสำเร็จ

#### [NEW] `lib/ui/dialogs/revive_dialog.dart` & `game_over_dialog.dart`
- ป๊อปอัปชุบชีวิต (ดู Rewarded Ad เพื่อเคลียร์แมวแถวบนสุด 30% ออก 1 ครั้งต่อรอบ) และหน้าสรุปคะแนนพร้อมปุ่มเล่นใหม่

#### [NEW] `lib/services/storage_service.dart`
- บันทึกสถิติสูงสุด, แมวที่ปลดล็อกแล้ว, สถานะซื้อ `No-Ads`, การตั้งค่าเสียง และจำนวนเกมที่เล่นด้วย `SharedPreferences`

---

### Phase 4: Monetization, Privacy Consent & IAP (`lib/services/`)

#### [NEW] `lib/services/ad_service.dart`
- จัดการ **Google AdMob** ทั้งหมดแบบรวมศูนย์พร้อมระบบ **Preload + Auto-Retry** และสลับระหว่าง Test Ad Unit ID (Debug) กับ Production Ad Unit ID (Release via `--dart-define`) อัตโนมัติ:
  - **Adaptive Banner:** ขนาดพอดีหน้าจอ วางล่างสุดแยกขาดจากปุ่มเกม
  - **Rewarded Ad:** สำหรับ Power-Ups (Shake / Remove / Upgrade), Revive, และโบนัสเหรียญ
  - **Interstitial Ad:** บังคับเงื่อนไข **ไม่แสดงใน 2 เกมแรก + Cooldown ขั้นต่ำ 150 วินาที** และปิดทันทีหากซื้อ No-Ads
- จัดการ **Google UMP Consent SDK** (GDPR สำหรับผู้ใช้โซนยุโรป) และเรียก **iOS ATT Prompt** ก่อนโหลดโฆษณา

#### [NEW] `lib/services/iap_service.dart`
- จัดการ Non-consumable IAP `remove_ads` (ปิด Banner + Interstitial ถาวร) พร้อมปุ่ม **Restore Purchases** (Apple App Store บังคับต้องมี!)

---

### Phase 5 & 6: Platform Config & Store Release

#### [MODIFY] `android/app/build.gradle.kts` & `android/app/src/main/AndroidManifest.xml`
- ตั้งค่า `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24`
- ตั้งค่า `APPLICATION_ID`, `AD_ID` permission, Release Keystore signing และ ProGuard/R8 rules
- ตรวจสอบ native libraries รองรับ **16KB Page Size**

#### [MODIFY] `ios/Runner/Info.plist`
- เพิ่ม `GADApplicationIdentifier`, `NSUserTrackingUsageDescription`, และรายการ `SKAdNetworkItems` ล่าสุดของ Google AdMob

#### [NEW] `docs/privacy_policy.html` & `docs/store_listing.md`
- หน้านโยบายความเป็นส่วนตัว (พร้อมอัปขึ้น GitHub Pages ฟรีเพื่อใช้เป็น Privacy Policy URL และไฟล์ `app-ads.txt` สำหรับ AdMob)
- ชุดคำอธิบายแอป (ไทย + อังกฤษ), Keyword ASO, Feature Graphic (1024x500), และ Screenshots ขนาดมาตรฐานของทั้ง 2 Store

---

## Master Checklist (ตั้งแต่ 0 จน Go Live)

### เฟส 0: เตรียมเครื่องและสร้างโปรเจกต์
- [x] ติดตั้ง Flutter SDK (Stable) และตรวจสอบ `flutter doctor`
- [x] ติดตั้ง Android SDK Platform 36 + NDK r28+ + ตรวจเช็ก Android Emulator
- [x] สร้างโปรเจกต์ Flutter (`mochi_cat_drop` / `com.kenstudio.mochicatsdrop`) ที่ `/Users/chanatiph/Ken/Games/mochi_cat_drop`
- [x] ติดตั้ง Dependencies (`flame`, `flame_forge2d`, `flame_audio`, `google_mobile_ads`, `in_app_purchase`, `shared_preferences`) และ Init Git

### เฟส 1: Core Gameplay & Physics MVP
- [x] สร้างตารางข้อมูลแมว 11 ขั้น (`CatTier`) และปรับจูนขนาดกล่อง/รัศมีให้บาลานซ์
- [x] สร้างกล่องฟิสิกส์ Forge2D + การควบคุมลากเล็งและหย่อน (พร้อมเส้นประเล็ง)
- [x] ทำระบบตรวจจับการชนและรวมร่าง (Merge Queue) แบบไม่มีบั๊ก Double-Merge
- [x] ทำเส้นแดง Game Over พร้อมตัวจับเวลา 2.5 วินาที + สัญญาณกระพริบเตือน
- [x] ทำระบบคะแนน, สถิติสูงสุด (`BEST`), และตัวแสดง `NEXT`

### เฟส 2: งานภาพ เอฟเฟกต์ และเสียง (Juice & Polish)
- [x] สร้าง/จัดเตรียมสไปรต์น้องแมวโมจิ 11 ขั้นสไตล์คาเฟ่ญี่ปุ่นพาสเทล
- [x] สร้าง UI หน้าจอเล่นเกมให้ตรงปกตาม Mockup (Score Pill, Fever Bar, Mini Evolution Strip, Wood/Glass Box)
- [x] เพิ่มแอนิเมชัน Squash & Stretch, Particle burst และป๊อปอัป `+SCORE COMBO xN!`
- [x] ทำระบบ **Fever Mode** (เกจเต็มแล้วเคลียร์แมวตัวเล็กสุดอัตโนมัติพร้อมเอฟเฟกต์)
- [x] เพิ่มเสียง SFX (ไล่โน้ตตาม Combo) + เพลง BGM ชิลๆ พร้อมหน้า Settings เปิด/ปิดเสียง

### เฟส 3: Power-Ups, Revive และสมุดสะสม
- [x] ทำไอเทม **Shake** (ออกแรง Impulse เขย่ากล่องแบบคุมไม่ให้แมวหลุดออกนอกกล่อง)
- [x] ทำไอเทม **Remove** (แตะเลือกแมวเพื่ออุ้มออก)
- [x] ทำไอเทม **Upgrade** (แตะเลือกแมวเพื่ออัปเกรดขึ้น 1 ขั้นทันที)
- [x] ทำระบบ **Revive** (ชุบชีวิต 1 ครั้ง/รอบ เคลียร์แมวแถวบนออก)
- [x] ทำหน้า **Cat Book** (สมุดสะสมแมว 11 ตัว) และระบบเซฟข้อมูลลงเครื่อง (`SharedPreferences`)

### เฟส 4: ระบบโฆษณา AdMob และ IAP (Monetization)
- [x] เชื่อมต่อ **Google AdMob** ด้วย Test ID ครบ 3 รูปแบบ (Adaptive Banner, Rewarded, Interstitial)
- [x] ใส่ตรรกะ Interstitial Cooldown (ข้าม 2 เกมแรก + ห่างกันอย่างน้อย 150 วินาที)
- [x] ติดตั้งระบบ **Google UMP Consent** (GDPR) และ **iOS ATT Prompt**
- [x] เชื่อมต่อ **In-App Purchase (`remove_ads`)** พร้อมปุ่ม **Restore Purchases**
- [x] ทดสอบ Flow โฆษณาและ Edge Case (ไม่มีเน็ต, โหลดโฆษณาไม่ทัน, กดปิดกลางคันไม่ได้รางวัล)

### เฟส 5: ทดสอบความเสถียรและเตรียม Build จริง
- [x] เขียน Unit Tests สำหรับ Logic การรวมร่าง, คะแนน, คอมโบ และ Interstitial Cooldown
- [x] รัน `flutter analyze` และ `flutter test` ให้ผ่าน 100% ไม่มี Warning ร้ายแรง
- [x] ทดสอบเล่นจริงบน Android Emulator (ตรวจ UI, Physics Merge, Shake, AdMob Test Banner, Cold-Start)
- [x] สร้าง App Icon (512x512 + 1024x1024 Android/iOS) และ Splash Screen
- [x] ตรวจสอบ Release Build (`.aab`) รองรับ `targetSdk 36` และ **16KB Page Size**

### เฟส 6: Go Live — Google Play Store & Apple App Store
- [ ] **(คุณดำเนินการ)** สมัคร Google Play Console ($25) และ Google AdMob (ฟรี)
- [ ] **(คุณดำเนินการ)** สร้าง Ad Unit ID จริงใน AdMob (Banner / Interstitial / Rewarded) และตั้งค่า `app-ads.txt`
- [ ] อัปโหลดหน้า `docs/privacy_policy.html` และ `docs/app-ads.txt` ขึ้นเว็บ (เช่น GitHub Pages ฟรี)
- [ ] สร้าง Release Keystore (เก็บสำรองไว้ที่ปลอดภัย!) และ Build ไฟล์ `app-release.aab` ด้วย Production Ad IDs
- [ ] เตรียมหน้าร้านค้า Play Console: คำอธิบายไทย/อังกฤษ (`docs/store_listing.md`), Feature Graphic (`docs/feature_graphic.png`), Screenshots 4–8 รูป, กรอก Content Rating + Data Safety + Advertising ID Declaration
- [ ] เปิดรอบ **Closed Testing** บน Play Console (ชวนผู้ทดสอบ ≥ 12 คน Opt-in ต่อเนื่อง 14 วัน)
- [ ] ยื่นขอ Production Access และกด **Go Live บน Google Play Store** 🎉
- [ ] *(เฟส iOS ต่อเนื่อง)* ติดตั้ง Xcode, สมัคร Apple Developer ($99/ปี), ตั้งค่า AdMob iOS App ID + IAP บน App Store Connect, Archive & ส่งตรวจ **Apple App Store** 🎉

---

## Verification Plan

### Automated Tests
เราจะรันชุดคำสั่งตรวจสอบอัตโนมัติในทุกเฟสสำคัญ:
```bash
# ตรวจสอบความถูกต้องของโค้ดและ Lint
flutter analyze

# รัน Unit Tests (Merge logic, Tier progression, Score/Combo, Interstitial Cooldown) และ Widget Tests (HUD, Cat Book, Dialogs)
flutter test

# ตรวจสอบ Release Bundle สำหรับ Play Store
flutter build appbundle --release
```

### Manual Verification
1. **Physics & Edge Cases (บน Emulator & เครื่องจริง):**
   - ทดสอบหย่อนแมวรัวๆ, รวมร่างพร้อมกัน 3 คู่ (Chain Combo), รวมร่าง Tier 11 สองตัว, ใช้ Shake แล้วแมวไม่ทะลุขอบกล่อง
   - ทดสอบเส้นแดง Game Over (ค้างเกิน 2.5 วิ → ขึ้น Revive → กดดู Test Ad → เคลียร์แถวบนแล้วเล่นต่อได้จริง)
2. **AdMob & IAP Compliance:**
   - ตรวจสอบ **Ad Inspector** ของ Google Mobile Ads ว่าโหลด Test Banner / Interstitial / Rewarded ได้ครบ
   - ทดสอบปิด Wi-Fi/เน็ต เกมต้องเล่นออฟไลน์ได้ปกติ ไม่ค้างเมื่อกดปุ่มโฆษณา (แจ้งเตือนสุภาพว่าไม่พบโฆษณา)
   - ทดสอบ **No-Ads** (Banner หาย, Interstitial ไม่เด้ง, แต่ Rewarded Power-ups ยังกดดูรับของฟรีได้)
3. **Store Pre-Flight Check:**
   - ตรวจสอบไฟล์ `.aab` ผ่าน Android Studio APK Analyzer ว่าไลบรารี `.so` รองรับ 16KB alignment และ `targetSdkVersion = 36`
