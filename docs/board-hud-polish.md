# Board readability and mobile lesson HUD

Legal moves use centered emerald pips. Captures use coral rings outside the miniature base; the selected piece gets a warm gold ring and soft inner glow. Tutorial routes retain the narrated paths, including the knight L, pin lines, castling and checkmate coverage. The duplicate floating instruction pill is removed.

Miniatures sit on matte stone/brass plinths with thin team rims. A soft contact decal stays on the table during jumps and recoils. Optional role badges default off. Opponent cloth shifts from green toward royal blue while reusing the painted source texture and UVs. Character geometry and move rules are unchanged.

Demonstration movement remains overhead. Practice uses 54 degrees for clearer silhouettes, with a short camera transition, width-aware framing and a lens offset that brings the board toward the lower card. Exit restores the previous match and lens offset. Border coordinates are warm ivory with a dark outline.

Camp fires use tapered 3D flame layers, animated tongues, flickering point lights and small rising embers. The board key and night ambient were reduced; a cool rim gives pieces depth. Camp smoke is more transparent.

The lesson card uses a serif title with Devanagari fallback, restrained corner ornaments and a soft amber portrait spotlight. Progress is compact. Four evenly spaced tools have distinct icons and labels. Completing a move reveals one full-width Next lesson button inside the bottom card; the last exercise returns to Academy. No lesson auto-advances. Existing narration files and playback speed are retained.

## Validation

Rendered and inspected the rook selection and completed-move screens at phone size. Targeted checks passed legal-marker matching, capture colors, selected square, phone framing, card/button bounds, explicit Next, all four viewport sizes, preserved matches, original blue-team paint textures, portrait framing, render quality, mobile input, captures, pedestal movement and the bilingual checkmate story. All nine camera/narration timelines passed. The new board-readability suite joins the 15 existing release suites.

Physical Android frame rate has not been measured. Contact shading uses a small transparent table decal compatible with the Web renderer.
