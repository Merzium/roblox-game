--!strict
-- Wildlings over time: growth, income, the coin pot, nest attributes and what happens while the owner is away.
-- The buttons (plant, feed, evolve...) are in NestService.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Config.Balance)
local Items = require(Shared.Config.Items)
local Species = require(Shared.Config.Species)
local Economy = require(Shared.Logic.Economy)
local Growth = require(Shared.Logic.Growth)
local Format = require(Shared.Format)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local IslandService = require(script.Parent.IslandService)
local QuestsService = require(script.Parent.QuestsService)
local SocialService = require(script.Parent.SocialService)

type Profile = Profiles.Profile
type Creature = Growth.Creature

local CreatureService = {}

local DISCOVERY_GEMS = { 2, 5, 10, 20, 40, 80, 150 } -- by rarity order
local SLOW_TICK = 5 -- seconds between auto-feeder / auto-collector / growth snapshots
local FEEDER_BITES = 3
local WELCOME_MIN = 60 -- shorter absences are treated as a rejoin

local holds: { [string]: string } = {} -- uid -> slot Status while a thief has it
local loaded: { [Player]: boolean } = {}
local slowAt: { [Player]: number } = {}

function CreatureService.now(): number
	return Workspace:GetServerTimeNow()
end

---------------------------------------------------------------- reading
-- What anyone but the server may know: a baby's mutation is still a surprise.
function CreatureService.publicCopy(c: Creature): Creature
	if c.stage >= 2 or c.mutation == "none" then
		return c
	end
	local copy = table.clone(c)
	copy.mutation = "none"
	return copy
end

-- Wildlings working on the island right now (in a nest and not walking home).
function CreatureService.working(profile: Profile): { Creature }
	local out = {}
	for _, uid in profile.slots do
		if not profile.away[uid] then
			table.insert(out, CreatureService.publicCopy(profile.creatures[uid]))
		end
	end
	return out
end

function CreatureService.bonuses(profile: Profile): Economy.Bonuses
	return Economy.bonuses(CreatureService.working(profile))
end

function CreatureService.income(player: Player, profile: Profile): number
	return Economy.islandIncome(CreatureService.working(profile), profile.upgrades.tree, SocialService.hasFriend(player))
end

-- The Wildling in a nest, or nil. `free` is false while a thief has it or it is walking home.
function CreatureService.inSlot(profile: Profile, slot: number): (Creature?, boolean)
	local uid = profile.slots[tostring(slot)]
	local c = if uid then profile.creatures[uid] else nil
	return c, c ~= nil and not holds[uid] and not profile.away[uid]
end

---------------------------------------------------------------- slots
function CreatureService.refreshSlot(player: Player, profile: Profile, slot: number)
	local anchor = IslandService.slot(player, slot)
	if not anchor then
		return
	end
	local uid = profile.slots[tostring(slot)]
	local c = if uid then CreatureService.publicCopy(profile.creatures[uid]) else nil
	local need = if c then Growth.needed(c.species, c.stage) else nil
	local values: { [string]: any } = {
		Uid = uid or "",
		Species = if c then c.species else "",
		Stage = if c then c.stage else 0,
		Form = if c then c.form else "",
		Mutation = if c then c.mutation else "",
		Progress = if c and need then math.floor(c.growth / need * 100) / 100 elseif c then 1 else 0,
		Status = if uid then holds[uid] or (if profile.away[uid] then "away" else "home") else "home",
	}
	for name, value in values do
		anchor:SetAttribute(name, value)
	end
end

-- StealService marks a Wildling as "held" (being lifted) or "away" (being carried); nil gives it back.
function CreatureService.setHold(uid: string, status: string?)
	holds[uid] = status :: any
	for _, player in Players:GetPlayers() do
		local profile = Profiles.get(player)
		local slot = profile and Profiles.slotOf(profile, uid)
		if profile and slot then
			CreatureService.refreshSlot(player, profile, tonumber(slot) :: number)
		end
	end
end

function CreatureService.changed(player: Player, profile: Profile, slot: number?)
	Replicator.touch(player, "creatures")
	if slot then
		CreatureService.refreshSlot(player, profile, slot)
	end
end

---------------------------------------------------------------- growing
function CreatureService.discover(player: Player, profile: Profile, c: Creature, key: string)
	if profile.codex[key] then
		return
	end
	profile.codex[key] = true
	Replicator.touch(player, "codex")
	Profiles.earn(player, DISCOVERY_GEMS[Growth.rarityOf(c.species).order], "discovery", "gems")
	if key == c.species .. ":" .. c.form then -- mutations are a bonus page: biome gates count species and forms
		QuestsService.bump(player, "discovered", 1)
		Replicator.fx(player, "Discover", { species = c.species, form = c.form })
	end
end

local function stageUp(player: Player, profile: Profile, slot: number, c: Creature, from: number)
	local island = IslandService.index(player)
	QuestsService.bump(player, "stageUps", c.stage - from)
	Replicator.fxAll("StageUp", { island = island, slot = slot, stage = c.stage })
	if from == 1 and c.mutation ~= "none" then
		Replicator.fxAll("Mutation", { island = island, slot = slot, mutation = c.mutation })
		Replicator.notify(player, "rare", "toast_mutation", { species = c.species, mutation = "mutation_" .. c.mutation })
		CreatureService.discover(player, profile, c, "mutation:" .. c.mutation)
	end
	if c.stage >= 3 then
		QuestsService.bump(player, "adults", 1)
		CreatureService.discover(player, profile, c, c.species .. ":" .. c.form)
	end
end

local function grow(player: Player, profile: Profile, slot: number, c: Creature, points: number)
	local from = c.stage
	if from < 3 and Growth.add(c, points) > 0 then
		stageUp(player, profile, slot, c, from)
		CreatureService.changed(player, profile)
	end
end

-- Eats up to `count`, stopping at a full stomach (adulthood) so food is never wasted by a long press.
function CreatureService.eat(player: Player, profile: Profile, slot: number, c: Creature, id: string, count: number): (number, number)
	local from, eaten = c.stage, 0
	local n = math.min(count, profile.items[id] or 0)
	while eaten < n and (Growth.feed(c, id)) do
		eaten += 1
		if from < 3 and c.stage >= 3 then
			break
		end
	end
	if eaten > 0 then
		Profiles.takeItem(player, id, eaten)
		QuestsService.bump(player, "fed", eaten)
		if c.stage > from then
			stageUp(player, profile, slot, c, from)
		end
		CreatureService.changed(player, profile, slot)
	end
	return eaten, c.stage - from
end

-- The food the player has most of; with `element`, only among foods of that element.
function CreatureService.plentifulFood(profile: Profile, element: string?): string?
	local best: string?
	for _, item in Items.list do
		local n = profile.items[item.id] or 0
		if item.kind == "food" and n > 0 and (not element or item.element == element) and (not best or n > profile.items[best]) then
			best = item.id
		end
	end
	return best
end

local function autoFeed(player: Player, profile: Profile, nests: number)
	type Hungry = { slot: number, c: Creature, done: number }
	local hungry: { Hungry } = {}
	for key in profile.slots do
		local slot = tonumber(key) :: number
		local c, free = CreatureService.inSlot(profile, slot)
		if c and free and c.stage < 3 then
			table.insert(hungry, { slot = slot, c = c, done = c.stage + c.growth / (Growth.needed(c.species, c.stage) :: number) })
		end
	end
	table.sort(hungry, function(a: Hungry, b: Hungry)
		return if a.done == b.done then a.slot < b.slot else a.done < b.done
	end)
	for i = 1, math.min(nests, #hungry) do
		local h = hungry[i]
		local food = CreatureService.plentifulFood(profile, Species.byId[h.c.species].element) or CreatureService.plentifulFood(profile)
		if food then
			CreatureService.eat(player, profile, h.slot, h.c, food, FEEDER_BITES)
		end
	end
end

---------------------------------------------------------------- income
function CreatureService.emptyPot(player: Player, profile: Profile): number
	local amount = math.floor(profile.pot)
	if amount > 0 then
		profile.pot -= amount
		Replicator.touch(player, "pot")
		Profiles.earn(player, amount, "income")
	end
	return amount
end

-- What one Wildling adds to its island per second.
function CreatureService.incomeOf(profile: Profile, c: Creature): number
	return Economy.islandIncome({ CreatureService.publicCopy(c) }, profile.upgrades.tree, false)
end

local function comeHome(player: Player, profile: Profile)
	local now = CreatureService.now()
	for uid, at in table.clone(profile.away) do
		if now >= at then
			local c = profile.creatures[uid]
			profile.away[uid] = nil
			Replicator.touch(player, "away")
			Replicator.touch(player, "slots")
			local pay = math.ceil(CreatureService.incomeOf(profile, c) * Balance.STEAL_AWAY_SECONDS * Balance.STEAL_HOMECOMING)
			Profiles.earn(player, pay, "homecoming")
			Replicator.notify(player, "good", "toast_homecoming", { species = c.species, coins = Format.number(pay) })
			CreatureService.refreshSlot(player, profile, tonumber(Profiles.slotOf(profile, uid)) :: number)
		end
	end
end

local function tick(player: Player, profile: Profile, dt: number)
	comeHome(player, profile)
	local bonus = CreatureService.bonuses(profile).growth
	for key, uid in profile.slots do
		local c = profile.creatures[uid]
		if not profile.away[uid] and c.stage < 3 then
			local slot = tonumber(key) :: number
			grow(player, profile, slot, c, Growth.passivePerSecond(c, bonus) * dt)
			CreatureService.refreshSlot(player, profile, slot)
		end
	end
	local income = CreatureService.income(player, profile)
	local model = IslandService.model(player)
	if model then
		model:SetAttribute("Income", math.floor(income * 10) / 10)
	end
	-- A pot above the cap (the income just dropped) is kept, it only stops filling.
	local pot = math.max(profile.pot, math.min(profile.pot + income * dt, income * Balance.POT_SECONDS))
	if pot ~= profile.pot then
		profile.pot = pot
		Replicator.touch(player, "pot")
	end
	slowAt[player] = (slowAt[player] or 0) + dt
	if slowAt[player] >= SLOW_TICK then
		slowAt[player] = 0
		Replicator.touch(player, "creatures") -- passive growth: the slot attributes already show it live
		if profile.upgrades.feeder > 0 then
			autoFeed(player, profile, Economy.upgradeValue("feeder", profile.upgrades.feeder))
		end
		if profile.upgrades.collector > 0 then
			CreatureService.emptyPot(player, profile)
		end
	end
end

---------------------------------------------------------------- lifecycle
local function welcomeBack(player: Player, profile: Profile)
	local gone = if profile.lastSeen > 0 then math.clamp(os.time() - profile.lastSeen, 0, Balance.OFFLINE_SECONDS) else 0
	if gone < WELCOME_MIN then
		return
	end
	local bonus = CreatureService.bonuses(profile).growth
	local coins = Economy.offlineCoins(CreatureService.income(player, profile), gone)
	for key, uid in profile.slots do
		local c = profile.creatures[uid]
		if not profile.away[uid] then
			grow(player, profile, tonumber(key) :: number, c, Growth.passivePerSecond(c, bonus) * gone * Balance.OFFLINE_RATE)
		end
	end
	if coins > 0 then
		Profiles.earn(player, coins, "offline")
		Replicator.notify(player, "good", "toast_welcome_back", { coins = Format.number(coins), time = Format.time(gone) })
	end
end

function CreatureService.onLoad(player: Player, profile: Profile)
	IslandService.onLoad(player, profile)
	comeHome(player, profile)
	welcomeBack(player, profile)
	for slot = 1, 12 do
		CreatureService.refreshSlot(player, profile, slot)
	end
	loaded[player] = true
end

function CreatureService.onLeave(player: Player)
	loaded[player], slowAt[player] = nil, nil
end

function CreatureService.init()
	Replicator.derive("income", CreatureService.income)
	Replicator.derive("creatures", function(_, profile)
		local out = {}
		for uid, c in profile.creatures do
			out[uid] = CreatureService.publicCopy(c)
		end
		return out
	end)
end

function CreatureService.start()
	local last = os.clock()
	while true do
		task.wait(1)
		local now = os.clock()
		local dt = math.min(now - last, 5)
		last = now
		for player in loaded do
			local profile = Profiles.get(player)
			if profile then
				task.spawn(tick, player, profile, dt) -- one broken profile must not stop the others
			end
		end
	end
end

return CreatureService
