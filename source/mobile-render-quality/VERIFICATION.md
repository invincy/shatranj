# Mobile render quality

The previous SubViewportContainer sized its 3D buffer in logical UI pixels, which was enlarged on high-density displays. The board and tutorial portrait now use TextureRect displays backed by explicitly sized SubViewports. UI sizing remains in logical pixels; projection and tap mapping continue to convert between logical display and render buffer sizes.

Controls → View → Graphics quality offers Battery Saver (1×, no MSAA), Balanced (up to 1.5×, 2× MSAA), and Sharp (up to 2×, 2× MSAA). Balanced is the default, saved locally in graphics.cfg. Density comes from browser devicePixelRatio or Android screen DPI. Main render target is capped at approximately 2 million pixels and portrait at 400,000. Existing 30 FPS default and independent 60 FPS toggle remain. At 1× desktop density, Balanced preserves the prior resolution and MSAA.

Validation: density-aware sizing at 390px width produces 390/585/780 pixel buffers for the three modes. Touch projection selects the same pawn at all three scales; tutorial preview feet remain aligned; pixel budgets are enforced. Existing mobile portrait/landscape, lesson selection, controls, scene restoration and private-room tests passed. Native Compatibility rendering screenshots at 780×1400 with 390×700 logical UI inspected for Balanced and Sharp. Web export, loader and PWA asset checks passed.

No physical phone performance or thermal measurements were available. More rendered pixels increase GPU and memory cost, so this is a sharpness improvement and user-selectable trade-off, not a measured FPS improvement. The phone-specific background WebGL interruption is not claimed solved. No engine migration, asset redesign, narration changes or multiplayer rule changes.
