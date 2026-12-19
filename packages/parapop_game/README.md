# ParaPop! — Complete Drop-In Flutter Package (`parapop_game`)

A **100% self-contained, native Flutter package** — zero React, zero WebView, zero missing assets, zero extra asset copying needed!

## Everything Included in This ZIP
- **Proper Flutter Package Structure**: `pubspec.yaml` (`name: parapop_game`), barrel export `lib/parapop_game.dart`, modular `lib/src/` architecture, `example/`, `test/`, and ready `android/` scaffold.
- **All 160 Studio 3D WebP Object Icons** (`assets/icons/*.webp`) + **Graduation Owl Logo** + **3 Sky Backgrounds** (`assets/images/`) — loaded via package-safe `ParaPopAssetImage` so images NEVER break when used as a package OR standalone!
- **5 Built-In Offline WAV Sound Effects** (`assets/audio/pop.wav`, `coin.wav`, `error.wav`, `splash.wav`, `fanfare.wav`) played via a dedicated multi-player `audioplayers` pool (zero clipping).
- **Exact Same Arjun Indian-English Neural Voice + Parallel Letter Pop-Up Sync**: Uses live Arjun Neural TTS with exact millisecond `X-Speech-Timings` word boundaries so every letter tile in the bottom `WordPromptDock` pops up **100% in parallel** with Arjun's voice, backed by LRU RAM caching (0ms instant replay even on 4+ rapid taps), priority background prefetching, and seamless automatic offline `flutter_tts` fallback!
- **All 1,000 Unique Words** (100 per category × 10 categories) with fun facts and `visualGroup` anti-lookalike protection.
- **Full Visual & Gameplay Parity**:
  - **Zig-Zag Wind Drift + 4-Pass Collision-Free Parachutes** with `POP!` burst ring, animated 2-layer **Ocean Waves** with water splashes, and **3-Zone Sky Progression** (Sunny Bay → Sunset Cove → Starry Lagoon).
  - **Beginner** (gentle parachutes, word visible), **Intermediate** (fast, **3-second flash word** with smooth 0.1s progress bar), **Expert** (super-fast, **3-second flash word**).
  - **Unified `[ Game | Total ]` Coin Scoreboard** with flying gold coins on win, falling `−5 🪙` drop animation + arena shake on wrong tap/splash/spend, and centered viewport-safe Coin Math Toast.
  - **Active Trophy Stickers Collection** (12 stickers, buy with coins, equip buddy, +1 bonus coin per unlocked sticker + extra free Hints & Slows).
  - **Anti-Freeze Guarantee**: Hard failsafe timer + idempotent parachute release guarantees no round ever stalls on announcing or rapid button taps.
  - **Host App Hooks**: `onExit`, `onCoinsChanged`, `onWordMastered`, `initialCategory`, `initialLevel`.

---

## Integration Way 1 (EASIEST — Add as a Local Package in 60 Seconds!)

1. **Unzip** `parapop_game` into your Flutter app folder (e.g. `your_app/packages/parapop_game/`).
2. **Add 2 lines** to your host app's `pubspec.yaml`:
   ```yaml
   dependencies:
     parapop_game:
       path: ./packages/parapop_game
   ```
   *(You do NOT need to copy any images, icons, or audio files into your host app! Flutter bundles them automatically from the package!)*
3. **Important for Android 11+ Voice (TTS)**: Make sure your host app's `android/app/src/main/AndroidManifest.xml` contains this inside `<manifest>`:
   ```xml
   <queries>
     <intent>
       <action android:name="android.intent.action.TTS_SERVICE" />
     </intent>
   </queries>
   ```
4. **Run** `flutter pub get`.
5. **Launch ParaPop! from any button in your app**:
   ```dart
   import 'package:parapop_game/parapop_game.dart';

   Navigator.of(context).push(
     MaterialPageRoute(
       builder: (ctx) => ParaPopHomeScreen(
         onExit: () => Navigator.of(ctx).pop(),
         onCoinsChanged: (totalCoins) {
           // Optional: sync coins with your parent app
         },
       ),
     ),
   );
   ```

---

## Integration Way 2 (Run Standalone Immediately)
```bash
cd parapop_game
flutter pub get
flutter run
```
*(On iOS or if regenerating platform runners, run `flutter create . --platforms=ios,android` once without overwriting `lib/` or `pubspec.yaml`.)*
