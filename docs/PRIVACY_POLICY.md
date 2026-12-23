# Privacy Policy — Battle Arena Draw

**Effective Date:** December 23, 2026  
**Developer:** Battle Arena Draw (`com.battlearenadraw.game`)  
**Contact:** Via GitHub repository issues at https://github.com/narandrarakesh369-alt/battle-arena-draw/issues

## 1. Summary
**Battle Arena Draw** is an offline-first 2D strategy game. We do **not** require accounts or sign-in, do **not** collect personal information, do **not** serve third-party advertisements, and do **not** include analytics or tracking SDKs.

## 2. Information Stored Locally on Your Device
To make the game work, the app saves the following data **only on your device** (never transmitted to us):
- Game settings (sound/music volume, haptics, health bar toggle, default battle speed, team size limit)
- Gameplay progress (coins, gems, unlocked units, campaign stage progress, achievements, battle statistics)
- Saved custom army formations and shareable `BAD1:` formation text codes

You can delete all local data anytime by clearing the app's storage in Android Settings or uninstalling the app.

## 3. Network Requests (Optional Update Check)
When the app has an internet connection (or when you tap **Check Updates** in Settings), it makes a single anonymous HTTPS `GET` request to check for newer releases:
- `https://battle-arena-draw-updates.vercel.app/version.json` (or fallback `https://raw.githubusercontent.com/narandrarakesh369-alt/battle-arena-draw/main/updates/version.json`)

This request does not include user accounts, advertising IDs, location, or gameplay data. Standard hosting logs (such as temporary IP address and user agent) may be processed briefly by Vercel or GitHub under their own privacy policies to deliver the file securely.

## 4. Permissions Used
- **`android.permission.INTERNET`** — Used strictly for the optional update checker described above.
- **`android.permission.VIBRATE`** — Used for optional haptic feedback on button taps and drawing (can be disabled in Settings).

## 5. Children's Privacy
Battle Arena Draw does not knowingly collect personal information from anyone, including children under 13.

## 6. Third-Party Services & Ads
- Ads: **None**
- Analytics / Crash Tracking SDKs: **None**
- Social Login / Cloud Accounts: **None**
- In-App Purchases: **None**

## 7. Changes to This Policy
If future versions add online features (such as multiplayer or leaderboards), this Privacy Policy will be updated before those features are released, and the effective date above will change.
