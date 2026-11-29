# Piece appearance, elephant charge and queen advance

## Movement

Queen post-shot travel uses 1.35 world units per base second rather than the royal ceremonial 0.72. It retains anticipation, foot placement, recovery and the existing presentation rate. A 0.32-unit stride and 0.025-unit additional knee bend keep the brisk gait reachable; a small torso lean adds forward intent. The flag is attached only after an arrow capture and disappears when pieces resync.

Long elephant moves (>2 world units) use a 1.65-unit/s base travel rate, with an integrated velocity curve: 16% acceleration, 62% steady travel, 22% braking. Distance-based gait sampling remains tied to root motion. Short moves use 0.95 units/s. Existing planted turns and 0.48-second settle remain. The final standing-state comparison tolerates floating-point rounding.

## Appearance

Polished all six existing roles, including both king variants, preserving original Blender sources in place and writing separate *_polished.blend files. The existing skeletons, actions, weapons and team identities remain.

- Smooth surface shading for skin, hair, hide, cloth, ivory and leather.
- Queen: smaller eye whites/irises, shorter lower face and a locally subdivided facial surface.
- Queen and kings: narrower, bevelled footwear instead of square boot edges.
- Pawn: clearer steel and muted red/green cloth separation.
- Horse and camel: natural coat tones, cooler steel and deeper team cloth/barding.
- Elephant: deeper team cloth/barding keeps equipment distinct from grey hide.
- Royals: less yellow gold and softer eye-white colour.

Vertex counts remain unchanged for pawn and all animals. Royal geometry increases stay below 15%; exact counts and retained animation names are in appearance-report.json. No new textures, lights or persistent particle emitters are introduced. Original assets and scripts are retained locally in builds/piece-polish-baseline.

## Quality boundary

This is a refinement of the existing stylized models, not a photorealistic replacement. Rendered close-ups and mobile-sized board views were reviewed. Real-phone GPU performance is not inferred from desktop previews. The original rig limits still govern facial articulation and cloth motion.
