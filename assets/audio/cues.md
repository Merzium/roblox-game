# Cue sheet

Synthesised from code, no samples: `python3 build/audio/synth.py` then `python3 build/audio/check.py` (writes this file).
One family: G major / E minor, 96 BPM, the arena at 128 (4:3). Every track quotes the lobby motif D-G-A-B.
**Id 0 = not uploaded.** Upload each file in the Creator Dashboard (39 uploads), then put the ids in `src/client/Fx/SoundIds.luau`.
Until then SFX fall back to Roblox's built-in sounds and music stays silent.

| File | Use | Key | BPM | Length | LUFS | True peak dBFS | Loop seam | Asset id |
|---|---|---|---|---|---|---|---|---|
| music_lobby | The Threshold, main theme | E minor | 96 | 32 bars, 80.0 s, loop | -18.0 | -4.4 | step 0.02, click +0.3 dB | 0 |
| music_home | player sanctuaries, calm | G major | 96 | 24 bars, 60.0 s, loop | -18.0 | -2.8 | step 0.02, click -15.2 dB | 0 |
| music_forest | Whispering Ruins, exploring | E dorian | 96 | 24 bars, 60.0 s, loop | -18.0 | -4.0 | step 0.10, click -37.1 dB | 0 |
| music_desert | Ashen Abyss | E phrygian dominant | 96 | 24 bars, 60.0 s, loop | -18.0 | -4.3 | step 0.03, click -31.9 dB | 0 |
| music_frost | Celestial Spires and The Void | E minor / C lydian | 96 | 24 bars, 60.0 s, loop | -18.0 | -3.9 | step 0.03, click -27.2 dB | 0 |
| music_arena | Eclipse Colosseum and world events | E minor | 128 | 32 bars, 60.0 s, loop | -18.0 | -3.3 | step 0.00, click -21.3 dB | 0 |
| sfx_click | any button | E minor | - | 0.13 s | - | -2.3 | - | 0 |
| sfx_open | panel opens | E minor | - | 0.50 s | -17.0 | -5.9 | - | 0 |
| sfx_close | panel closes | E minor | - | 0.42 s | -17.6 | -7.4 | - | 0 |
| sfx_coin | small collect | E minor | - | 0.50 s | -15.5 | -5.6 | - | 0 |
| sfx_coins | big collect | E minor | - | 1.30 s | -14.1 | -5.0 | - | 0 |
| sfx_feed | not used | E minor | - | 0.55 s | -16.3 | -3.3 | - | 0 |
| sfx_grow | placed or stage up | E minor | - | 1.10 s | -14.9 | -4.6 | - | 0 |
| sfx_evolve | evolution (hit at 1.0 s) | E minor | - | 3.60 s | -17.4 | -2.3 | - | 0 |
| sfx_discover | rare find, new collection entry | E minor | - | 2.40 s | -16.1 | -4.4 | - | 0 |
| sfx_mutation | new look of an entity | E minor | - | 2.20 s | -14.5 | -3.7 | - | 0 |
| sfx_plant | planting | E minor | - | 0.60 s | -15.6 | -4.6 | - | 0 |
| sfx_gather | gathering | E minor | - | 0.40 s | - | -6.7 | - | 0 |
| sfx_alarm | your sanctuary is being robbed | E minor | - | 1.30 s | -12.5 | -6.3 | - | 0 |
| sfx_steal | steal completed | E minor | - | 1.20 s | -14.0 | -2.4 | - | 0 |
| sfx_recovered | entity recovered | E minor | - | 1.60 s | -13.7 | -4.9 | - | 0 |
| sfx_unlock | area or land unlocked | E minor | - | 2.60 s | -14.4 | -2.8 | - | 0 |
| sfx_error | refused action | E minor | - | 0.40 s | - | -6.8 | - | 0 |
| sfx_quest | quest done | E minor | - | 1.80 s | -15.1 | -4.4 | - | 0 |
| sfx_event | event starts | E minor | - | 2.40 s | -14.4 | -4.4 | - | 0 |
| sfx_hit | event target hit | E minor | - | 0.35 s | - | -4.8 | - | 0 |
| sfx_travel | portal | E minor | - | 1.10 s | -15.2 | -5.5 | - | 0 |
| sfx_shield | shield up | E minor | - | 1.30 s | -17.9 | -5.4 | - | 0 |
| sfx_absorb | picking up: the entity spirals into the player | E minor | - | 1.00 s | -15.8 | -6.1 | - | 0 |
| sfx_reveal | entrance: Legendary, Mythic | E minor | - | 2.80 s | -14.7 | -3.6 | - | 0 |
| sfx_reveal_divine | entrance: Divine, Celestial | E minor | - | 3.60 s | -16.4 | -7.3 | - | 0 |
| sfx_reveal_forbidden | entrance: Forbidden | E minor | - | 3.40 s | -19.6 | -3.8 | - | 0 |
| sfx_reveal_secret | entrance: Secret (light breaks at 1.6 s) | E minor | - | 5.60 s | -19.7 | -2.8 | - | 0 |
| sfx_voice_infernal | voice of infernal entities | E minor | - | 1.10 s | -17.1 | -1.9 | - | 0 |
| sfx_voice_celestial | voice of celestial entities | E minor | - | 1.30 s | -18.1 | -8.1 | - | 0 |
| sfx_voice_void | voice of void entities | E minor | - | 1.30 s | -18.1 | -10.7 | - | 0 |
| sfx_voice_ancient | voice of ancient entities | E minor | - | 1.10 s | -19.6 | -8.7 | - | 0 |
| sfx_voice_machine | voice of machine entities | E minor | - | 0.92 s | -18.4 | -6.1 | - | 0 |
| sfx_voice_nightmare | voice of nightmare entities | E minor | - | 1.20 s | -16.9 | -8.7 | - | 0 |
| sfx_dash | power: dash | E minor | - | 0.50 s | -13.9 | -4.3 | - | 0 |
| sfx_leap | power: second jump | E minor | - | 0.45 s | -15.3 | -6.3 | - | 0 |
| sfx_glide | power: wind of the glide (loops) | E minor | - | 3.00 s | -19.6 | -8.7 | - | 0 |
| sfx_sense | power: sense | E minor | - | 2.00 s | -18.7 | -7.2 | - | 0 |
| sfx_veil | power: veil | E minor | - | 1.30 s | -16.1 | -5.4 | - | 0 |
| sfx_hop | an entity jumps away | E minor | - | 0.45 s | -18.6 | -7.0 | - | 0 |
| sfx_warn | about to jump or to look | E minor | - | 0.40 s | -12.6 | -6.1 | - | 0 |
| sfx_stones | the seal rises | E minor | - | 1.10 s | -17.4 | -7.7 | - | 0 |
| sfx_seal1 | first stone lit | E minor | - | 1.20 s | -20.7 | -8.7 | - | 0 |
| sfx_seal2 | second stone | E minor | - | 1.20 s | -20.6 | -9.1 | - | 0 |
| sfx_seal3 | third stone; further ones play it higher | E minor | - | 1.20 s | -20.9 | -8.8 | - | 0 |
| sfx_lost | too late: seal or trial | E minor | - | 0.92 s | -17.6 | -6.4 | - | 0 |
| sfx_tick | last seconds; power not ready | E minor | - | 0.12 s | - | -5.0 | - | 0 |
| sfx_eye | the eye opens | E minor | - | 0.90 s | -14.9 | -4.4 | - | 0 |
| sfx_seen | caught by the eye | E minor | - | 1.00 s | -14.5 | -6.1 | - | 0 |
| sfx_won | an entity is won | E minor | - | 1.70 s | -15.0 | -4.9 | - | 0 |
| sfx_chest | chest opens | E minor | - | 1.50 s | -14.8 | -4.5 | - | 0 |
| sfx_memory | memory found | E minor | - | 3.00 s | -16.0 | -6.6 | - | 0 |
| sfx_memory_call | song of a memory nearby | E minor | - | 1.50 s | -18.9 | -9.4 | - | 0 |
| sfx_ring | trial ring (pitch climbs) | E minor | - | 0.92 s | -17.5 | -7.6 | - | 0 |
| sfx_medal | trial finished | E minor | - | 2.60 s | -14.2 | -2.8 | - | 0 |
| sfx_level | player level | E minor | - | 1.70 s | -15.3 | -4.7 | - | 0 |
| sfx_rank | new look of the player | E minor | - | 3.00 s | -15.0 | -3.4 | - | 0 |
| sfx_power | new power | E minor | - | 2.20 s | -18.3 | -4.2 | - | 0 |
| sfx_pick | picking up (pitch climbs with the chain) | E minor | - | 0.40 s | - | -6.9 | - | 0 |
| sfx_heart | heartbeat of a thief | E minor | - | 0.50 s | -20.7 | -7.8 | - | 0 |
| sfx_land | landing | E minor | - | 0.30 s | - | -7.5 | - | 0 |
