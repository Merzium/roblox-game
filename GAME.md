# GROW & STEAL: WILD WORLDS

**Pitch:** Raise Wildlings on your own floating island. What you feed them decides what they become, and everyone wants to sneak off with yours.
**Core loop:** explore an area -> pick wild eggs and food -> hatch, feed and grow Wildlings -> they earn coins -> evolve, upgrade the island, open the next area. Stealing and defending run on top.
**Style:** stud-style floating islands (studify), palette from `docs/art/reference.webp` · **Languages:** es, en
**Studio place:** not created yet · **Place id / Universe id:** pending (needs the developer)

## Why it is not a clone
1. **You are what you eat.** Evolution is decided by diet, not by luck: 24 species x 6 evolved forms, with a balanced-diet secret form.
2. **Stealing gives an Echo.** The thief gets an Echo Seed of the species plus coins. The Wildling itself walks home after 3 minutes and its owner is compensated. Nobody ever loses progress.
3. **The World Tree.** The income upgrade is a tree that visibly grows on your island.

## Decisions
- 2026-12-25: No paid randomness at all. Robux buys fixed baskets, cosmetics and storage. Eggs are never sold for Robux.
- 2026-12-25: No timers in the shop, no limited stock, no login streaks. Missing a day costs nothing.
- 2026-12-25: Offline earnings are a bonus (50%, up to 4 h). Nothing decays and nobody can be robbed while offline.
- 2026-12-25: Creatures are client-side visuals over server data (cheap on phones, nothing to exploit).
- 2026-12-25: Studify = Parts only, no uploaded meshes, so the place opens complete without asset permissions.
- 2026-12-25: Ruflo registers the 9-role swarm outside the repo; its `init` was not run here because it adds auto-approved permissions, hooks and unscanned mods.
- 2026-12-25: Classic stud surfaces first, with a tileable MaterialVariant texture as the fallback (docs/LAUNCH.md): whether Roblox still draws the classic ones is unconfirmed.
- 2026-12-25: No cross-like or religious-looking symbols anywhere on the map; rune marks are paw prints and diamonds only.
- 2026-12-25: Items bought with Robux can be used but never sold: turning Robux into coins would buy progress.
- 2026-12-25: Wildlings come from wild eggs found on foot, not from a shop (owner's request). 3 biomes x 3 areas, opened in order with coins at a wall or on the map. Eggs are free, private to each player, and their odds are published on the map.
- 2026-12-25: HUD redone after the owner's reference: few big candy buttons, numbers straight on the world, green income pops.
- 2026-12-25: Light turned down after the owner's report of glare (main cause: a near-white ColorShift_Top); to be confirmed with a new Studio screenshot.
- 2026-12-25: In code and saves an egg is still called a "seed", so old saves keep working.
- 2026-12-25: The one-per-player Primordia cannot be stolen, because an Echo would copy it.

## Pacing (tests/economy_sim.luau, free player)
first egg 0.5 min · first adult 0.4 min · first evolution 3 min · 2nd area 5 min · 3rd area 11 min · desert 17 min · epic 29 min · frost ~1.6 h · legendary 4.6 h · 12 nests ~28 h

## Phases
| Phase | Status |
|---|---|
| 1 Audit + toolchain | done |
| 2 Design, economy, contracts | done |
| 3 Development | done |
| 4 Integration | done: 195 headless tests, types and build pass |
| 5 Polish | first pass done on renders; needs a pass in Studio |
| 6 QA | headless done (docs/QA.md); Studio, phone and real players pending |
| 7 Release | waiting on the owner: docs/LAUNCH.md |
