# ParaPop! — Change log

## Fixed
- **Repeated spellings:** six words appeared twice across categories (KITE, KIWI, SLED, BAT,
  SKATEBOARD, RIBBON). Two of them were visually identical, so a child could see the same
  spelling twice in one session. Duplicates were replaced with BUZZARD, SKYLARK, SKATES, ROPE,
  SURFBOARD and BLOCKS. The bank now has 1,000 unique words, matching the README.
- **Word flash stayed on screen after pausing (Intermediate / Expert):** pausing cancelled the
  3-second countdown timer and resuming never restarted it, so the word never hid. The countdown
  now restarts on resume.
- **Parachute flicker between rounds:** parachute widgets were not keyed, so Flutter reused a
  previous round's widget state by position. A parachute that had been shaking could fade back in
  at the start of the next round. Parachutes are now keyed by id.
- **Tests:** added uniqueness checks for word text and word ids.

## Round-flow fixes (found from the screen recording)
- **Long "Listen Carefully!" wait before every spelling (Beginner):** each round queued the
  *next* round's spelling audio at the back of the prefetch queue, and the next round then
  cleared the queue. If the child answered quickly, the audio was never fetched and the child
  waited about 3 seconds on the network. The next round's audio is now queued at the front and
  the queue is no longer cleared at round start.
- **Parachutes arriving one by one (Beginner):** parachutes started about 60% above the arena.
  With Beginner's 16.5-second drop, the last one took about 9 seconds to appear. They now start
  just above the top edge, so all four are visible within about a second.

## Known issues (not yet changed)
- The game screen calls `setState` on every frame (about 60 times per second) for the whole
  screen, which can cause stutter on low-end devices. The fix is to move the sky, parachute, and
  HUD layers into separate widgets driven by a `ValueNotifier` or `CustomPainter`.
- 831 of 1,000 words use an emoji fallback because only 160 3D icons exist.
- Round auto-advance waits on the voice finishing. If the voice never reports completion, the
  child must tap "Next". A time-based fallback would make this more robust.

## Spec audit (against the AI Studio brief)
Fixed to match the brief:
- **Lookalike rule:** Apple, Cherry and Tomato now share a visual group, and Banana and Corn now share
  one. Before, these pairs could appear together, which the brief forbids.
- **Tutorial:** the four steps now match the brief. Step 3 is "Win Coins & Unlock Stickers" and
  step 4 is a new "Use Power-Ups" step (Slow Wind, Magic Hint, 2x Gold).
- **Level-complete accuracy:** the screen now shows accuracy (rounds won / rounds played in the
  session). A resumed session counts only the rounds played in it.

Checked and already matching: 3-zone sky, Owl mascot placements, home-screen layout and CTA,
category and level cards, power-up costs and limits, coin scoring, streak bonus, free hints every
5 streak, Spell / Say Word buttons, Intermediate and Expert 3-second flash, Read Again, pause menu,
Play Next Level, Indian-English voice with offline fallback, SFX audio focus settings, manifest
permissions, and the 12 stickers.

Known deviations from the brief (kept on purpose or left for later):
- Letter highlighting is timed from the word-boundary timings and a local timer. The brief asked for
  sync to the audio player's position stream (`onPositionChanged`), which this version does not use.
- "Puppy" is not in the word bank, so the Dog / Puppy / Wolf example is covered by Dog and Wolf only.
- The pause menu's restart button is labelled "Reset & Restart From Round 1", not "Restart Level".
- Accuracy counts rounds won, not individual taps. Wrong taps do not lower it.

## Not verified
These changes were made by reading the code. The Flutter SDK is not available in the build
environment, so `flutter analyze` and `flutter test` still need to be run on your machine.
