# Tutorial camera and Academy navigation

Piece lessons introduce the actual board model in a close-up, reveal movement from overhead, keep travel visible (including both legs of a knight jump), then move closer after the attacker arrives and before the weapon animation begins. The existing aspect-aware capture camera frames both participants. Castling and the pin illustration stay overhead. Practice returns to the overhead view. Recordings, playback speed, models and chess rules are unchanged.

Academy uses compact expandable Basics, Intermediate and Advanced sections. Basics contains the six pieces; Intermediate contains castling, pin, fork and the existing Hindi/Gujarati checkmate lesson. Advanced is marked as future content. All ten existing lessons and saved progress remain available. Rows retain touch-sized targets, wheel events pass to the scroll container, and the scroll viewport stays within the screen.

## Validation

Godot 4.7.2: all 13 existing release suites passed (rules, rig repair, presentation, knight jump, pedestal slide, animation coverage, capture cinematics, mobile layout, training, render quality, queen arrow, timed tutorial cues and bilingual checkmate). The new camera/Academy suite passed four viewport sizes, scrolling, section expansion, all nine narration timelines, restored practice positions, no demonstration XP, learner completion and interrupted transitions. Additional capture-skip and mid-close-up exit checks passed after the final cancellation fix.

```sh
godot --headless --path game --import
godot --headless --path game --script res://tests/test_camera_academy.gd
godot --headless --path game --script res://tests/test_camera_academy.gd -- --camera-exit-only
```

The new suite is included in the existing release workflow. A Web export and compressed, versioned package completed successfully. Physical Android playback and frame rate have not been measured. Headless shutdown retains the existing ObjectDB/resource cleanup warnings; behavior assertions pass.

## Larger portrait models (12 December)

Portraits now use 46% of the card width instead of 26%, with a taller transparent viewport. Model bounds place the silhouette above the card on portrait phones while feet stay above the controls; wide animals receive extra vertical space. Lighting was raised within the isolated portrait viewport (ambient, key, fill and rim) so the existing textures read clearly. Board lighting, materials, narration and the chess state are preserved.

Rendered all six pieces at 414×896 and inspected the resulting images. The portrait regression covers 320×640, 390×844, 414×896 and 1280×800, full-width framing, head protrusion, instruction space, control clearance and match restoration. The release workflow runs this test alongside the existing 14 suites.
