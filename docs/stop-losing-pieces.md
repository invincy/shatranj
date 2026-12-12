# Stop Losing Pieces — delivery goal

Build five original interactive 3D board lessons and a five-position mixed challenge in the existing Royal Academy. Keep lesson IDs 0–9, all original audio and match restoration. New IDs 10–15 use calm Aoede Hindi+English and Gujarati+English, final 1.2× applied once and runtime rate 1. Each teaching lesson has a watched example, guided exercise and independent transfer exercise; demonstrations do not award XP. Mixed challenge requires at least 4/5 first-attempt unassisted solutions. Progress stays in the existing per-device store.

## Existing tutorial audit

Ten lessons: six pieces, castling, absolute pin, knight fork and bilingual checkmate. BoardTraining owns match preservation, camera, UI and audio; CheckmateStory already delegates a narrated sequence. Reuse that pattern for PieceSafety. Existing recordings and their historical 1.25× setting remain unchanged. Existing progress uses numeric IDs and dynamic lesson count.

## Teaching references

- https://www.stappenmethode.nl/en/material/step2 — post-rules tactics and material safety.
- https://lichess.org/practice — interactive tactics and endgame reference.
- https://database.lichess.org/#puzzles — CC0 practice data, available for later expansion; this chapter uses original composed positions.
- https://susanpolgarfoundation.org/free-curriculum/ — teacher curriculum reference, not republished.

Acceptance: legal FENs/lines, meaningful wrong-move explanations, alternate safe solutions, no XP from watching, distinct independent positions, chapter navigation, language/replay/mute/exit cancellation, completion/reload persistence, 320px portrait and landscape usability, both recorded languages, native and Web builds. Physical-device listening remains a separate check.

## Implementation and verification

The chapter is integrated into the native Academy and its existing BoardTraining/3D ink/voice/progress systems. It ships ten teaching/transfer positions and ten reflected assessment positions. Correct exchange sequences include the actual opponent reply and learner recapture. All safe knight escapes are accepted; moves that abandon a defender are rejected. Watching alone awards no XP. IDs 0–9 and every original recording are retained.

Twelve new MP3s use calm Aoede at final 1.2×, runtime pitch/rate 1. Scripts, provider job identities, durations, byte counts and SHA-256 are in assets/audio/stop-losing-pieces. All files passed checksum and complete FFmpeg decoding; both final MP3 endings were exercised in the real Godot player. Synthesis active-job/rate failures were retried sequentially after terminal failure; successful recordings were not regenerated. Human Hindi/Gujarati pronunciation review and physical Android performance remain unverified.

Rendered layout checks passed 320×640, 390×844, 844×390 and 1280×800, including language/replay/mute/exit, complete audio loading, touch targets and control bounds. The chapter uses a higher overview camera, full-width teaching text and coral threat rings outside piece pedestals. Independent and assessment exercises omit destination highlights. Logic checks cover all twenty positions, alternative safe moves, material arithmetic, real replies, hints, scoring, fresh retries, XP/reload and interrupted match restoration.

The expanded Academy exposed a real stale scroll range after opening/collapsing nested lesson groups. Explicitly queueing the existing ScrollContainer layout refresh fixes it; the regression checks the range against content minimum height and injects an actual wheel event. The test also flushes layout before measuring the input target. The release workflow runs the two new chapter suites alongside existing gameplay, animation, camera, portrait and rendered team-color checks. Concurrent source updates for court articulation and Royal Blue were integrated without dropping their release gates.

## Current playback update

Academy narration now targets 1.1× using pitch-preserving derivatives of these same recordings. The original 1.2× generation metadata above remains provenance, not the current playback setting. See [narration speed](narration-speed.md) for the exact conversion, unchanged source hashes and cue-clock mapping.
