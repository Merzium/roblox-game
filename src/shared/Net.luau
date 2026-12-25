--!strict
-- The whole client <-> server surface. Every request is a RemoteFunction validated by the server
-- Dispatcher against `args` (type names below) and throttled to `rate` calls per second.
-- Reply is always { ok: boolean, err: string?, data: any? }; err is a Locale key.
--   uid: string <= 40 chars | id: string <= 32 | count: integer 1..999 | slot: integer 1..12
--   player: Player in this server | bool | word: string <= 16 | key: string <= 24
export type Action = { args: { string }, rate: number }

local actions: { [string]: Action } = {
	-- island + Wildlings
	Plant = { args = { "uid", "slot" }, rate = 4 }, -- seed uid -> nest
	Place = { args = { "uid", "slot" }, rate = 4 }, -- den Wildling -> nest
	Store = { args = { "slot" }, rate = 4 }, -- nest -> den
	Feed = { args = { "slot", "id", "count" }, rate = 8 },
	Evolve = { args = { "slot" }, rate = 2 },
	Release = { args = { "uid" }, rate = 4 }, -- den Wildling -> coins
	SetLocked = { args = { "uid", "bool" }, rate = 4 },
	Collect = { args = {}, rate = 3 },
	BuyUpgrade = { args = { "id" }, rate = 5 },
	RaiseShield = { args = {}, rate = 1 },
	-- world
	Gather = { args = { "id" }, rate = 6 }, -- node id (attribute NodeId)
	Travel = { args = { "id" }, rate = 1 }, -- lobby | home | biome id
	PickEgg = { args = { "id" }, rate = 6 }, -- key of the "eggs" state
	UnlockBiome = { args = { "id" }, rate = 1 }, -- biome or area id
	TouchRune = { args = { "id" }, rate = 2 },
	Craft = { args = { "id" }, rate = 1 }, -- species id at the altar
	EventAction = { args = { "id" }, rate = 6 }, -- target id of the running event
	-- shop
	SellEgg = { args = { "uid" }, rate = 5 },
	SellItem = { args = { "id", "count" }, rate = 5 },
	BuyCosmetic = { args = { "id" }, rate = 2 },
	EquipCosmetic = { args = { "id", "bool" }, rate = 4 },
	PlaceDecor = { args = { "slot", "id" }, rate = 4 }, -- decor spot 1..6, "" clears
	-- stealing
	StealBegin = { args = { "player", "slot" }, rate = 2 },
	StealFinish = { args = {}, rate = 2 }, -- after holding for the time the server returned
	StealCancel = { args = {}, rate = 2 },
	TagThief = { args = { "player" }, rate = 4 },
	-- progress
	ClaimQuest = { args = { "key" }, rate = 3 }, -- quest id
	ClaimAchievement = { args = { "key" }, rate = 3 },
	-- social
	Visit = { args = { "player" }, rate = 1 },
	GiveKudos = { args = { "player" }, rate = 1 },
	TradeRequest = { args = { "player" }, rate = 1 },
	TradeRespond = { args = { "player", "bool" }, rate = 2 },
	TradeOffer = { args = { "uid", "bool" }, rate = 6 }, -- add / remove a den Wildling
	TradeReady = { args = { "bool" }, rate = 3 },
	TradeCancel = { args = {}, rate = 2 },
	SetSetting = { args = { "key", "word" }, rate = 5 },
	GetBoards = { args = {}, rate = 1 },
}

-- Server -> client RemoteEvents
--   State(key, value)          one top-level key of the public profile (see docs/CONTRACTS.md)
--   Notify(kind, key, args)    toast; kind: info | good | bad | alarm | rare
--   Fx(name, payload)          audiovisual cue
--   Trade(session?)            full trade session, nil when it closes
--   Event(state?)              running world event, nil when none
local events = { "State", "Notify", "Fx", "Trade", "Event" }

return { actions = actions, events = events, FOLDER = "Remotes" }
