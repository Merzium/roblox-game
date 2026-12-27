# Contracts between systems

Every lane codes against this page. Change it only through the Game Director.

## Rules
- The server owns all state. Clients send intents (`Shared/Net.luau`), never amounts or results.
- Objects are **data on the server and visuals on the client**. The server never builds their models. In code an owned object is a "creature", its pedestal a "slot" and the plot an "island".
- A found object belongs to **nobody** until it is put down in a plot. Losing it on the way never costs saved progress.
- Pure rules live in `Shared/Logic`, lists in `Shared/Config`. No magic numbers in services.
- Text shown to players is a Locale key. Each lane owns one file in `Shared/Locale/`: `Core` (director), `Server`, `World`, `UI`, `Fx`.
- Luau `--!strict` when practical, tabs, `game:GetService`, `task.*`, no `wait/spawn`, no deprecated APIs.
- Every connection made per player/instance is disconnected when that player/instance goes away.

## Profile (server), and the public snapshot sent with `State(key, value)`
Snapshot = every key below except `purchases`, `version`. Sent whole key by whole key, only when it changed (coalesced, max 10 Hz).
```
coins, gems: number                 income: number (derived, coins/s)      pot: number (uncollected coins)
creatures: { [uid]: Economy.Object }                -- uid, species, level, mutation, locked, echo; on a pedestal or in storage
slots:     { ["1".."24"]: uid }                    -- pedestals; 1..22 open with land, 23 and 24 with rebirths
away:      { [uid]: unixTime }                     -- stolen, back at that time
upgrades:  { [upgradeId]: level }   biomes: { [biomeId or areaId]: true }    runes: { [runeId]: true }
codex:     { ["Species:mutation"]: true }
stats:     { [statId]: number }     -- picked placed collected leveled expanded rares discovered stealAttempts stolen snatched defended
                                    -- kudosGiven kudosReceived eventPoints runes rebirths lifetimeCoins playtime trades
quests:    { tutorial: number (index into Quests.tutorial, #Quests.tutorial + 1 = done; its steps pay by themselves), tutorialBase: number, daily: {day, list}, weekly: {week, list} }
             list = { { id, base: number, claimed: boolean } }     progress = stats[stat] - base
achievements: { [id]: number }      -- tiers claimed
cosmetics: { owned: {[id]:true}, trail: id?, aura: id?, theme: id?, arrival: id?, decor: {["1".."6"]: id} }
passes:    { [passKey]: true } (derived)           settings: { music, sfx: "0".."10", shake, trades: "on"|"off", lang: "auto"|"es"|"en" }
shield:    { until: unixTime, ready: unixTime }    kudos: number (left today)
```

Growth keys (Config/Keeper, Secrets, Trials, Tasks):
```
xp: number                          -- Keeper.progress(xp) -> level, xp in it, xp it asks for
talents: { [talentId]: points }     fragments: { ["forest3"]: true }       trials: { [trialId]: { best, medal, paid } }
task: { id, base, goal, count, big: boolean }     -- the job on the HUD; progress = stats[task.stat] - base; id "" during the tutorial
                                    -- Tasks.reward(task, income, haggle) -> coins, gems, xp is what it pays
gift: number (unix day of the last one)      charm: number (lucky finds left)
stats also: tamed chests fragments trials tasks powers
```

## Adventure (challenges, powers, secrets)
Everything is decided by the server from positions it sees; clients only draw it.
- **Drops** gain attributes: `Temper` ("" calm | restless | sealed | watching), `Tier` 1..4, `Phase` (number), `Won` (user id, 0 = nobody), `WonUntil` (server time).
  restless: `Hops` left, `HopAt` (server time of its next jump, 0 = calm now), and `Position` changes when it jumps. sealed: `Stones` (how many), `Lit` (bit mask, bit i-1 = stone i), `SealEnd` (server time, 0 = nobody started); stone places = `Tempers.stone(Position, i, Stones, Phase)`.
  watching: open eye = `Tempers.looking(serverTime, Phase, Tier)`; seen = it moves to another spot. Not won yet -> `PickUp` answers `err_untamed`; won by another -> `err_not_yours`.
- `ReplicatedStorage.Secrets`: one Configuration per chest: `Chest` (Config/Secrets id), `Zone`, `Area`, `Position`, `Yaw`.
- **Player attributes**: `Level`, `Rank` (1..7), `Chain`, `ChainUntil` (server time), `Veil` (server time until), `Trial` ("" or id), `TrialRing` (next ring, 1-based; 0 = countdown), `TrialStart` (server time the clock starts).
- **Replies**: `OpenChest -> { coins, gems, xp }`, `TakeFragment -> { zone, found, total }`, `UsePower -> { cooldown }`, `StartTrial -> { starts, rings }`, `ClaimGift -> { id, coins?, gems?, finds? }`, `SpendTalent -> { points }`.
- **Fx**: `Xp {amount, chain, at?}`, `KeeperLevel {level, rank, rankUp, powers = {ids}}` (to the player) and `KeeperUp {player, level}` (to all), `Won {id, position, temper, species}`, `Hop {id, from, to}`, `Seal {id, stone, lit, stones}`, `SealLost {id}`, `Seen {id, position}`,
  `Chest {chest, position, coins, gems}`, `Fragment {id, zone, found, total, complete}`, `TrialRing {id, ring, rings}`, `TrialDone {id, time, medal, best, first}`, `TrialLost {id}`, `Power {player, id}` (to the others), `TaskDone {id, coins, gems, xp}`.
- Server API: `KeeperService.xp(player, kind, amount, at?)`, `.level(player)`, `.talent(player, id) -> share`, `.veiled(player)`; `EventService.current() -> run?`; `TaskService`, `GiftService`, `TemperService`, `SecretsService`, `TrialService`.
- XP is given by `KeeperService.xp` where the thing happens, or by `XpService`, which listens to catches, counters (`QuestsService.bump`) and new zones. Jobs, talents and the gift start after the tutorial or level 2 (`err_tutorial`, `err_no_points`).
- Economy with talents (all optional, the pure defaults are as before): `levelCost(o, thrift?)`, `offlineCoins(income, seconds, slumber?)`, `Boosts.yield` and `Boosts.memories = Economy.memories(fragments)`. Client and server must pass the same.
- `ProfileSchema.VERSION` 2: a profile without a known version counts as 1 and its tutorial step is moved once to the new list.
- **Map tags**: `ChestSpot` (Attachment; its LookVector = front of the chest; at least 9 per zone lobby/forest/desert/frost, at least a third of them up high or out of sight), `Fragment` (invisible anchored Part, attribute `FragmentId`), `TrialAltar` (Model with PrimaryPart, `TrialId`), `TrialRing` (invisible Part whose -Z is the way through; `TrialId`, `Order` 1..n, n = 9..12), `Vista` (Part at a lookout; `Name` = Locale key; first visit is celebrated by the client).
- **MeshProp** (Model): PrimaryPart `Root`, attributes `Mesh` (file in assets/meshes) and `MeshScale`, child Model `Fallback` (the same thing in Parts, no collisions) and invisible collider Parts. `Fx/MeshProps` swaps Fallback for the sculpted mesh.

## World instances
`Workspace.Map` (built by `build/`, saved to `assets/Map.rbxm`): `Lobby`, `Forest`, `Desert`, `Frost`, `Arena`, `Secret`, `Sky`.
`Workspace.Islands` (created by the server): `Island1..8`, clones of `ServerStorage.Assets.IslandTemplate` pivoted to `World.islandCFrame(i)`.

Island template: Model, PrimaryPart `Origin` (invisible, ground top = Origin.Y, front -Z faces the lobby), containing
| Name | What |
|---|---|
| `Slots/Slot1..24` | invisible anchor Parts, CanCollide off, at the pedestal top centre; front -Z towards the path |
| `Nests/Nest1..24` | visible pedestal Models; the server parents only unlocked ones |
| `Lands/Land1..4`, `Fences/Fence1..3`, `Alarms/Alarm1..3` | pieces that appear with those upgrades: the plot grows |
| `TreeSpot` | anchor. World Tree models `ServerStorage.Assets.WorldTree1..5` go here (tier = 1 + level // 10) |
| `Gate` | invisible trigger at the bridge head: a thief must reach **their own** island's Gate |
| `Shield` | dome/ring part(s), attribute-free, toggled by the client from attribute `ShieldUntil` |
| `CollectPad`, `SpawnPad`, `UpgradeBoard`, `KudosBox`, `NameSign` (BillboardGui/SurfaceGui with TextLabel `Label`) | |
| `Decor/Decor1..6` | anchors for `ServerStorage.Assets.Decor.<cosmeticId>` models |

Island attributes (server -> everyone): `OwnerId` (0 = free), `OwnerName`, `ShieldUntil` (server time), `Kudos`, `TreeLevel`, `Land`, `Rebirths`, `Theme`, `Aura`, `Arrival`. The server repaints the island when the theme changes (`Server/PlotTheme.luau`).
Slot attributes: `Uid`, `Species`, `Level`, `Mutation`, `Echo`, `Status` = `home` | `held` (being lifted) | `away`; `Uid` = "" when empty.
Player attributes: `Island` (index), `Carrying` = "Species|Level|Mutation" (several joined with ";") or "", `StolenFrom` (user id; 0 = found on the map), `CarryUntil`, `Trail`, `Vip`, `Reputation`, `Protected` (new player).

`ReplicatedStorage.Drops`: one Configuration per object lying on the map, named with its id: `Species`, `Mutation`, `Area`, `Position`, `Expires`. The client draws the near ones in `Workspace.Objects`.

### Tags (CollectionService) in the map
| Tag | Attributes | Used by |
|---|---|---|
| `Portal` | `To` (lobby/home/biome id), part players walk into | travel |
| `Stand` | `Panel` (boards, quests, rebirth, trade, upgrades), part near the counter | opens a panel |
| `DropSpot` | Attachment; its area comes from its position | where objects appear |
| `Rune` | `RuneId` (forest/desert/frost), hidden collectible | secret biome |
| `LocKey` | `LocKey` on a TextLabel; the client fills the text | signs |
| `Ambient` | `Anim` = Spin, Bob, Sway, Pulse, Flow; `Speed`, `Amount` | client ambience |
| `EventSpot` | `Zone` (lobby/forest/arena), many invisible points | events |
| `BossSpot` | arena centre | boss |
| `Glow` | light sources (PointLight parent), culled on low quality | client |

## Creature models
`ReplicatedStorage.Assets.Creatures.<SpeciesId>`: Model, PrimaryPart `Root` (invisible, bottom centre at the feet, facing -Z), adult size about 5 studs tall, <= 60 parts.
Part attributes: `Limb` = Body, Head, ArmL, ArmR, LegFL, LegFR, LegBL, LegBR, EarL, EarR, WingL, WingR, Tail, Extra;
`Role` = Primary, Secondary, Accent, Eye, Glow; `MinStage` 1..4 (parts that appear at levels 1, 5, 12 and 25: `Balance.STAGE_LEVELS`).
`Shared/Visual/CreatureModel.luau`: `build(species, level, mutation) -> Model` (cloned, recoloured, scaled, Anchored, no collisions).
`Client/Controllers/CreatureController.luau` renders every occupied slot + carried object and animates them (distance-throttled).

## Net
`Shared/Net.luau` lists every request. `ReplicatedStorage.Remotes` holds one RemoteFunction per action and one RemoteEvent per server event, created by the server.
Reply `{ ok, err, data }`. `err` is a Locale key `err_*`. Client wrapper: `Client/Remote.luau` -> `Remote.call(action, ...)`, `Remote.on(event, fn)`.
`Client/Store.luau`: `Store.get(key)`, `Store.changed(key, fn) -> disconnect` (fires at once when the value exists).

`UnlockBiome(id)` takes a biome or an area id (`Config/World.Areas`; areas open in order).
Action data: `PickUp -> { species, mutation }`; `PlaceCarried -> { species, slot }`; `StoreCarried -> { placed, stored }`; `SnatchBegin -> { seconds }`; `LevelUp -> { level }`; `Sell -> { coins }`;
`StealBegin -> { seconds }`; `Travel -> {}` (server moves the character; with found objects in hand only portals work); `Rebirth -> { rebirths }`;
`GetBoards -> { coins = {{name, value}}, plot = {...}, best = {...}, defended = {...} }`.

`Fx(name, payload)`: `Placed {island, slot}`, `LevelUp {island, slot, stage, evolved}`, `Expand {land}`, `Rebirth {island, name}`, `Snatch {by, from, species}`, `Collect {amount}`,
`StealStart {island, slot, thief}`, `StealDone {thief, victim, species}`, `Recovered {thief, by, species}`, `Unlock {biome}`, `Rune {id}`, `Fireworks {}`, `QuestDone {id}`, `Discover {species, mutation, gems}`,
`EventHit {id, position}`, `Kudos {from}`.

`Event(state)`: `{ id, endsAt, zone, phase = "warning"|"active", targets = {[id]: {position, kind}}?, hp?, maxHp?, points? }`. Targets are drawn by the client; players hit them with `EventAction(targetId)`; the server checks distance.

`Trade(session)`: `{ with = {id, name}, mine = {uids}, theirs = {creature...}, myReady, theirReady, locksAt? }`.

Notify args may be Locale keys (`species_*`, `quest_*`...): `Locale.t` translates them.
Trade requests arrive as `Notify("info", "toast_trade_request", { name, userId, seconds })`; the client answers with `TradeRespond(player, bool)`.
Names are `<kind>_<id>`, descriptions `<kind>_desc_<id>` (upgrade, achievement, product, pass, cosmetic); quest and achievement texts use `{goal}`.
Helpers: `CreatureService.give`, `DropService.add`, `Replicator.{notify, notifyAll, fx, fxAll, eventState, derive, observe}`, `SocialService.hasFriend`, `AnalyticsService.custom`. `onLoad` must not yield.

## Lanes of the overhaul
Shared configs (`Keeper, Tempers, Secrets, Trials, Tasks`), `Net`, `ProfileSchema`, `Visual/MeshLibrary`, `Fx/MeshProps`, `build/blender/{forge,run}.py`, `tests/{harness,mesh.spec}.luau`: director. Ask before changing a name or a signature; tuning numbers is fine for the lane that owns the system.
| Lane | Owns |
|---|---|
| Gameplay | `Services/{Temper,Secrets,Trial,Drop,Carry,Biome,Event,Steal}Service.luau`, power checks in `Services/PowerService.luau`, `Locale/Adventure.luau`, `tests/adventure.spec.luau`, `tests/gameplay.spec.luau` |
| Progression | `Services/{Keeper,Task,Gift,Quests,Creature,Plot}Service.luau`, `Config/{Quests,Achievements,Balance}.luau`, `Logic/Economy.luau`, `Locale/Keeper.luau`, `tests/{progress,core}.spec.luau`, `tests/economy_sim.luau` |
| Sculptors | `build/blender/creatures/<their file>.py`, `build/blender/props/*.py`, and what they generate in `assets/{meshes,blender}` |
| Map | `build/world/**`, `build/lib/**`, `assets/{Map,ServerAssets,Lighting}.rbxm`, `Locale/World.luau` |
| UI | `src/client/UI/**`, `Locale/UI.luau`, `tools/ui_*`, `tests/ui.spec.luau` |
| Motion | `src/client/Controllers/**`, `src/client/Fx/**` (but MeshProps), `build/audio/**`, `assets/audio/**`, `Locale/Fx.luau`, `tests/client.spec.luau` |

## File ownership
| Lane | Owns |
|---|---|
| Director | `src/shared/{Config,Logic,Net,Format,Locale/init,Locale/Core}`, `docs/`, `tools/check.sh`, `default.project.json` |
| Server core | `src/server/{Main.server,Profiles,Dispatcher,Replicator}.luau`, `src/server/Services/{Shop,Trade,Social,Quests,Monetization,Boards,Analytics}Service.luau`, `src/shared/Locale/Server.luau`, `tests/core.spec.luau` |
| Gameplay | `src/server/Services/{Island,Creature,Plot,Drop,Carry,Biome,Steal,Event}Service.luau`, `src/server/Events/`, `tests/gameplay.spec.luau` |
| World | `build/world/**`, `build/lib/**`, `assets/{Map,ServerAssets,Lighting}.rbxm`, `src/shared/Locale/World.luau` |
| Creatures | `build/creatures/**`, `assets/Creatures.rbxm`, `src/shared/Visual/**`, `src/client/Controllers/CreatureController.luau` |
| UI | `src/client/{Remote,Store}.luau`, `src/client/UI/**`, `src/shared/Locale/UI.luau`, `tools/ui_*`, `tests/ui.spec.luau` |
| FX + audio | `src/client/Controllers/{Fx,Audio,Ambient,Interaction,Event,Drop,Carry,Guide}Controller.luau`, `src/client/Fx/**`, `src/client/Main.client.luau`, `assets/audio/**`, `build/audio/**`, `src/shared/Locale/Fx.luau` |

## Service shape
Every server service is a ModuleScript returning `{ init = fn?, start = fn?, actions = { [NetAction] = fn(player, profile, ...) -> (ok: boolean, errOrData: any) }?, onLoad = fn(player, profile)?, onLeave = fn(player, profile)? }`.
`Main.server.luau` requires all, calls `init`, registers `actions` with the Dispatcher, calls `start`. Controllers on the client: `{ start = fn }`, loaded by `Main.client.luau`.
`Profiles.get(player) -> profile?`; after changing a key call `Replicator.touch(player, "coins")`. Counters: `QuestsService.bump(player, statId, n)`.
Coins only through `Profiles.earn(player, amount, source)` / `Profiles.spend(player, amount, sink) -> boolean`.
