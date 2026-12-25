# Cue sheet

Synthesised from code, no samples: `python3 build/audio/synth.py` then `python3 build/audio/check.py` (writes this file).
One family: G major / E minor, 96 BPM, the arena at 128 (4:3). Every track quotes the lobby motif D-G-A-B.
**Id 0 = not uploaded.** Upload each file in the Creator Dashboard (28 uploads), then put the ids in `src/client/Fx/SoundIds.luau`.
Until then SFX fall back to Roblox's built-in sounds and music stays silent.

| File | Use | Key | BPM | Length | LUFS | True peak dBFS | Loop seam | Asset id |
|---|---|---|---|---|---|---|---|---|
| music_lobby | Central Plaza, main theme | G major | 96 | 32 bars, 80.0 s, loop | -17.9 | -4.0 | step 0.02, click -23.2 dB | 0 |
| music_home | player islands, calm | G major | 96 | 24 bars, 60.0 s, loop | -18.0 | -2.8 | step 0.02, click -15.2 dB | 0 |
| music_forest | Whispering Woods, exploring | E dorian | 96 | 24 bars, 60.0 s, loop | -18.0 | -4.0 | step 0.10, click -37.1 dB | 0 |
| music_desert | Sun Ruins | E phrygian dominant | 96 | 24 bars, 60.0 s, loop | -18.0 | -4.3 | step 0.03, click -31.9 dB | 0 |
| music_frost | Crystal Peaks and the Forgotten Sanctuary | E minor / C lydian | 96 | 24 bars, 60.0 s, loop | -18.0 | -3.9 | step 0.03, click -27.2 dB | 0 |
| music_arena | Astral Circle and world events | E minor | 128 | 32 bars, 60.0 s, loop | -18.0 | -3.3 | step 0.00, click -21.3 dB | 0 |
| sfx_click | any button | G major | - | 0.13 s | - | -2.3 | - | 0 |
| sfx_open | panel opens | G major | - | 0.50 s | -17.0 | -5.9 | - | 0 |
| sfx_close | panel closes | G major | - | 0.42 s | -17.6 | -7.4 | - | 0 |
| sfx_coin | small collect | G major | - | 0.50 s | -15.5 | -5.6 | - | 0 |
| sfx_coins | big collect | G major | - | 1.30 s | -14.1 | -5.0 | - | 0 |
| sfx_feed | feeding a Wildling | G major | - | 0.55 s | -16.3 | -3.3 | - | 0 |
| sfx_grow | stage up | G major | - | 1.10 s | -14.9 | -4.6 | - | 0 |
| sfx_evolve | evolution (hit at 1.0 s) | G major | - | 3.60 s | -17.4 | -2.3 | - | 0 |
| sfx_discover | new Codex entry | G major | - | 2.40 s | -16.1 | -4.4 | - | 0 |
| sfx_mutation | mutation revealed | G major | - | 2.20 s | -14.5 | -3.7 | - | 0 |
| sfx_plant | planting | G major | - | 0.60 s | -15.6 | -4.6 | - | 0 |
| sfx_gather | gathering | G major | - | 0.40 s | - | -6.7 | - | 0 |
| sfx_alarm | your nest is being robbed | G major | - | 1.30 s | -12.5 | -6.3 | - | 0 |
| sfx_steal | steal completed | G major | - | 1.20 s | -14.0 | -2.4 | - | 0 |
| sfx_recovered | Wildling recovered | G major | - | 1.60 s | -13.7 | -4.9 | - | 0 |
| sfx_unlock | biome or rune unlocked | G major | - | 2.60 s | -14.4 | -2.8 | - | 0 |
| sfx_error | refused action | G major | - | 0.40 s | - | -6.8 | - | 0 |
| sfx_quest | quest done | G major | - | 1.80 s | -15.1 | -4.4 | - | 0 |
| sfx_event | event starts | G major | - | 2.40 s | -14.4 | -4.4 | - | 0 |
| sfx_hit | event target hit | G major | - | 0.35 s | - | -4.8 | - | 0 |
| sfx_travel | portal | G major | - | 1.10 s | -15.2 | -5.5 | - | 0 |
| sfx_shield | shield up | G major | - | 1.30 s | -17.9 | -5.4 | - | 0 |
