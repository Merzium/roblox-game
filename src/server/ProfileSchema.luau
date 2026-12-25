--!strict
-- The saved profile: template, and a rebuild that never trusts what comes out of the DataStore.
-- Every value is copied field by field, so unknown ids, NaN, negatives and dangling uids disappear.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared.Config
local Achievements = require(Config.Achievements)
local Balance = require(Config.Balance)
local Cosmetics = require(Config.Cosmetics)
local Forms = require(Config.Forms)
local Growth = require(Shared.Logic.Growth)
local Items = require(Config.Items)
local Mutations = require(Config.Mutations)
local Quests = require(Config.Quests)
local Species = require(Config.Species)
local Upgrades = require(Config.Upgrades)
local World = require(Config.World)

export type Seed = { uid: string, species: string, stats: Growth.Stats, wild: boolean }
export type QuestRow = { id: string, base: number, claimed: boolean }
export type Profile = {
	version: number,
	coins: number,
	gems: number,
	pot: number,
	items: { [string]: number },
	gifted: { [string]: number }, -- how many of `items` were bought with Robux: usable, never sellable
	seeds: { [string]: Seed },
	creatures: { [string]: Growth.Creature },
	slots: { [string]: string },
	away: { [string]: number },
	upgrades: { [string]: number },
	biomes: { [string]: boolean },
	runes: { [string]: boolean },
	codex: { [string]: boolean },
	stats: { [string]: number },
	quests: { tutorial: number, tutorialBase: number, daily: { day: number, list: { QuestRow } }, weekly: { week: number, list: { QuestRow } } },
	achievements: { [string]: number },
	cosmetics: { owned: { [string]: boolean }, trail: string?, aura: string?, theme: string?, decor: { [string]: string } },
	settings: { [string]: string },
	shield: { [string]: number }, -- until, ready
	passes: { [string]: boolean }, -- runtime only, read from Roblox on join
	kudosLog: { day: number, to: { [string]: boolean } },
	purchases: { string },
	pending: { string }, -- trades not settled yet, see TradeJournal
	lastSeen: number, -- unix time of the last save, 0 for a new player
}

local Schema = {
	VERSION = 1,
	MAX_COINS = 1e15, -- keeps whole coins exact in a double
	MAX_ITEMS = 1e6,
	PURCHASE_LOG = 100,
	STATS = {
		"fed", "collected", "planted", "gathered", "adults", "evolved", "stageUps", "discovered", "stealAttempts", "stolen",
		"defended", "kudosGiven", "kudosReceived", "eventPoints", "runes", "lifetimeCoins", "playtime", "trades",
	},
	-- key -> { default, allowed values }
	SETTINGS = {
		music = { "7", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10" },
		sfx = { "8", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "10" },
		shake = { "on", "on", "off" },
		trades = { "on", "on", "off" },
		lang = { "auto", "auto", "es", "en" },
	} :: { [string]: { string } },
}

local function num(v: any, default: number, min: number, max: number): number
	if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge then
		return default
	end
	return math.clamp(v, min, max)
end
local function int(v: any, default: number, min: number, max: number): number
	return math.floor(num(v, default, min, max))
end
local function tbl(v: any): { [any]: any }
	return if type(v) == "table" then v else {}
end
-- { [known id]: true }
local function set(v: any, known: (string) -> boolean): { [string]: boolean }
	local out = {}
	for k, on in tbl(v) do
		if type(k) == "string" and on == true and known(k) then
			out[k] = true
		end
	end
	return out
end
local function isUid(k: any, row: any): boolean
	return type(k) == "string" and #k >= 1 and #k <= 40 and type(row) == "table" and Species.byId[row.species] ~= nil
end
local function stats3(v: any): Growth.Stats
	local s, base = tbl(v), Balance.STAT_BASE
	return { vigor = int(s.vigor, base, 1, 10), heart = int(s.heart, base, 1, 10), guile = int(s.guile, base, 1, 10) }
end

function Schema.creature(uid: string, raw: any): Growth.Creature
	local c = Growth.new(uid, raw.species, stats3(raw.stats), if Mutations.byId[raw.mutation] then raw.mutation else "none")
	c.stage = int(raw.stage, 1, 1, 4)
	c.growth = if c.stage < 3 then num(raw.growth, 0, 0, Growth.needed(c.species, c.stage) :: number) else 0
	for _, e in Forms.elements do
		c.diet[e] = num(tbl(raw.diet)[e], 0, 0, 1e9)
	end
	if c.stage == 4 then
		c.form = if Forms.byId[raw.form] and raw.form ~= "base" then raw.form else "prime"
	end
	c.locked = raw.locked == true
	return c
end

local function questRows(raw: any, defs: { any }): { QuestRow }
	local out = {}
	for _, row in tbl(raw) do
		for _, q in defs do
			if type(row) == "table" and row.id == q.id then
				table.insert(out, { id = q.id, base = num(row.base, 0, 0, Schema.MAX_COINS), claimed = row.claimed == true })
			end
		end
	end
	return out
end

local function cosmetics(raw: any): any
	raw = tbl(raw)
	local function worn(id: any, kind: string): string?
		local c = if type(id) == "string" then Cosmetics.byId[id] else nil
		return if c and c.kind == kind then c.id else nil
	end
	local decor = {}
	for i = 1, Cosmetics.DECOR_SPOTS do
		decor[tostring(i)] = worn(tbl(raw.decor)[tostring(i)], "decor")
	end
	return {
		owned = set(raw.owned, function(k)
			return Cosmetics.byId[k] ~= nil
		end),
		trail = worn(raw.trail, "trail"),
		aura = worn(raw.aura, "aura"),
		theme = worn(raw.theme, "theme"),
		decor = decor,
	}
end

local function codexKey(k: string): boolean
	local a, b = string.match(k, "^(%w+):(%w+)$")
	if a == "mutation" then
		return Mutations.byId[b :: string] ~= nil
	end
	return a ~= nil and Species.byId[a] ~= nil and Forms.byId[b :: string] ~= nil
end

function Schema.sanitize(input: any): Profile
	local raw = tbl(input)
	local p: Profile = {
		version = Schema.VERSION,
		coins = num(raw.coins, 0, 0, Schema.MAX_COINS),
		gems = int(raw.gems, 0, 0, Schema.MAX_COINS),
		pot = num(raw.pot, 0, 0, Schema.MAX_COINS),
		items = {},
		gifted = {},
		seeds = {},
		creatures = {},
		slots = {},
		away = {},
		upgrades = {},
		biomes = set(raw.biomes, function(k) -- and the areas inside them
			return World.Biomes[k] ~= nil or World.areaById[k] ~= nil
		end),
		runes = set(raw.runes, function(k)
			return World.Biomes[k] ~= nil
		end),
		codex = set(raw.codex, codexKey),
		stats = {},
		quests = {
			tutorial = int(tbl(raw.quests).tutorial, 1, 1, #Quests.tutorial + 1),
			tutorialBase = 0, -- tutorial steps count anything already done
			daily = { day = int(tbl(tbl(raw.quests).daily).day, 0, 0, 1e9), list = questRows(tbl(tbl(raw.quests).daily).list, Quests.daily) },
			weekly = { week = int(tbl(tbl(raw.quests).weekly).week, 0, 0, 1e9), list = questRows(tbl(tbl(raw.quests).weekly).list, Quests.weekly) },
		},
		achievements = {},
		cosmetics = cosmetics(raw.cosmetics),
		settings = {},
		shield = { ["until"] = num(tbl(raw.shield)["until"], 0, 0, os.time() + 86400), ready = num(tbl(raw.shield).ready, 0, 0, os.time() + 86400) },
		passes = {},
		kudosLog = { day = int(tbl(raw.kudosLog).day, 0, 0, 1e9), to = set(tbl(raw.kudosLog).to, function(k)
			return #k <= 20
		end) },
		purchases = {},
		pending = {},
		lastSeen = num(raw.lastSeen, 0, 0, os.time()),
	}
	for id, n in tbl(raw.items) do
		local count = if Items.byId[id] then int(n, 0, 0, Schema.MAX_ITEMS) else 0
		if count > 0 then
			p.items[id] = count
		end
		local gifted = int(tbl(raw.gifted)[id], 0, 0, count)
		if gifted > 0 then
			p.gifted[id] = gifted
		end
	end
	for uid, s in tbl(raw.seeds) do
		if isUid(uid, s) then
			p.seeds[uid] = { uid = uid, species = s.species, stats = stats3(s.stats), wild = s.wild == true }
		end
	end
	for uid, c in tbl(raw.creatures) do
		if isUid(uid, c) then
			p.creatures[uid] = Schema.creature(uid, c)
		end
	end
	local placed: { [string]: boolean } = {}
	for i = 1, Upgrades.byId.slots.value + Upgrades.byId.slots.max do
		local uid = tbl(raw.slots)[tostring(i)]
		if type(uid) == "string" and p.creatures[uid] and not placed[uid] then
			placed[uid] = true
			p.slots[tostring(i)] = uid
		end
	end
	for uid, at in tbl(raw.away) do
		if p.creatures[uid] then
			p.away[uid] = num(at, 0, 0, os.time() + Balance.STEAL_AWAY_SECONDS)
		end
	end
	for _, u in Upgrades.list do
		p.upgrades[u.id] = int(tbl(raw.upgrades)[u.id], 0, 0, u.max)
	end
	for id, b in World.Biomes do
		if b.cost == 0 and not b.runes then
			p.biomes[id] = true
		end
	end
	for _, id in Schema.STATS do
		p.stats[id] = num(tbl(raw.stats)[id], 0, 0, Schema.MAX_COINS)
	end
	for _, a in Achievements do
		p.achievements[a.id] = int(tbl(raw.achievements)[a.id], 0, 0, #a.tiers)
	end
	for key, values in Schema.SETTINGS do
		local v = tbl(raw.settings)[key]
		p.settings[key] = if table.find(values, v) then v else values[1]
	end
	for _, id in tbl(raw.pending) do
		if type(id) == "string" then
			table.insert(p.pending, id)
		end
	end
	local log = tbl(raw.purchases)
	for i = math.max(1, #log - Schema.PURCHASE_LOG + 1), #log do
		if type(log[i]) == "string" then
			table.insert(p.purchases, log[i])
		end
	end
	return p
end

function Schema.new(): Profile
	local uid = HttpService:GenerateGUID(false)
	local base = Balance.STAT_BASE
	return Schema.sanitize({
		coins = Balance.START_COINS,
		items = Balance.START_ITEMS,
		creatures = { [uid] = { species = Balance.STARTER_SPECIES, stage = 1, stats = { vigor = base, heart = base, guile = base } } },
		slots = { ["1"] = uid },
	})
end

return Schema
