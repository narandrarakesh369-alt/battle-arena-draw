# Battle Arena Draw — Google Play Store Listing

## App Title (≤ 30 characters)
`Battle Arena Draw` *(17 chars)*

## Short Description (≤ 80 characters)
`Sketch your army, command 6 warrior classes, and watch epic 2D battles clash!` *(77 chars)*

## Full Description (≤ 4,000 characters)
Draw your battle plan with a single finger and unleash epic cartoon-medieval army clashes in **Battle Arena Draw**!

Paint Red and Blue formations across a sunlit castle battlefield, choose from 6 distinct warrior classes, and tap **START BATTLE** to watch your custom tactics unfold automatically with smooth multi-frame animations, spatial combat audio, flying arrow volleys, hit sparks, and knockback physics.

### KEY FEATURES
- **Touch Drawing Army Editor:** Freehand multi-stroke brush, single-tap unit placement, eraser, brush size control, 60-step Undo/Redo, and instant Demo Setup.
- **6 Unique Warrior Classes:** Infantry, Archer, Spearman, Shield Bearer, Heavy Warrior, and aura-buffing Commander—each with distinct health, damage, range, armor, speed, and animations.
- **Real 6×5 Animated Spritesheets:** Smooth Idle, Walk, Attack (with slash arcs & bow flashes), Hit (flash & recoil), and Die (collapse & dust puff) frames for every Red and Blue unit.
- **Unlimited Sandbox Mode vs AI:** Remove the unit limit and challenge an adaptive computer opponent across **4 difficulty levels**:
  - **Easy (1.0x):** Basic Line formation
  - **Moderate (1.25x):** Balanced Ranks
  - **Hard (1.5x):** Shield Wedge & Heavy Warriors
  - **Insane (2.0x):** Pincer Phalanx with aura Commanders
- **5-Stage Campaign & Custom Battles:** Outsmart handcrafted enemy formations to earn coins, unlock specialists, claim daily rewards, and collect achievements.
- **Deterministic Battle Replays & Share Codes:** Replay any battle with its exact seed, inspect MVP damage and class breakdowns, save local formations, and share armies with compact `BAD1:` text codes.
- **80-Sound Fantasy Audio System:** Spatial 2D combat sound effects, shuffled non-repeating variations, background fantasy music, battlefield ambience, and independent Master/Music/UI/Combat volume sliders.
- **Offline-First & Private:** No accounts, no ads, no in-app purchases, and no tracking SDKs. All saves stay on your device.

### PLAY STORE METADATA
- **Category:** Games → Strategy
- **Tags:** Strategy, Auto Battler, Drawing, Medieval, Offline, Sandbox
- **Content Rating:** Everyone / PEGI 3 (mild cartoon fantasy combat, no blood/gore)
- **Contact / Support:** https://github.com/narandrarakesh369-alt/battle-arena-draw/issues
- **Privacy Policy URL:** https://battle-arena-draw-updates.vercel.app/privacy.html
- **Package Name:** `com.battlearenadraw.game`
- **Target API:** Android 16 (API 36), Min SDK: Android 7.0 (API 24)
- **Permissions:** `INTERNET` (optional update check only), `VIBRATE` (optional haptics)

### GOOGLE PLAY CONSOLE CHECKLIST (MANUAL STEPS)
1. **Create Release Upload Keystore** (keep backed up safely!):
   ```powershell
   keytool -genkeypair -v -keystore battle_arena_upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
   ```
2. **Build Signed AAB:** Run `tools/build_android_aab.ps1` after setting `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER`, and `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD`.
3. **Upload Store Assets:**
   - App Icon (`512×512`): `assets/branding/app_icon.png`
   - Feature Graphic (`1024×500`): `play_store/feature_graphic_1024x500.png`
   - Phone Screenshots (`1280×720`): `play_store/screenshots/01_*.png` .. `06_*.png`
4. **Complete Play Console Declarations:**
   - **Data Safety:** No data collected / no data shared (optional anonymous update check only).
   - **Ads:** No, my app does not contain ads.
   - **App Content / IARC Rating:** Complete questionnaire (mild cartoon combat).
   - **Privacy Policy:** `https://battle-arena-draw-updates.vercel.app/privacy.html`
5. **Closed Testing Requirement:** For personal developer accounts created after Nov 2023, recruit **12+ opted-in closed testers for 14 continuous days** before applying for Production access.
6. **Real-Device Profiling:** Verify battery drain (mAh/hr), thermal behavior, and RAM on at least one mid/low-end physical Android device during a 100+ unit Sandbox battle using Android Studio Profiler.
