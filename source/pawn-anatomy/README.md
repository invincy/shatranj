# Pawn anatomical refinement — 29 November 2026

This pass changes the existing pawn mesh toward a more anatomical silhouette, rather than replacing it or applying a uniform scale.

- Fuller thigh profile; narrower knee; calf volume and tapered ankle, carried through trouser cloth and greave/strap geometry.
- Boots 17% narrower, with a shorter toe box and lower upper-foot bulk. The sole height is unchanged.
- Tunic front hem raised subtly to expose more of the leg silhouette.
- Small knee compression folds, cheek volume and jaw taper.
- Pawn-specific cotton palette and lower fabric normal strength reduce the stiff striped appearance.

The Blender script starts from pyada_stone_polished.blend, preserves the original source, and writes pyada_anatomy.blend and the runtime pyada_stone.glb. It verifies unchanged bone locations, six action names, vertex count (31,432), normalized weights, sole height, and protected hand/forearm geometry. Sculpting is constrained by bone weights so the shield and weapon do not inherit leg deformations.

Verified in Godot: pawn skin attributes, articulated hands/feet, planted turning and walking, spear contact, defender response, skip and undo. Native tutorial-practice testing passed slower movement, completion prompt, explicit Next, reset and undo. Rendered front/back/attack, isolated close-up, phone tutorial and full-board views were inspected. Godot Web export and PWA/home-loader checks passed.

Original GLB and main script are retained in builds/pawn-anatomy/before-*. The before/after portrait PNGs are in that same local directory. This is an anatomical improvement toward realism; it does not introduce a photographic skin scan or a new facial animation rig.
