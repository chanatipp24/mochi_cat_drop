# Mochi Cat Drop — Store Listing & Release Guide

- **App Name:** `Mochi Cat Drop`
- **Package ID (Android) / Bundle ID (iOS):** `com.kenstudio.mochicatsdrop`
- **In-App Purchase Product ID (Non-Consumable):** `remove_ads`
- **Store Graphics Ready:**
  - App Icon (512x512): `docs/play_store_icon_512.png`
  - App Icon (1024x1024): `assets/icon/app_icon.png`
  - Feature Graphic (1024x500): `docs/feature_graphic.png`
  - Privacy Policy HTML: `docs/privacy_policy.html`
  - `app-ads.txt` Template: `docs/app-ads.txt`

---

## คำอธิบายหน้าร้านค้า — ภาษาไทย (Thai)

### ชื่อแอป (30 chars)
`Mochi Cat Drop - รวมร่างแมวโมจิ`

### คำอธิบายสั้น (80 chars)
`หย่อนน้องแมวโมจินุ่มนิ่ม รวมร่างครบ 11 ขั้น สะสมสมุดแมว เล่นเพลินจนหยุดไม่ได้!`

### คำอธิบายเต็ม
ยินดีต้อนรับสู่คาเฟ่โมจิสุดละมุน! **Mochi Cat Drop** เกมพัซเซิลฟิสิกส์แนว Merge สุดน่ารักที่เล่นง่ายด้วยนิ้วเดียว แต่สนุกติดลมบนจนวางไม่ลง!

🐾 **วิธีเล่นง่ายๆ:**
- ลากนิ้วเพื่อเล็งและปล่อยเพื่อหย่อนน้องแมวโมจิกลมดึ๋งลงกล่อง
- เมื่อน้องแมวชนิดเดียวกันชนกัน จะรวมร่างวิวัฒนาการเป็นน้องแมวตัวใหม่ที่ใหญ่และน่ารักขึ้น!
- ทำคอมโบต่อเนื่อง (Chain Combo) เพื่อสะสมหลอด **FEVER** เคลียร์พื้นที่ในกล่องพร้อมโบนัสคะแนนสุดปัง
- เป้าหมายสูงสุด: รวมร่างให้ถึงขั้น 11 **ราชันย์แมวมงกุฎ (Royal Mochi King)** — ถ้าราชันย์แมวชนกัน 2 ตัว รับโบนัสพิเศษ **+5,000 แต้ม!**

✨ **ฟีเจอร์เด่น:**
- น้องแมวโมจิ 11 ขั้นดีไซน์คาเฟ่ญี่ปุ่นพาสเทล (White Bean, Gray Mochi, Sakura Tabby, Tangerine, Calico, Siamese, Tuxedo, Matcha Cream, Ragdoll Fluff, Golden Taiyaki, Royal Mochi King)
- **สมุดสะสมแมว (Cat Book):** ปลดล็อกน้องแมวทุกตัวพร้อมเรื่องราวน่ารัก
- **ไอเทมตัวช่วย 3 แบบ:**
  - 📦 **Shake:** เขย่ากล่องจัดระเบียบน้องแมว
  - 🐾 **Remove:** อุ้มน้องแมว 1 ตัวออกจากกล่อง
  - ✨ **Upgrade:** เสกน้องแมว 1 ตัวอัปเกรดขึ้นขั้นถัดไปทันที
- เล่นได้ทั้งออนไลน์และออฟไลน์ ไม่ต้องสมัครสมาชิก

---

## Store Listing — English

### App Title (30 chars)
`Mochi Cat Drop: Merge Puzzle`

### Short Description (80 chars)
`Drop squishy mochi cats, merge 11 kawaii tiers, build combos & fill your Cat Book!`

### Full Description
Step into a cozy Japanese mochi cafe! **Mochi Cat Drop** is a relaxing yet wildly addictive physics merge puzzle game you can play with one hand anytime, anywhere.

🐾 **How to Play:**
- Drag to aim and release to drop plump, squishy mochi cats into the wooden cafe jar.
- Collide two matching cats to merge them into a bigger, even cuter mochi cat!
- Trigger **Chain Combos** to charge your **FEVER Bar** and clear small cats for massive bonus points.
- Merge all the way to Tier 11 **Royal Mochi King** — collide two Kings for an epic **+5,000 bonus burst!**

✨ **Features:**
- 11 unique hand-crafted kawaii mochi cats to discover and unlock in your **Cat Book**
- Satisfying squishy physics with juicy merge sparkles and cozy lo-fi cafe audio
- 3 handy Power-Ups: **Shake**, **Remove**, and **Upgrade**
- Play offline anytime — optional one-time **No-Ads** upgrade available

### ASO Keywords (iOS App Store — 100 chars max)
`suika,merge,cat,mochi,puzzle,kawaii,drop,physics,cute,casual,offline,kitten,cozy,japanese,game`

---

## Google Play Console Pre-Flight Checklist (2026)

1. **Create Release Keystore (keep backup safely!):**
   ```bash
   keytool -genkey -v -keystore ~/mochi_release_key.jks -keyalg RSA -keysize 2048 -validity 10000 -alias mochi
   ```
   Create `android/key.properties` (NEVER commit to git — already ignored by `android/.gitignore`):
   ```properties
   storePassword=YOUR_STORE_PASSWORD
   keyPassword=YOUR_KEY_PASSWORD
   keyAlias=mochi
   storeFile=/Users/chanatiph/mochi_release_key.jks
   ```
2. **Build Production `.aab` with Real AdMob IDs:**
   ```bash
   flutter build appbundle --release \
     -PadmobAppId=ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY \
     --dart-define=ADMOB_ANDROID_BANNER=ca-app-pub-XXXXXXXXXXXXXXXX/1111111111 \
     --dart-define=ADMOB_ANDROID_INTERSTITIAL=ca-app-pub-XXXXXXXXXXXXXXXX/2222222222 \
     --dart-define=ADMOB_ANDROID_REWARDED=ca-app-pub-XXXXXXXXXXXXXXXX/3333333333
   ```
3. **Play Console Declarations:**
   - **Advertising ID:** Yes — used for Advertising or marketing (Google AdMob).
   - **Data Safety:** App collects Device or other IDs (Advertising ID) & App interactions via Google AdMob SDK for Advertising/Fraud prevention; data encrypted in transit; no user accounts.
   - **Content Rating (IARC):** General / Everyone (no violence, no chat, no user-generated content).
   - **Closed Testing Requirement:** Invite at least **12 testers** to opt-in and test for **14 continuous days** before applying for Production access.
