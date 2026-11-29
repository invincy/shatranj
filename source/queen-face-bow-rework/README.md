# Queen face, grip and footwear rework

Rebuilds the face as one continuous smooth surface, with inset eyes, eyelids, eyebrows, restrained nose/lips and vertex-painted complexion. Replaces large mittens with narrower fingerless gloves and curled fingers. Replaces the heavy gold bow with a slender wooden recurve and smaller held/projectile arrows. Replaces bulky boots with low fitted shoes, retaining the sole plane and ankle rig.

Idle, walking, attack and threat arm clips are rebaked. The queen starts in her authored carry pose instead of the modelling pose. Runtime turns/settlement blend the upper limbs to that carry pose. The held arrow appears only for attack/threat. Original crown, hair, royal clothing, cloth rig, defeat/victory and all other piece assets remain based on the previous version.

## Verification

- Blender: normalized skin weights; wrist reach error below 0.000001; six clips exported.
- Godot: queen carry/arrow visibility, carry at movement endpoints and turn end; royal gait for both teams; royal arm/release and skip/undo checks; brisk advance and elephant charge regression tests passed.
- Native rendered queen capture: one committed move, one elephant hurt call, bow sound, destination settling and undo passed. Inspected front/side/full-body and drawn-bow renders.
- Web export, PWA packaging and homepage loader tests passed.
- Some headless test shutdowns report the existing ObjectDB/resource cleanup warning; assertions pass. Actual phone rendering/performance has not been measured in this pass.

This is a cleaner stylized queen, not a photorealistic or facially animated digital human. It does not change chess rules, tutorials, networking or narration.

Authoring source: local blender/rani_reworked.blend. Rebuild script starts from preserved blender/rani_anatomy.blend and uses existing authoring helpers. Pre-change GLB and runtime script are preserved locally in builds/queen-rework/before-*.
