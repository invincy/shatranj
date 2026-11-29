# Night battlefield / board focus

Battlefield now uses a subdued blue-green night ambience and background, with bright warm illumination restricted to the board and pieces. Board tiles/frame use render layers 1+3; pieces retain 1+2. BoardKey targets board and pieces, PieceFill only pieces. The night theme replaces the global shadow light with the board key, preserving one shadow-casting directional light. Palace restores its existing lighting and disables BoardKey. Two short-range, unshadowed warm brazier lights illuminate the camps; braziers moved to the board's back corners so they are visible in portrait.

Sandstone/green squares have stronger contrast, quieter cracks and reduced high-frequency pitting. The mobile front camera moves from distance 13.2 to 12.4, keeping its 54-degree tilt and existing interaction mapping. No narration, rules, room service or progress changes.

Verified rendered Balanced/Sharp portrait previews, small 320×640 and desktop screenshots; existing theme switching, move/undo preservation, piece-only lighting/selection, quality resolution, touch projection, portrait baseline and PWA tests pass. Physical-phone FPS/heat not measured. First preview was adjusted down to avoid over-bright pale squares.
