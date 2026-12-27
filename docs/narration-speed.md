# Academy narration: 1.1× from the existing recordings

The original 23 Academy recordings play at a target 1.1×: nine original Hindi/Hinglish piece/tactic clips, Hindi and Gujarati checkmate, and twelve bilingual Stop Losing Pieces clips. This retiming pass used no new recordings. Words, speaker and original source MP3 bytes are unchanged.

`pipeline/retime_narrations.py` applies FFmpeg `atempo`, preserving pitch, to the original files. The documented original V2 clips are 1.25×, so their conversion factor is 1.1/1.25 = 0.88. The twelve Creator recordings have saved 1.2× metadata, so their factor is 1.1/1.2 = 11/12. Checkmate uses the requested existing 1.2× baseline; its MP3 has no embedded speed scalar. The manifest records each source-speed basis explicitly rather than inferring tempo from a waveform.

The derivatives live under `game/assets/audio/narration-1_1`. Their manifest contains source/target hashes, durations, conversion factors and provenance. Originals stay in their current source locations. Web/native exports exclude the original narration MP3s and include the derivatives, avoiding duplicated audio in the delivered game. Music, animal calls and combat effects are untouched.

The existing shared LessonVoice resolves canonical source paths through generated `narration_audio.gd`. It plays the derived MP3 at unity pitch/rate, so the adjustment is applied once. Original measured cue times remain authoritative: the player maps elapsed media seconds back to their original recording clock. Muted/unavailable audio uses the identical conversion. Checkmate beats, ordinary lesson cues, pin choreography and Stop Losing Pieces recording endings follow the longer speech.

Verification covers all 23 stream mappings, expected durations, original and derived hashes, unity playback, mute fallback, practice gating before/after a retimed media cue, real final-MP3 endings, music restoration, replay/exit and match preservation. The existing camera, bilingual checkmate and Academy release suites remain in the publication gate. Human listening and physical Android performance are not established by these checks.

## Board setup, Meet your army and game stages

The 34 additional MP3s under `game/assets/audio/army` are the approved version 2 Aoede recordings from Creator Studio. Each language has 17 clips. The studio applied 1.1× once. Play these files at rate 1.0, with no further conversion. Keep them out of the original retiming pipeline.

The language selected in the Academy chooses the whole set. Cues 01–06 teach the board. Cue 05 confirms c3 and introduces the queens without a break. Cues 07–12 introduce all six pieces. Cues 13 and 14 ask and answer the exchange puzzle. Cues 15–17 cover the three stages of a game. The board follows the MP3 playback clock in `game/scripts/academy_narration.gd`. An attempted answer advances the lesson only when correct. A hint can be cleared by replaying the step.

[The recording manifest](academy-aoede-v2.json) lists the approved text, Studio job ID, final duration, byte count and SHA-256 for each file. No signed URLs are needed. Run `test_army_release.gd` against the source game to check interaction and `test_narration_export.gd` against the exported web pack to check playback of all 57 streams.
