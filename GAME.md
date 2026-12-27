# GROW & STEAL

**Pitch:** Gather supernatural entities across floating dimensions, enthrone them in your sanctuary, and carry off everyone else's.
**Core loop:** explore -> win or pick up -> carry to the sanctuary -> place -> earn -> improve -> steal -> repeat.
**Style:** dusk universe of floating islands, celestial temples, ember abysses, ancient ruins and a black-sun void. Entities and landmarks sculpted in Blender over a stud world. Interface in obsidian and gold.
**Languages:** es, en · **Studio place:** not created yet · **Place id / Universe id:** pending (needs the owner)

## What makes it its own
1. **45 original entities, 10 rarities, 6 origins** (Infernal, Celestial, Void, Ancient, Machine, Nightmare). Each has its own body, movement, aura and voice; the rarer it is, the bigger its entrance (`UI/Reveal.luau`).
2. **Resonance.** Entities of the same origin strengthen each other, so what you place together is a decision, not only a race for rarity.
3. **Stealing gives an Echo.** The thief gets a copy marked as an echo; the original walks home after 3 minutes. Nobody ever loses progress.
4. **The sanctuary grows for real:** new floating lands, defences, a tree of five sizes, and themes that repaint all of it.

5. **Entities test you.** Restless ones jump away, sealed ones need their stones lit in time, watching ones only let you move while the eye is shut (`Config/Tempers`). Calm ones are picked up at once.
6. **The player grows too:** 40 levels, 7 ranks that float around the character, five powers (dash, double jump, sixth sense, glide, veil) and 12 free talents.
7. **A world with secrets:** chests, 23 hidden memories that uncover a picture, a ring race in each land, lookouts. There is always one job on screen, and it pays by itself.

## Decisions
- No paid randomness. Robux buys fixed contents: storage, looks, and gems that only buy looks. Nothing sold gives entities, coins, odds or help with stealing (a test in `security.spec` guards it).
- No timers in the shop, no limited stock, no login streaks. Offline earnings are a capped bonus and nobody can be robbed while offline.
- Every entity can be found by free players, Secret ones included; their odds are published on the map.
- Entities are data on the server and visuals on the client: cheap on phones, nothing to exploit.
- Models are made with real Blender (`build/blender`, one script per model) and travel inside the place as data: the client rebuilds them with EditableMesh, so nothing has to be uploaded. Without the "Mesh / Image APIs" permission every model falls back to its version in Parts.
- The gift of the day is a choice of three visible things, with no streak to lose.
- No cross-like or real religious symbols, no gore. Violet belongs to the Void.
- Classic stud surfaces first, with a MaterialVariant texture as the fallback (docs/LAUNCH.md): whether Roblox still draws the classic ones is unconfirmed.
- Light turned down after the owner's report of glare; still to be confirmed with a new Studio screenshot.
- Figma was not connected, so the interface was designed in code. `docs/figma/*.svg` are the real screens with named layers, ready to drag into Figma.
- Old names in code: "forest / desert / frost" are now Whispering Ruins, Ashen Abyss and Celestial Spires; "object" and "creature" are entities; "island" is a sanctuary.

## Pacing
`lune run tests/economy_sim` (free player, playing alone): see docs/QA.md.

## Phases
| Phase | Status |
|---|---|
| Entities, world, interface, effects, economy, shop | done in code, checked headless (docs/QA.md) |
| Look, light, sound and phone speed in real Roblox | waiting for a first run in Studio |
| Release | waiting on the owner: docs/LAUNCH.md |
