# EdMaster KIDS v2.0 — Complete 100% Pure Flutter & Dart Module

Pure native **Flutter / Dart** package (zero HTML, zero WebView, 100% offline) with **full 1:1 visual, artwork, border, animation, and audio parity** with the EdMaster KIDS learning app:

- **Full Colorful 3D Toy UI System** — Sky-to-buttercream storybook gradient background, custom 3D spring-press `ToyButton`s with chunky bottom lips, thick vibrant bordered `ToyCard`s, custom 3D Toy Header + Live Points HUD strip, and rich styled Navigation Drawer
- **Animated Start Screen** — Responsive mobile/desktop storybook sky backdrop, official EdMaster owl logo + rainbow tilted `K I D S` letters, continuously floating kids-writing cutout, and 3D action buttons
- **Letters A–Z + Alphabet Map** — Strict 4-line copybook tracing with dashed center guide lines, pulsing emerald start ring, glowing animated golden directional arrowhead, pulsing `i`/`j` dot target, Handwritten Letter Result Card with live `HandwritingPreviewBox`, 5 alphabetical words per letter (130 words) with **39 custom bundled artworks (6 storybook JPGs + 33 vector SVGs via `flutter_svg`)** and animated popping rainbow 3D spelling tiles, plus full A–Z Toy-Block Map
- **Numbers 1–100 + Numbers Map** — Vibrant math-grid tracing, direct number pronunciation ("One", "Two" — no spelling), Rich Number Result Card with rainbow word letter tiles + `HandwritingPreviewBox`, and 5-range Numbers Map
- **Roman Numerals Chart (I–C)** — Chunky 3D key symbol tiles (I, V, X, L, C), rainbow 20-number range tabs, tactile 3D cards, and tap-to-hear voice
- **Complete Point System & Parent Insights** — 5★ = +30, 4★ = +15, 3★ = +5, 2★ = -5, 1★ = -10, owl-logo WOW Star Popups, and Parent Insights Dashboard protected by a playful Math Gate
- **451 Offline Indian Kid Voice MP3s + 5 Bundled WAV Sound Effects** (`sfx_tap`, `sfx_stroke`, `sfx_star`, `sfx_fanfare`, `sfx_offtrack`) + automatic offline `flutter_tts` fallback

---

## Option A — Add into Your Existing Flutter App (Recommended)

### Step 1 — Copy the Module Folder
Unzip `edmaster_kids_flutter_module.zip` and place the `edmaster_kids_module/` folder inside your Flutter project (for example under `packages/edmaster_kids_module/`).

### Step 2 — Register in Your App's `pubspec.yaml`
```yaml
dependencies:
  flutter:
    sdk: flutter
  edmaster_kids_module:
    path: ./packages/edmaster_kids_module
```

Then run:
```bash
flutter pub get
```

### Step 3 — Open EdMaster KIDS from Any Screen
```dart
import 'package:edmaster_kids_module/edmaster_kids_module.dart';

Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => const EdMasterKidsModule(
      initialChildName: 'Little Star',
    ),
  ),
);
```

---

## Option B — Run Standalone Directly in Flutter

This ZIP includes `lib/main.dart` so you can run it immediately as a standalone Android/iOS Flutter app:

```bash
cd edmaster_kids_module
flutter create . --platforms=android,ios
flutter pub get
flutter run
```

> **Note:** All assets (`assets/curriculum/*.json`, `assets/images/*.png|jpg`, `assets/images/words/*.jpg|svg`, `assets/audio/*.mp3|wav`) load automatically in **both** standalone mode and package-dependency mode!
