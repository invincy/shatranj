# Court model bindings

The court sculpts keep their original vertices, UVs and painted textures. The donor transfer in `rig_court.py` is only a starting point: its nearest-point weights can attach cloth to weapons or neighboring animal limbs.

`court_skinning.gd` assigns rigid weapons and shields to their holding joints, removes weapon influence from cloth, and smooths joint transitions across welded UV seams. `court_arm_fit.gd` fits the pawn, king and knight's weapon pivots and the elephant's trunk pivots to the sculpt. The queen keeps her separate fitted bow rig.

The expensive skin-weight repair is baked ahead of time:

```sh
godot --headless --path game --script res://tools/bake_court_bindings.gd
```

Commit the resulting `assets/court/skin_bindings.res` with source changes. Its six entries cover all ten non-queen team models; identical geometry shares binding data, while each pawn sculpt has its own entry. Fingerprints include geometry, UVs, source weights and joint names. Tests require every shipped model to find its exact baked entry, keeping graph repair out of mobile startup.

`test_model_articulation.gd` CPU-skins all twelve models through all six clips and defender reactions. It checks normalized weights, bounded triangle deformation, rigid weapon lengths, weapon motion and baked coverage. `test_team_palette.gd` renders actual GPU color swatches under white lighting; run it with Xvfb in CI. Existing capture, knight-jump, tutorial-camera and portrait tests remain release gates.
