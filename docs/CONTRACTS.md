# Contracts between systems

Every lane codes against this page. Change it only through the Game Director.

## Rules
- The server owns all state. Clients send intents (`Shared/Net.luau`), never amounts or results.
- Wildlings are **data on the server and visuals on the client**. The server never builds creature models.
- Pure rules live in `Shared/Logic`, lists in `Shared/Config`. No magic numbers in services.
- Text shown to players is a Locale key. Each lane owns one file in `Shared/Locale/`: `Core` (director), `Server`, `World`, `UI`, `Fx`.
- Luau `--!strict` when practical, tabs, `game:GetService`, `task.*`, no `wait/spawn`, no deprecated APIs.
- Every connection made per player/instance is disconnected when that player/instance goes away.

## Profile (server), and the public snapshot sent with `State(key, value)`
Snapshot = every key below except `purchases`, `version`. Sent whole key by whole key, only when it changed (coalesced, max 10 Hz).
```
coins, gems: number                 income: number (derived, coins/s)      pot: number (uncollected coins)
items:     { [itemId]: number }     capacity: number (derived)
gifted:    { [itemId]: number }     -- how many of `items` came from Robux baskets: usable, never sellable
eggs:      { [spotId]: { position, area, rarity } } -- derived: the wild eggs of this player; the species stays on the server
seeds:     { [uid]: { uid, species, stats = {vigor,heart,guile}, wild: boolean } }   -- the eggs in the bag ("egg" in every player text)
creatures: { [uid]: Growth.Creature }              -- owned, in nests or in the den
slots:     { ["1".."12"]: uid }                    -- active nests
away:      { [uid]: unixTime }                     -- stolen, walking home, back at that time
upgrades:  { [upgradeId]: level }   biomes: { [biomeId or areaId]: true }    runes: { [runeId]: true }
codex:     { ["Species:form"]: true }              -- plus ["mutation:<id>"]
stats:     { [statId]: number }     -- fed collected planted gathered adults evolved stageUps discovered stealAttempts stolen
                                    -- defended kudosGiven kudosReceived eventPoints runes lifetimeCoins playtime trades
quests:    { tutorial: number (index, 7 = done), tutorialBase: number, daily: {day, list}, weekly: {week, list} }
             list = { { id, base: number, claimed: boolean } }     progress = stats[stat] - base
achievements: { [id]: number }      -- tiers claimed
cosmetics: { owned: {[id]:true}, trail: id?, aura: id?, theme: id?, decor: {["1".."6"]: id} }
passes:    { [passKey]: true } (derived)           settings: { music, sfx: "0".."10", shake, trades: "on"|"off", lang: "auto"|"es"|"en" }
shield:    { until: unixTime, ready: unixTime }    kudos: number (left today)
```

## World instances
`Workspace.Map` (built by `build/`, saved to `assets/Map.rbxm`): `Lobby`, `Forest`, `Desert`, `Frost`, `Arena`, `Secret`, `Sky`.
`Workspace.Islands` (created by the server): `Island1..8`, clones of `ServerStorage.Assets.IslandTemplate` pivoted to `World.islandCFrame(i)`.

Island template: Model, PrimaryPart `Origin` (invisible, ground top = Origin.Y, front -Z faces the lobby), containing
| Name | What |
|---|---|
| `Slots/Slot1..12` | invisible anchor Parts, CanCollide off, at the nest top centre; front -Z towards the path |
| `Nests/Nest1..12` | visible nest Models; the server parents only unlocked ones |
| `TreeSpot` | anchor. World Tree models `ServerStorage.Assets.WorldTree1..5` go here (tier = 1 + level // 10) |
| `Gate` | invisible trigger at the bridge head: a thief must reach **their own** island's Gate |
| `Shield` | dome/ring part(s), attribute-free, toggled by the client from attribute `ShieldUntil` |
| `CollectPad`, `SpawnPad`, `UpgradeBoard`, `KudosBox`, `NameSign` (BillboardGui/SurfaceGui with TextLabel `Label`) | |
| `Decor/Decor1..6` | anchors for `ServerStorage.Assets.Decor.<cosmeticId>` models |

Island attributes (server -> everyone): `OwnerId` (0 = free), `OwnerName`, `ShieldUntil` (server time), `Kudos`, `TreeLevel`, `Theme`, `Aura`, `Income`.
Slot attributes: `Uid`, `Species`, `Stage`, `Form`, `Mutation`, `Progress` (0..1), `Status` = `home` | `held` (being lifted) | `away`; `Uid` = "" when empty.
Player attributes: `Island` (index), `Carrying` = "Species|Stage|Form|Mutation" or "", `CarryUntil`, `Trail`, `Vip`, `Reputation`, `Protected` (new player).

### Tags (CollectionService) in the map
| Tag | Attributes | Used by |
|---|---|---|
| `ResourceNode` | `Kind` (Config/Nodes id), `NodeId` (unique), on a Model with PrimaryPart. Parts with attribute `Fruit = true` hide during cooldown | gather |
| `Portal` | `To` (lobby/home/biome id), part players walk into | travel |
| `Stand` | `Panel` (map, market, cosmetics, boards, trade, upgrades, altar, quests), part near the counter | opens a panel |
| `EggSpot` | Attachment named with its unique spot id, about 14 per area | wild eggs |
| `Rune` | `RuneId` (forest/desert/frost), hidden collectible | secret biome |
| `LocKey` | `LocKey` on a TextLabel; the client fills the text | signs |
| `Ambient` | `Anim` = Spin, Bob, Sway, Pulse, Flow; `Speed`, `Amount` | client ambience |
| `EventSpot` | `Zone` (lobby/forest/arena), many invisible points | events |
| `BossSpot` | arena centre | boss |
| `Glow` | light sources (PointLight parent), culled on low quality | client |

## Creature models
`ReplicatedStorage.Assets.Creatures.<SpeciesId>`: Model, PrimaryPart `Root` (invisible, bottom centre at the feet, facing -Z), adult size about 5 studs tall, <= 60 parts.
Part attributes: `Limb` = Body, Head, ArmL, ArmR, LegFL, LegFR, LegBL, LegBR, EarL, EarR, WingL, WingR, Tail, Extra;
`Role` = Primary, Secondary, Accent, Eye, Glow; `MinStage` 1..4 (parts that appear with growth; 4 = evolved only).
`Shared/Visual/CreatureModel.luau`: `build(species, stage, form, mutation) -> Model` (cloned, recoloured, scaled, Anchored, no collisions).
`Client/Controllers/CreatureController.luau` renders every occupied slot + carried Wildlings and animates them (distance-throttled).

## Net
`Shared/Net.luau` lists every request. `ReplicatedStorage.Remotes` holds one RemoteFunction per action and one RemoteEvent per server event, created by the server.
Reply `{ ok, err, data }`. `err` is a Locale key `err_*`. Client wrapper: `Client/Remote.luau` -> `Remote.call(action, ...)`, `Remote.on(event, fn)`.
`Client/Store.luau`: `Store.get(key)`, `Store.changed(key, fn) -> disconnect` (fires at once when the value exists).

`UnlockBiome(id)` takes a biome or an area id (`Config/World.Areas`; areas open in order). `PickEgg(spotId) -> { species }`, `SellEgg(uid)`.
Action data: `StealBegin -> { seconds }`; `Travel -> {}` (server moves the character); `Gather -> { items = {[id]=n}, seed = species?, cooldown }`;
`Feed -> { eaten, stageUps, stage }`; `Evolve -> { form, share }`; `Plant -> { mutation = nil }` (revealed at Young);
`GetBoards -> { coins = {{name, value}}, codex = {...}, defended = {...} }`.

`Fx(name, payload)`: `StageUp {island, slot, stage}`, `Evolve {island, slot, species, form}`, `Mutation {island, slot, mutation}`, `Collect {amount}`,
`StealStart {island, slot, thief}`, `StealDone {thief, victim, species}`, `Recovered {thief, by, species}`, `Unlock {biome}`, `Rune {id}`, `Fireworks {}`, `QuestDone {id}`, `Discover {species, form}`,
`EventHit {id, position}`, `Kudos {from}`.

`Event(state)`: `{ id, endsAt, zone, phase = "warning"|"active", targets = {[id]: {position, kind}}?, hp?, maxHp?, points? }`. Targets are drawn by the client; players hit them with `EventAction(targetId)`; the server checks distance.

`Trade(session)`: `{ with = {id, name}, mine = {uids}, theirs = {creature...}, myReady, theirReady, locksAt? }`.

Notify args may be Locale keys (`species_*`, `quest_*`, `item_*`...): `Locale.t` translates them.
Trade requests arrive as `Notify("info", "toast_trade_request", { name, userId, seconds })`; the client answers with `TradeRespond(player, bool)`.
Names are `<kind>_<id>`, descriptions `<kind>_desc_<id>` (upgrade, achievement, product, pass, cosmetic); quest and achievement texts use `{goal}`.
Helpers: `Profiles.addSeed`, `Replicator.{notify, notifyAll, fx, fxAll, eventState, derive, observe}`, `SocialService.hasFriend`, `AnalyticsService.custom`. `onLoad` must not yield.

## File ownership
| Lane | Owns |
|---|---|
| Director | `src/shared/{Config,Logic,Net,Format,Locale/init,Locale/Core}`, `docs/`, `tools/check.sh`, `default.project.json` |
| Server core | `src/server/{Main.server,Profiles,Dispatcher,Replicator}.luau`, `src/server/Services/{Shop,Trade,Social,Quests,Monetization,Boards,Analytics}Service.luau`, `src/shared/Locale/Server.luau`, `tests/core.spec.luau` |
| Gameplay | `src/server/Services/{Island,Creature,Gather,Biome,Steal,Event}Service.luau`, `src/server/Events/`, `tests/gameplay.spec.luau` |
| World | `build/world/**`, `build/lib/**`, `assets/{Map,ServerAssets,Lighting}.rbxm`, `src/shared/Locale/World.luau` |
| Creatures | `build/creatures/**`, `assets/Creatures.rbxm`, `src/shared/Visual/**`, `src/client/Controllers/CreatureController.luau` |
| UI | `src/client/{Remote,Store}.luau`, `src/client/UI/**`, `src/shared/Locale/UI.luau`, `tools/ui_*`, `tests/ui.spec.luau` |
| FX + audio | `src/client/Controllers/{Fx,Audio,Ambient,Interaction,Event,Carry,Guide}Controller.luau`, `src/client/Fx/**`, `src/client/Main.client.luau`, `assets/audio/**`, `build/audio/**`, `src/shared/Locale/Fx.luau` |

## Service shape
Every server service is a ModuleScript returning `{ init = fn?, start = fn?, actions = { [NetAction] = fn(player, profile, ...) -> (ok: boolean, errOrData: any) }?, onLoad = fn(player, profile)?, onLeave = fn(player, profile)? }`.
`Main.server.luau` requires all, calls `init`, registers `actions` with the Dispatcher, calls `start`. Controllers on the client: `{ start = fn }`, loaded by `Main.client.luau`.
`Profiles.get(player) -> profile?`; after changing a key call `Replicator.touch(player, "coins")`. Counters: `QuestsService.bump(player, statId, n)`.
Coins only through `Profiles.earn(player, amount, source)` / `Profiles.spend(player, amount, sink) -> boolean`; items through `Profiles.addItem(player, id, n) -> added` / `Profiles.takeItem(player, id, n) -> boolean`.
