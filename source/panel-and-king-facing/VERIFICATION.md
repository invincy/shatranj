# Tutorial panel placement, Pawn proportions and king-facing

Tutorial models now sit inside the right side of the lower explanation panel, feet aligned 60 pixels above its bottom edge, just above controls. Text reserves its own left column. The fixed foot baseline is retained across all six pieces and small phone sizes.

Pawn sleeves are slimmer and shoulder plates fit closer, reducing bulky cylindrical shapes. Existing 31,432 vertices and 14-bone rig retained. Still a stylized model; this does not claim photorealism.

All standing match pieces face the opposing king on creation/refresh. Normal move completion adds a .55-second shortest-angle turn for both armies; moving the king updates the other army's target direction. Capture and movement choreography still faces the action while it occurs. Skip and undo resolve immediately to correct facing. Tutorial portraits retain a camera-facing display pose.

Validated initial positions, ordinary moves, captures, castling, king relocation, undo and skip. All nine tutorial demonstrations reach practice within measured-cue tolerance without pausing narration. Pawn rig and Godot infantry tests passed foot contact, walk synchronization, spear contact and skip/undo; computer behavior assertions passed. Tutorial baseline tests passed all six pieces and 320-pixel phone width. Export, PWA and home-loader checks passed. Headless test shutdown still reports retained objects/resources despite passing behavior assertions. Actual-phone performance not measured.
