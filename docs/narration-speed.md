# Academy narration: 1.1× from the existing recordings

All 23 Academy recordings now play at a target 1.1×: nine original Hindi/Hinglish piece/tactic clips, Hindi and Gujarati checkmate, and twelve bilingual Stop Losing Pieces clips. No TTS or voice generation was requested. Words, speaker and original source MP3 bytes are unchanged.

`pipeline/retime_narrations.py` applies FFmpeg `atempo`, preserving pitch, to the original files. The documented original V2 clips are 1.25×, so their conversion factor is 1.1/1.25 = 0.88. The twelve Creator recordings have saved 1.2× metadata, so their factor is 1.1/1.2 = 11/12. Checkmate uses the requested existing 1.2× baseline; its MP3 has no embedded speed scalar. The manifest records each source-speed basis explicitly rather than inferring tempo from a waveform.

The derivatives live under `game/assets/audio/narration-1_1`. Their manifest contains source/target hashes, durations, conversion factors and provenance. Originals stay in their current source locations. Web/native exports exclude the original narration MP3s and include the derivatives, avoiding duplicated audio in the delivered game. Music, animal calls and combat effects are untouched.

The existing shared LessonVoice resolves canonical source paths through generated `narration_audio.gd`. It plays the derived MP3 at unity pitch/rate, so the adjustment is applied once. Original measured cue times remain authoritative: the player maps elapsed media seconds back to their original recording clock. Muted/unavailable audio uses the identical conversion. Checkmate beats, ordinary lesson cues, pin choreography and Stop Losing Pieces recording endings follow the longer speech.

Verification covers all 23 stream mappings, expected durations, original and derived hashes, unity playback, mute fallback, practice gating before/after a retimed media cue, real final-MP3 endings, music restoration, replay/exit and match preservation. The existing camera, bilingual checkmate and Academy release suites remain in the publication gate. Human listening and physical Android performance are not established by these checks.
