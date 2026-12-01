# Pawn, elephant and capture presentation candidate — 2026-12-01

**Status: source candidate, not a production release.** The latest GitHub Pages
commit (169f2b66…) publishes a compiled Godot court pack. The repository tracks
historical script snapshots, not the complete current editable project. The
actual models and animations used for the checks below come from the earlier
same-day `Shatranj-Animated-Playtest.zip` export, not the latest Pages binary.

## Scope

- Both pawn courts: the existing narrow, disconnected spear component is
  identified from indexed geometry and original weights; its vertices follow
  the existing hand bone instead of the upper-arm bone. A falloff reweights the actual grasping fingers and hand to follow the shaft without dragging the lower clothing. The real model apex
  supplies the presentation contact point. Low clothing/boot vertices wrongly
  influenced by the weapon arm are attached to body/leg/shin/foot instead.
- Both elephants: remove front-foot influence on the distal trunk; blend
  between existing trunk bones. Apply a bounded smooth rear-body lift, with
  corresponding normal/tangent correction. Keep feet, index buffers, UVs,
  textures, existing skeletons and animation clips.
- Pawn travel: bridge the displayed pose into the existing planted-foot
  animation for 0.20 seconds, without changing root movement or legal squares.
- Cinematic captures: portrait-aware framing for the existing game camera,
  with the existing on/off preference persisted. Gameplay only; the tutorial
  camera stays under the tutorial's control. Restore the board view when the
  presentation completes or is skipped.
- Cache repaired meshes by original resource instance so copies of a piece
  share a mesh; no repeated per-frame mesh processing.

## Integration

`python3 apply_to_project.py /path/to/editable/game --check` checks all
required integration anchors first. Run without `--check` only when it matches
the actual current source project. It inserts three scripts and narrowly
patches `scripts/main.gd`. It refuses a mismatched source rather than replacing
it with the older tracked snapshot. Do NOT overwrite the current deployed
court pack or regress the latest mounted captures.

## Verification

Godot 4.7.2; earlier same-day compiled pack extracted locally:
`cat index.pck.0.bin index.pck.1.bin | gzip -dc > old.pck`.

- `godot --headless --main-pack old.pck --script /absolute/path/test_rig_repair.gd`:
  four asset tests pass. Green/orange pawns: 520/378 spear vertices reassigned;
  118/83 lower contaminated vertices repaired, and 761/1,167 grip/sleeve transition vertices reassigned. Green/orange elephant:
  301 distal trunk and 3,481 rear vertices corrected each. Tested index and
  UV preservation, normalized skin weights, original materials, forward-facing
  spear tip during the existing capture clip, and no front-foot weight
  remaining in the selected distal-trunk region.
- `test_presentation.gd`: actual archived pawn motion starts at the original
  pose and finishes on the target; camera containment tested at 360×640,
  390×844, and 960×540. Camera framing is a pure calculation, not a GPU test.
- `preview_archived_game.gd`: headless legal capture smoke test in the archived
  game with rig repairs; checks chess state and camera restoration, including
  camera toggle on/off. This does not prove that the new framing helper has
  been integrated into the current Pages build.
- Integration anchors were tested against the stored Nov 29 main.gd snapshot; the patched script also compiled against the archived Godot dependencies.

A Blender Cycles comparison of the green pawn capture midpoint and elephant idle model (exported from the repaired Godot scenes) was visually inspected locally. The spear now leads with the point and the grasp follows; the elephant rear profile is raised. Full capture motion on the latest assets is not visually signed off.

## Release gate (not yet passed)

Use the latest full editable Godot model/script project, rebase the source
patch against the live build, inspect the actual rear anatomy and the
skinned trunk motion visually, verify capture framing/animations at phone
aspect ratio and on-device frame rate, test tutorials and all chess modes,
then rebuild/export the existing GitHub Pages app and verify the release.
