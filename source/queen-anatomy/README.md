# Queen anatomy and royal clothing — 29 November 2026

Refines the existing rani_polished.blend into a separate rani_anatomy.blend and exported rani.glb. Other piece models are unchanged.

- Softened nose/cheek contours and seated the existing eyes farther into the face.
- Subtle vertex-painted cheek, lip and eye-area pigmentation, enabled only for queen skin in addition to the existing infantry skin painting.
- Tailored torso silhouette with belt, sash and ornaments moving together.
- Smaller shoulder lames and less bulky sleeves; reduced glove silhouette and footwear depth.
- Gentle lower-robe folds with matching gold hem trim.
- Deeper muted red/emerald royal cloth; existing crown, jewellery, bow and animation clips retained.

Blender verifies unchanged bone positions, action names and normalized weights. Vertex count is unchanged by this pass (47,071 on the body mesh, plus the separate held arrow). Original GLB and main script are preserved locally in builds/queen-anatomy/before-*. Original Blender sources are preserved.

Passed Godot tests: royal gait and foot placement, royal articulated arms and bow release, skip/undo around projectile release, brisk queen advance, animal reactions. A rendered queen capture against an elephant completed with one impact/reaction, destination settling and undo. Front portrait and attack impact frames were inspected. Godot Web export, PWA/offline checks and home-loader tests passed.

Local before/after portraits: builds/queen-anatomy/before.png and after.png. This refines existing stylized geometry and materials; it does not replace the model with a scanned person or change the facial-animation rig. Real-phone performance was not measured in this pass.
