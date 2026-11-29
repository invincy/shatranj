# All-piece animation contract

The camera option controls camera cuts only. Both modes run the same approach, contact, reaction, recovery and destination-settle sequence. Chess commits once before presentation; skip finishes the committed move, and undo restores the previous position.

| Piece | Movement | Capture | Reaction and finish |
|---|---|---|---|
| Pawn (प्यादा) | Planted turn, anticipation, stride-matched walk, settle | Spear wind-up, thrust, contact hold, withdrawal | Defender recoils only after contact; pawn walks into the cleared square |
| Rook / Elephant (हाथी) | Weighted planted gait, occasional ground dust, elephant call | Trunk lift/release for pawn or queen; grounded stamp/shove for larger targets | Large targets remain grounded; increased heavy-target spacing; one impact and hurt call |
| Bishop / Camel (ऊँट) | Planted mounted gait and rider movement | Mounted talwar wind-up, rigid weapon contact and recovery | Defender-size-aware target; camera views from rider side |
| Knight / Horse (घोड़ा) | Anticipation, long leg of L, airborne turn, short leg, landing cushion | L-shaped leap, short grounded adjustment to measured sword reach, then talwar contact | One landing footfall and light dust; then grounded final approach |
| Queen (रानी) | Measured planted royal gait and cloth clearance | Turn, bow draw, arrow release, arrow flight, defender recoil | Stays at origin through shot; advances after the defender clears |
| King (राजा) | Planted royal gait and cloth clearance | Sword wind-up, strike, contact hold, recovery | Castling runs king and elephant escort together; both settle |

All six assets contain idle, walk, attack, defeat, threat and victory clips. Ground travel blends into idle after settling. After a move, surviving pieces turn to face the opposing king. Check has a visible threat beat; checkmate retains the winning piece's victory and defeated king's concession without capturing the king.

## Timing

- Gameplay presentation rate: 0.75. Tutorial demonstration: 0.9. Tutorial practice: 0.45. Existing narration stays at 1.0 and is never regenerated or paused for these moves.
- Base travel duration follows distance: pawn 1.1 units/s, elephant 0.85, mounted 1.6, royalty 0.72; existing per-role minimum/maximum bounds apply. Turns, anticipation and settling add time.
- Knight leap: 1.65 seconds base, 2.4 in demonstrations, before presentation-rate adjustment.
- Pawn/king attack: 1.65 seconds base. Mounted attack: 1.45. Elephant lift: 1.8; shove: 1.1.
- Queen draw to release: 0.8 seconds base. Arrow flight: 0.22 seconds (0.48 in demonstration). Recoil: 0.65 base, then 0.18 hold.
- Check threat: 0.65 seconds base. Camera return: 0.5 base. Final facing turn: 0.55 seconds.
- Capture skip remains available in board view because complete attacks now play there too.

## Verification

Run test_animation_coverage.gd for all six legal captures against an elephant in board view, animation clip availability, pre-contact silence, fixed camera, one impact, destination settling, undo and cancellation. preview_animation_coverage.gd records rendered impact frames. Existing rig tests cover planted feet, rigid weapons, elephant grip/release, large-defender shove, knight L route, royal cloth, and castling/facing. Test encounters uses a bounded completion wait instead of an obsolete fixed 5.5-second assumption.

## Scope and remaining art work

This refines presentation using the existing six models and rigs. It does not replace their geometry, faces or textures with photorealistic assets. Close-up visual review is desktop-rendered; real-phone frame rate and touch review remain separate checks. No new shadow lights or continuous particle systems were added. Dust uses the existing user toggle and auto-expiring bursts.
