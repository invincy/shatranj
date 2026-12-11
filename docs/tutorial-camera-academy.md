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
