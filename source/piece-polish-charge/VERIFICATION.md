# Verification — 29 November 2026

- All six animation clips retained on all seven exported models (including both kings).
- Charge curve is monotonic, lands exactly on its target, and approaches zero endpoint speed.
- Queen post-shot duration is below 60% of ceremonial travel duration for a four-square advance. Brisk stride settles exactly; maximum tested leg reach excess is below 0.00000003 world units.
- Passed elephant, pawn and royal gait/foot-plant checks, royal arms, mounted encounters, knight L route, king facing, all-six capture/undo/skip coverage, rendering-resolution and piece-readability checks. Royal motion/arms were rerun after the final footwear export.
- Inspected seven close-up renders and mobile-sized full-board renders. Queen geometry increases from 44,546 to 47,102 vertices; kings gain about 720 each. Pawn/animals retain their vertex counts.
- All nine tutorial demonstrations report narration_held=false; timings remain slow enough for guided movement. Queen demonstration movement was 6.9 seconds in this test, down from 9.1 before this pass.
- Godot import/Web export, PWA offline manifest/cache checks and home loader checks passed.

Physical-phone performance and audible phone playback were not measured in this pass. Existing narration files and online match logic were unchanged. This remains a stylized asset refinement, not a photorealistic character replacement.
