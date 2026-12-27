--!strict
-- The whole client <-> server surface. Every request is a RemoteFunction validated by the server
-- Dispatcher against `args` (type names below) and throttled to `rate` calls per second.
-- Reply is always { ok: boolean, err: string?, data: any? }; err is a Locale key.
--   uid: string <= 40 chars | id: string <= 32 | count: integer 1..999 | slot: integer 1..24
--   player: Player in this server | bool | word: string <= 16 | key: string <= 24
export type Action = { args: { string }, rate: number }

local actions: { [string]: Action } = {
	-- the shared map
	PickUp = { args = { "id" }, rate = 6 }, -- name of an object in ReplicatedStorage.Drops
	PlaceCarried = { args = { "slot" }, rate = 6 }, -- best carried object -> pedestal (a taken one is swapped)
	StoreCarried = { args = {}, rate = 2 }, -- everything carried -> free pedestals, then storage
	SnatchBegin = { args = { "player" }, rate = 3 }, -- take a found object from whoever carries it...
	Snatch = { args = { "player" }, rate = 3 }, -- ...after staying close for Balance.SNATCH_SECONDS
	-- plot
	Place = { args = { "uid", "slot" }, rate = 4 }, -- storage -> pedestal
	Store = { args = { "slot" }, rate = 4 }, -- pedestal -> storage
	LevelUp = { args = { "uid", "count" }, rate = 8 }, -- up to `count` levels, as many as the coins allow
	Sell = { args = { "uid" }, rate = 6 }, -- stored object -> coins
	SetLocked = { args = { "uid", "bool" }, rate = 4 },
	Collect = { args = {}, rate = 3 },
	BuyUpgrade = { args = { "id" }, rate = 5 },
	Rebirth = { args = {}, rate = 1 },
	RaiseShield = { args = {}, rate = 1 },
	-- world
	Travel = { args = { "id" }, rate = 1 }, -- lobby | home | biome id
	UnlockBiome = { args = { "id" }, rate = 1 }, -- biome or area id
	TouchRune = { args = { "id" }, rate = 2 },
	EventAction = { args = { "id" }, rate = 6 }, -- target id of the running event
	-- adventure: challenges are won by moving, the server watches; these are only the things that need a button
	UsePower = { args = { "id" }, rate = 3 }, -- Config/Keeper.powers; the movement itself happens on the client
	OpenChest = { args = { "id" }, rate = 3 }, -- name of a chest in ReplicatedStorage.Secrets
	TakeFragment = { args = { "id" }, rate = 3 }, -- FragmentId
	StartTrial = { args = { "id" }, rate = 1 },
	LeaveTrial = { args = {}, rate = 1 },
	-- the player's own growth
	SpendTalent = { args = { "id" }, rate = 5 },
	ResetTalents = { args = {}, rate = 1 },
	SwapTask = { args = {}, rate = 1 },
	ClaimGift = { args = { "id" }, rate = 1 }, -- Config/Tasks.GIFTS
	-- shop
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
	TradeOffer = { args = { "uid", "bool" }, rate = 6 }, -- add / remove a stored object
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
