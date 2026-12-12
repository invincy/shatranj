# Movement-constrained standing poses

Standing pieces choose the heading nearest the opponent king from their own
movement pattern: rook rank/file, bishop diagonals, knight eight L-destination
bearings, queen/king eight neighboring bearings, pawn forward for its team.
Blocked squares and whose turn it is do not change a piece's movement pattern.
Missing kings use the team's forward direction; ties prefer forward bearings.

The same helper handles initial placement, completed moves, castling, undo,
skipped animations and online replay. Travel and weapon contact choreography
retain their existing movement and grip controls. Tutorials are otherwise unchanged.

Verification covers every source/king square for both armies, and integrated
move/castle/skip restoration plus existing king-relocation and undo scenarios.
