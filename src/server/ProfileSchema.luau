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
local Economy = require(Shared.Logic.Economy)
local Mutations = require(Config.Mutations)
local Quests = require(Config.Quests)
local Species = require(Config.Species)
local Upgrades = require(Config.Upgrades)
local World = require(Config.World)

export type QuestRow = { id: string, base: number, claimed: boolean }
export type Profile = {
	version: number,
	coins: number,
	gems: number,
	pot: number,
	creatures: { [string]: Economy.Object },
	slots: { [string]: string },
	away: { [string]: number },
	upgrades: { [string]: number },
	biomes: { [string]: boolean },
	runes: { [string]: boolean },
	codex: { [string]: boolean },
	stats: { [string]: number },
	quests: { tutorial: number, tutorialBase: number, daily: { day: number, list: { QuestRow } }, weekly: { week: number, list: { QuestRow } } },
	achievements: { [string]: number },
	cosmetics: { owned: { [string]: boolean }, trail: string?, aura: string?, theme: string?, arrival: string?, decor: { [string]: string } },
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
	PURCHASE_LOG = 100,
	STATS = {
		"picked", "placed", "collected", "leveled", "expanded", "rares", "discovered", "stealAttempts", "stolen", "snatched",
		"defended", "kudosGiven", "kudosReceived", "eventPoints", "runes", "rebirths", "lifetimeCoins", "playtime", "trades",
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

function Schema.creature(uid: string, raw: any): Economy.Object
	return {
		uid = uid,
		species = raw.species,
		level = int(raw.level, 1, 1, Balance.LEVEL_MAX),
		mutation = if Mutations.byId[raw.mutation] then raw.mutation else "none",
		locked = raw.locked == true,
		echo = raw.echo == true,
	}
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
		arrival = worn(raw.arrival, "arrival"),
		decor = decor,
	}
end

local function codexKey(k: string): boolean
	local a, b = string.match(k, "^(%w+):(%w+)$")
	return a ~= nil and Species.byId[a] ~= nil and Mutations.byId[b :: string] ~= nil
end

function Schema.sanitize(input: any): Profile
	local raw = tbl(input)
	local p: Profile = {
		version = Schema.VERSION,
		coins = num(raw.coins, 0, 0, Schema.MAX_COINS),
		gems = int(raw.gems, 0, 0, Schema.MAX_COINS),
		pot = num(raw.pot, 0, 0, Schema.MAX_COINS),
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
	for uid, c in tbl(raw.creatures) do
		if isUid(uid, c) then
			p.creatures[uid] = Schema.creature(uid, c)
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
		if b.cost == 0 and not b.rebirths then
			p.biomes[id] = true
		end
	end
	for _, id in Schema.STATS do
		p.stats[id] = num(tbl(raw.stats)[id], 0, 0, Schema.MAX_COINS)
	end
	local placed: { [string]: boolean } = {}
	for i = 1, Economy.SLOTS do
		local uid = tbl(raw.slots)[tostring(i)]
		if type(uid) == "string" and p.creatures[uid] and not placed[uid] and Economy.slotOpen(i, p.upgrades.land, p.stats.rebirths) then
			placed[uid] = true
			p.slots[tostring(i)] = uid
		end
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
	return Schema.sanitize({
		coins = Balance.START_COINS,
		creatures = { [uid] = { species = Balance.STARTER_SPECIES } },
		slots = { ["1"] = uid },
		codex = { [Balance.STARTER_SPECIES .. ":none"] = true },
		stats = { discovered = 1 },
	})
end

return Schema
