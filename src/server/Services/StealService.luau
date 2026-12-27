--!strict
-- Stealing, tagging and shields. One theft = lift (hold still) -> carry (run to your own gate) -> closed.
-- The object never leaves the owner's profile, so every way out of a theft is just forgetting about it.
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Config.Balance)
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local CarryService = require(script.Parent.CarryService)
local CreatureService = require(script.Parent.CreatureService)
local IslandService = require(script.Parent.IslandService)
local KeeperService = require(script.Parent.KeeperService)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
type Theft = {
	thief: Player,
	victim: Player,
	slot: number,
	creature: Economy.Object,
	carrying: boolean,
	readyAt: number, -- when the lift may finish; then when the carry times out
	character: Model,
	position: Vector3,
	gateAt: number, -- earliest honest arrival at the gate
}
local actions: { [string]: any } = {}
local StealService = { actions = actions }

local TICK = 0.25
local FINISH_TOLERANCE = 0.25 -- network jitter allowed when the lift ends
local FINISH_WINDOW = 5 -- a finished lift that is never claimed is dropped
local LIFT_COOLDOWN = 10 -- after an attempt that never got off the ground
local TELEPORT_STUDS = 60 -- per tick
local SPEED_SLACK = 1.6 -- falls, jumps and lag may beat the carry speed by this much
local GATE_RANGE = 14
local ECHO_RARITY_STEP = 1 -- an Echo can be this many rarities above the best object of the thief
local BOUNTY_INCOME_SECONDS, BOUNTY_FLAT = 600, 500 -- caps the bounty by the thief's own island, so alts cannot funnel wealth
local DEFEND_SECONDS, DEFEND_MIN = 60, 25
local PROTECTED_CHECK = 5

local thefts: { [Player]: Theft } = {} -- by thief
local against: { [Player]: Theft } = {} -- by victim
local cooldowns: { [string]: number } = {} -- "thiefId", "thiefId:victimId" or ":victimId"; by id so rejoining does not clear it

local function pairKey(thief: Player, victim: Player): string
	return `{thief.UserId}:{victim.UserId}`
end

local function speciesArgs(theft: Theft): { [string]: any }
	return { name = theft.thief.DisplayName, species = "species_" .. theft.creature.species }
end

function StealService.isCarrying(player: Player): boolean
	return thefts[player] ~= nil and thefts[player].carrying
end

-- The single exit of a theft, whatever happened.
local function close(theft: Theft, realAttempt: boolean)
	local thief, victim, now = theft.thief, theft.victim, os.clock()
	thefts[thief], against[victim] = nil, nil
	cooldowns[tostring(thief.UserId)] = now + (if realAttempt then Balance.STEAL_COOLDOWN else LIFT_COOLDOWN)
	if realAttempt then
		cooldowns[pairKey(thief, victim)] = now + Balance.STEAL_VICTIM_COOLDOWN
	end
	cooldowns[":" .. victim.UserId] = now + LIFT_COOLDOWN -- time to raise the shield before anyone else tries
	thief:SetAttribute("Carrying", "")
	thief:SetAttribute("CarryUntil", 0)
	thief:SetAttribute("StolenFrom", 0)
	if theft.carrying then
		IslandService.walkSpeed(thief, 1)
	end
	CreatureService.setHold(theft.creature.uid, nil)
end

local function returnHome(theft: Theft)
	close(theft, theft.carrying)
	if theft.carrying and theft.thief.Parent then
		Replicator.notify(theft.thief, "bad", "toast_steal_lost", speciesArgs(theft))
	end
	if theft.victim.Parent then
		Replicator.notify(theft.victim, "good", "toast_steal_returned", speciesArgs(theft))
	end
end

-- Drops whatever the player is stealing. Safe to call at any time.
function StealService.cancel(player: Player)
	if thefts[player] then
		returnHome(thefts[player])
	end
end

local function setShield(player: Player, profile: Profile, untilTime: number)
	profile.shield["until"] = untilTime
	Replicator.touch(player, "shield")
end

-- A thief keeps a weaker copy: one per kind, never far above what they already own, and only if there is room.
local function echo(thief: Player, profile: Profile, species: string): boolean
	local best = 1
	for _, o in profile.creatures do
		if o.species == species then
			return false
		end
		best = math.max(best, Economy.rarityOf(o.species).order)
	end
	local slot = CreatureService.freeSlot(profile)
	if Economy.rarityOf(species).order > best + ECHO_RARITY_STEP or (not slot and Profiles.denCount(profile) >= Profiles.denCapacity(profile)) then
		return false
	end
	CreatureService.give(thief, profile, { species = species, mutation = "none", level = 1, echo = true }, slot)
	return true
end

local function succeed(theft: Theft, thiefProfile: Profile, victimProfile: Profile)
	local thief, victim, c, now = theft.thief, theft.victim, theft.creature, CreatureService.now()
	close(theft, true)
	victimProfile.away[c.uid] = now + Balance.STEAL_AWAY_SECONDS
	for _, key in { "away", "slots" } do
		Replicator.touch(victim, key)
	end
	CreatureService.refreshSlot(victim, victimProfile, theft.slot)
	setShield(victim, victimProfile, math.max(victimProfile.shield["until"], now + Balance.STEAL_VICTIM_GRACE))

	local copied = echo(thief, thiefProfile, c.species)
	local cap = CreatureService.income(thief, thiefProfile) * BOUNTY_INCOME_SECONDS + BOUNTY_FLAT
	local bounty = math.ceil(math.min(CreatureService.incomeOf(victimProfile, c) * Balance.STEAL_COIN_SECONDS, cap))
	Profiles.earn(thief, bounty, "steal")
	QuestsService.bump(thief, "stolen", 1)

	local done = { thief = thief.DisplayName, victim = victim.DisplayName, species = c.species }
	Replicator.fx(thief, "StealDone", done)
	Replicator.fx(victim, "StealDone", done)
	Replicator.notify(thief, "rare", if copied then "toast_steal_done" else "toast_steal_coins", { species = "species_" .. c.species, coins = Format.number(bounty) })
	Replicator.notify(victim, "info", "toast_stolen", speciesArgs(theft))
end

---------------------------------------------------------------- actions
function actions.StealBegin(player: Player, profile: Profile, victim: Player, slot: number): (boolean, any)
	local other, now = Profiles.get(victim), os.clock()
	if victim == player then
		return false, "err_self"
	elseif not other or not IslandService.model(victim) then
		return false, "err_not_found"
	elseif thefts[player] or CarryService.isCarrying(player) then
		return false, "err_carrying"
	elseif (player:GetAttribute("Trial") or "") ~= "" then
		return false, "err_in_trial"
	elseif profile.stats.playtime < Balance.STEAL_MIN_PLAYTIME then
		return false, "err_steal_new"
	elseif other.stats.playtime < Balance.STEAL_MIN_PLAYTIME then
		return false, "err_protected"
	elseif other.shield["until"] > CreatureService.now() then
		return false, "err_shielded"
	elseif against[victim] then
		return false, "err_steal_taken"
	end
	local c, free = CreatureService.inSlot(other, slot)
	local anchor, position = IslandService.slot(victim, slot), IslandService.characterPosition(player)
	if not c or not anchor then
		return false, "err_nest_empty"
	elseif not free then
		return false, "err_away"
	elseif c.echo then
		return false, "err_echo"
	elseif not position or (position - anchor.Position).Magnitude > Balance.STEAL_RANGE then
		return false, "err_too_far"
	elseif math.max(cooldowns[tostring(player.UserId)] or 0, cooldowns[pairKey(player, victim)] or 0) > now then
		return false, "err_cooldown"
	elseif (cooldowns[":" .. victim.UserId] or 0) > now then
		return false, "err_steal_taken"
	end
	if profile.shield["until"] > CreatureService.now() then
		setShield(player, profile, CreatureService.now()) -- no raiding from behind your own shield
	end
	local seconds = Economy.stealSeconds(c.species, other.upgrades.alarm)
	local theft: Theft = {
		thief = player, victim = victim, slot = slot, creature = c, carrying = false,
		readyAt = now + seconds, character = player.Character :: Model, position = position, gateAt = 0,
	}
	thefts[player], against[victim] = theft, theft
	CreatureService.setHold(c.uid, "held")
	QuestsService.bump(player, "stealAttempts", 1)
	Replicator.notify(victim, "alarm", "toast_steal_alarm", speciesArgs(theft))
	Replicator.fx(victim, "StealStart", { island = IslandService.index(victim), slot = slot, thief = player.DisplayName })
	return true, { seconds = seconds }
end

function actions.StealFinish(player: Player): (boolean, any)
	local theft, now = thefts[player], os.clock()
	if not theft or theft.carrying then
		return false, "err_not_stealing"
	elseif now < theft.readyAt - FINISH_TOLERANCE then
		return false, "err_too_soon"
	end
	local anchor, position = IslandService.slot(theft.victim, theft.slot), IslandService.characterPosition(player)
	local gate = IslandService.position(player, "Gate")
	if not anchor or not position or not gate or (position - anchor.Position).Magnitude > Balance.STEAL_RANGE then
		returnHome(theft)
		return false, "err_too_far"
	end
	local c = theft.creature
	local factor = CarryService.slowed(player, Balance.STEAL_CARRY_SPEED - Economy.upgradeValue("fence", (Profiles.get(theft.victim) :: Profile).upgrades.fence))
	local distance = math.max(0, (position - gate).Magnitude - GATE_RANGE)
	theft.carrying = true
	theft.readyAt = now + Balance.STEAL_CARRY_SECONDS
	theft.position = position
	theft.gateAt = now + distance / (StarterPlayer.CharacterWalkSpeed * factor * SPEED_SLACK)
	IslandService.walkSpeed(player, factor)
	player:SetAttribute("Carrying", `{c.species}|{c.level}|{c.mutation}`)
	player:SetAttribute("StolenFrom", theft.victim.UserId)
	player:SetAttribute("CarryUntil", CreatureService.now() + Balance.STEAL_CARRY_SECONDS)
	CreatureService.setHold(c.uid, "away") -- drawn in the thief's arms from now on
	return true, { seconds = Balance.STEAL_CARRY_SECONDS }
end

function actions.StealCancel(player: Player): (boolean, any)
	StealService.cancel(player)
	return true, {}
end

local function isFriend(a: Player, b: Player): boolean
	local ok, friends = pcall(a.IsFriendsWithAsync, a, b.UserId)
	return ok and friends == true
end

function actions.TagThief(player: Player, profile: Profile, thief: Player): (boolean, any)
	local theft = thefts[thief]
	if not theft or player == thief then
		return false, "err_not_stealing"
	elseif player ~= theft.victim and not isFriend(player, theft.victim) then
		return false, "err_not_friend"
	elseif thefts[thief] ~= theft then -- it ended while Roblox answered the friend check
		return false, "err_not_stealing"
	elseif not IslandService.near(player, IslandService.characterPosition(thief), Balance.STEAL_TAG_RANGE) then
		return false, "err_too_far"
	end
	close(theft, true)
	local coins = math.ceil(math.max(DEFEND_MIN, CreatureService.income(player, profile) * DEFEND_SECONDS))
	Profiles.earn(player, coins, "defend")
	QuestsService.bump(player, "defended", 1)
	local payload = { thief = thief.DisplayName, by = player.DisplayName, species = theft.creature.species }
	for _, who in if player == theft.victim then { thief, player } else { thief, player, theft.victim } do
		Replicator.fx(who, "Recovered", payload)
	end
	Replicator.notify(thief, "bad", "toast_steal_tagged", { name = player.DisplayName })
	Replicator.notify(player, "good", "toast_defended", { coins = Format.number(coins) })
	if player ~= theft.victim then
		Replicator.notify(theft.victim, "good", "toast_friend_defended", { name = player.DisplayName, species = "species_" .. theft.creature.species })
	end
	return true, { coins = coins }
end

function actions.RaiseShield(player: Player, profile: Profile): (boolean, any)
	local now = CreatureService.now()
	if against[player] then
		return false, "err_steal_active"
	elseif thefts[player] then
		return false, "err_carrying"
	elseif profile.shield.ready > now then
		return false, "err_cooldown"
	end
	local ends = math.max(profile.shield["until"], now + Economy.upgradeValue("shield", profile.upgrades.shield) * (1 + KeeperService.talent(player, "ward")))
	profile.shield.ready = ends + Balance.SHIELD_COOLDOWN
	setShield(player, profile, ends)
	return true, { ["until"] = ends }
end

---------------------------------------------------------------- watching
local function watch(theft: Theft)
	local thief, now = theft.thief, os.clock()
	local position = IslandService.characterPosition(thief)
	local thiefProfile, victimProfile = Profiles.get(thief), Profiles.get(theft.victim)
	if not position or thief.Character ~= theft.character or not thiefProfile or not victimProfile then
		return returnHome(theft)
	end
	local moved = (position - theft.position).Magnitude
	theft.position = position
	if not theft.carrying then
		local anchor = IslandService.slot(theft.victim, theft.slot)
		if not anchor or (position - anchor.Position).Magnitude > Balance.STEAL_RANGE or now > theft.readyAt + FINISH_WINDOW then
			returnHome(theft)
		end
	elseif moved > TELEPORT_STUDS or now > theft.readyAt then
		returnHome(theft)
	elseif now >= theft.gateAt and IslandService.near(thief, IslandService.position(thief, "Gate"), GATE_RANGE) then
		succeed(theft, thiefProfile, victimProfile)
	end
end

local function showProtection(player: Player, profile: Profile)
	player:SetAttribute("Protected", profile.stats.playtime < Balance.STEAL_MIN_PLAYTIME)
end

function StealService.onLoad(player: Player, profile: Profile)
	player:SetAttribute("CarryUntil", 0)
	player:SetAttribute("StolenFrom", 0)
	showProtection(player, profile)
	setShield(player, profile, math.max(profile.shield["until"], CreatureService.now() + Balance.JOIN_SHIELD))
end

function StealService.init()
	CarryService.isStealing = function(player: Player): boolean
		return thefts[player] ~= nil
	end
end

function StealService.onLeave(player: Player)
	StealService.cancel(player)
	if against[player] then
		returnHome(against[player])
	end
	for key, at in table.clone(cooldowns) do
		if at < os.clock() then
			cooldowns[key] = nil
		end
	end
end

function StealService.start()
	local checkAt = 0
	while true do
		task.wait(TICK)
		for _, theft in table.clone(thefts) do
			task.spawn(watch, theft)
		end
		if os.clock() >= checkAt then
			checkAt = os.clock() + PROTECTED_CHECK
			for _, player in game:GetService("Players"):GetPlayers() do
				local profile = Profiles.get(player)
				if profile then
					showProtection(player, profile)
				end
			end
		end
	end
end

return StealService
