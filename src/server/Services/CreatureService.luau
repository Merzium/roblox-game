--!strict
-- Objects in a plot over time: income, the coin pot, pedestal attributes and what happens while the owner is away.
-- The buttons (place, store, level up...) are in PlotService.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Config.Balance)
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)
local Keeper = require(Shared.Config.Keeper)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local IslandService = require(script.Parent.IslandService)
local KeeperService = require(script.Parent.KeeperService)
local QuestsService = require(script.Parent.QuestsService)
local SocialService = require(script.Parent.SocialService)

type Profile = Profiles.Profile
type Object = Economy.Object

local CreatureService = {
	event = 1, -- income multiplier of the running world event
}

local DISCOVERY_GEMS = { 2, 5, 10, 20, 40, 80, 110, 150, 200, 300 } -- by rarity order
local COLLECTOR_TICK = 5 -- seconds between automatic collections
local WELCOME_MIN = 60 -- shorter absences are treated as a rejoin
local RARE = 3 -- rarity order counted by the "rares" stat

local holds: { [string]: string } = {} -- uid -> slot Status while a thief has it
local loaded: { [Player]: boolean } = {}
local collectorAt: { [Player]: number } = {}

function CreatureService.now(): number
	return Workspace:GetServerTimeNow()
end

---------------------------------------------------------------- reading
function CreatureService.slotOpen(profile: Profile, slot: number): boolean
	return Economy.slotOpen(slot, profile.upgrades.land, profile.stats.rebirths)
end

function CreatureService.freeSlot(profile: Profile): number?
	for slot = 1, Economy.SLOTS do
		if CreatureService.slotOpen(profile, slot) and not profile.slots[tostring(slot)] then
			return slot
		end
	end
	return nil
end

local function boosts(player: Player?, profile: Profile): Economy.Boosts
	return {
		tree = profile.upgrades.tree, prism = profile.upgrades.prism, rebirths = profile.stats.rebirths, sets = Economy.sets(profile.codex),
		friend = player ~= nil and SocialService.hasFriend(player), event = CreatureService.event,
		yield = Keeper.talent(profile.talents, "yield"), memories = Economy.memories(profile.fragments),
	}
end

function CreatureService.income(player: Player, profile: Profile): number
	local working = {}
	for _, uid in profile.slots do
		if not profile.away[uid] then
			table.insert(working, profile.creatures[uid])
		end
	end
	return Economy.plotIncome(working, boosts(player, profile))
end

-- What one object adds to its plot per second.
function CreatureService.incomeOf(profile: Profile, o: Object): number
	return Economy.plotIncome({ o }, boosts(nil, profile))
end

-- The object on a pedestal, or nil. `free` is false while a thief has it or it is on its way back.
function CreatureService.inSlot(profile: Profile, slot: number): (Object?, boolean)
	local uid = profile.slots[tostring(slot)]
	local o = if uid then profile.creatures[uid] else nil
	return o, o ~= nil and not holds[uid] and not profile.away[uid]
end

-- True while a thief is lifting or carrying something of this profile.
function CreatureService.isHeld(profile: Profile): boolean
	for _, uid in profile.slots do
		if holds[uid] then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- pedestals
function CreatureService.refreshSlot(player: Player, profile: Profile, slot: number)
	local anchor = IslandService.slot(player, slot)
	if not anchor then
		return
	end
	local uid = profile.slots[tostring(slot)]
	local o = if uid then profile.creatures[uid] else nil
	local values: { [string]: any } = {
		Uid = uid or "",
		Species = if o then o.species else "",
		Level = if o then o.level else 0,
		Mutation = if o then o.mutation else "",
		Echo = o ~= nil and o.echo,
		Status = if uid then holds[uid] or (if profile.away[uid] then "away" else "home") else "home",
	}
	for name, value in values do
		anchor:SetAttribute(name, value)
	end
end

-- StealService marks an object as "held" (being lifted) or "away" (being carried); nil gives it back.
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
		Replicator.touch(player, "slots")
		CreatureService.refreshSlot(player, profile, slot)
	end
end

---------------------------------------------------------------- owning
local function discover(player: Player, profile: Profile, o: Object)
	for _, variant in { "none", o.mutation } do
		local key = `{o.species}:{variant}`
		if not profile.codex[key] then
			profile.codex[key] = true
			Replicator.touch(player, "codex")
			local gems = DISCOVERY_GEMS[Economy.rarityOf(o.species).order]
			Profiles.earn(player, gems, "discovery", "gems")
			if variant == "none" then
				QuestsService.bump(player, "discovered", 1)
				KeeperService.xp(player, "discover", Keeper.XP.catch[Economy.rarityOf(o.species).order] * Keeper.XP.discover)
				Replicator.fx(player, "Discover", { species = o.species, mutation = o.mutation, gems = gems })
			end
		end
	end
end

-- A new object enters the plot: on `slot` (whatever was there goes to storage) or straight to storage.
function CreatureService.give(player: Player, profile: Profile, item: { species: string, mutation: string, level: number, echo: boolean? }, slot: number?): Object
	local uid = Profiles.newUid()
	local o: Object = { uid = uid, species = item.species, level = item.level, mutation = item.mutation, locked = false, echo = item.echo == true }
	profile.creatures[uid] = o
	if slot then
		profile.slots[tostring(slot)] = uid
		QuestsService.bump(player, "placed", 1)
		Replicator.fxAll("Placed", { island = IslandService.index(player), slot = slot })
	end
	CreatureService.changed(player, profile, slot)
	if not o.echo then
		if Economy.rarityOf(o.species).order >= RARE then
			QuestsService.bump(player, "rares", 1)
		end
		discover(player, profile, o)
	end
	return o
end

---------------------------------------------------------------- income
function CreatureService.emptyPot(player: Player, profile: Profile): number
	local amount = math.floor(profile.pot)
	if amount > 0 then
		profile.pot -= amount
		Replicator.touch(player, "pot")
		amount = math.floor(amount * Economy.upgradeValue("purse", profile.upgrades.purse))
		Profiles.earn(player, amount, "income")
	end
	return amount
end

local function comeHome(player: Player, profile: Profile)
	local now = CreatureService.now()
	for uid, at in table.clone(profile.away) do
		if now >= at then
			local o = profile.creatures[uid]
			profile.away[uid] = nil
			Replicator.touch(player, "away")
			Replicator.touch(player, "slots")
			local pay = math.ceil(CreatureService.incomeOf(profile, o) * Balance.STEAL_AWAY_SECONDS * Balance.STEAL_HOMECOMING)
			Profiles.earn(player, pay, "homecoming")
			Replicator.notify(player, "good", "toast_homecoming", { species = "species_" .. o.species, coins = Format.number(pay) })
			local slot = Profiles.slotOf(profile, uid)
			if slot then
				CreatureService.refreshSlot(player, profile, tonumber(slot) :: number)
			end
		end
	end
end

local function tick(player: Player, profile: Profile, dt: number)
	comeHome(player, profile)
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
	collectorAt[player] = (collectorAt[player] or 0) + dt
	if collectorAt[player] >= COLLECTOR_TICK then
		collectorAt[player] = 0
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
	local coins = Economy.offlineCoins(CreatureService.income(player, profile), gone, Keeper.talent(profile.talents, "slumber"))
	if coins > 0 then
		Profiles.earn(player, coins, "offline")
		Replicator.notify(player, "good", "toast_welcome_back", { coins = Format.number(coins), time = Format.time(gone) })
	end
end

function CreatureService.refreshAll(player: Player, profile: Profile)
	for slot = 1, Economy.SLOTS do
		CreatureService.refreshSlot(player, profile, slot)
	end
end

function CreatureService.onLoad(player: Player, profile: Profile)
	IslandService.onLoad(player, profile)
	comeHome(player, profile)
	welcomeBack(player, profile)
	CreatureService.refreshAll(player, profile)
	loaded[player] = true
end

function CreatureService.onLeave(player: Player)
	loaded[player], collectorAt[player] = nil, nil
end

function CreatureService.setEvent(multiplier: number)
	CreatureService.event = multiplier
	for player in loaded do
		Replicator.touch(player, "income")
	end
end

function CreatureService.init()
	Replicator.derive("income", CreatureService.income)
	for _, key in { "talents", "fragments" } do -- both change what the plot earns
		Replicator.observe(key, function(player)
			Replicator.touch(player, "income")
		end)
	end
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
