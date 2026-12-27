--!strict
-- Found objects in someone's arms: picked from the map, carried home, placed... or snatched on the way.
-- They belong to nobody until they are put down in a plot, so losing one never costs saved progress.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Config.Balance)
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)
local Mutations = require(Shared.Config.Mutations)
local Tasks = require(Shared.Config.Tasks)
local World = require(Shared.Config.World)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local CreatureService = require(script.Parent.CreatureService)
local DropService = require(script.Parent.DropService)
local IslandService = require(script.Parent.IslandService)
local KeeperService = require(script.Parent.KeeperService)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
type Found = { species: string, mutation: string, level: number, echo: boolean?, position: Vector3, temper: string }
type Load = { items: { Found }, character: Model, position: Vector3 }

local actions: { [string]: any } = {}
local CarryService = {
	actions = actions,
	-- fn(player, drop) after every pick
	onPick = {} :: { (Player, DropService.Drop) -> () },
	-- set by StealService: a thief's hands are full
	isStealing = function(_: Player): boolean
		return false
	end,
}

local TICK = 0.25
local TELEPORT_STUDS = 60 -- per tick
local JITTER = 0.2
local SNATCH_FORGET = 6 -- a started snatch that was never finished

local loads: { [Player]: Load } = {}
local grace: { [number]: number } = {} -- userId -> until when nobody can snatch from them
local cooldowns: { [string]: number } = {}
local tries: { [Player]: { target: Player, at: number, seconds: number } } = {}
local rng = Random.new()
local charmLuck = 1 -- extra luck of a find while the charm of the daily gift lasts
for _, gift in Tasks.GIFTS :: { any } do
	charmLuck = if gift.luck then gift.luck - 1 else charmLuck
end

-- Speed factor of something in the arms, after the talent that makes it lighter.
function CarryService.slowed(player: Player, factor: number): number
	return 1 - (1 - factor) * (1 - KeeperService.talent(player, "burden"))
end

local function show(player: Player)
	local load = loads[player]
	local keys, species = {}, {}
	for _, item in if load then load.items else {} do
		table.insert(keys, `{item.species}|{item.level}|{item.mutation}`)
		table.insert(species, item.species)
	end
	player:SetAttribute("Carrying", table.concat(keys, ";"))
	IslandService.walkSpeed(player, if load then CarryService.slowed(player, Economy.carrySpeed(species)) else 1)
end

local function takeOut(player: Player, index: number): Found
	local load = loads[player]
	local item = table.remove(load.items, index) :: Found
	if #load.items == 0 then
		loads[player] = nil
	end
	show(player)
	return item
end

local function putIn(player: Player, item: Found)
	local load = loads[player] or { items = {}, character = player.Character :: Model, position = IslandService.characterPosition(player) :: Vector3 }
	loads[player] = load
	table.insert(load.items, item)
	show(player)
end

local function bestOf(load: Load): number
	local best, income = 1, -1
	for i, item in load.items do
		if Economy.objectIncome(item) > income then
			best, income = i, Economy.objectIncome(item)
		end
	end
	return best
end

local function room(player: Player, profile: Profile): boolean
	return #(if loads[player] then loads[player].items else {}) < Economy.upgradeValue("hands", profile.upgrades.hands)
end

-- Why this player cannot take anything right now, or nil.
function CarryService.canTake(player: Player, profile: Profile): string?
	return if CarryService.isStealing(player) then "err_carrying"
		elseif (player:GetAttribute("Trial") or "") ~= "" then "err_in_trial"
		elseif not room(player, profile) then "err_hands_full"
		else nil
end

function CarryService.isCarrying(player: Player): boolean
	return loads[player] ~= nil
end

function CarryService.atHome(player: Player): boolean
	local model = IslandService.model(player)
	local at = IslandService.characterPosition(player)
	return model ~= nil and at ~= nil and World.onPlot(model:GetPivot(), at)
end

-- After the server itself moved the character.
function CarryService.moved(player: Player)
	if loads[player] then
		loads[player].position = IslandService.characterPosition(player) or loads[player].position
	end
end

-- Hands empty: everything goes back to where it was found, as it was: one that had to be won has to be won again.
function CarryService.spill(player: Player)
	local load = loads[player]
	if load then
		loads[player] = nil
		show(player)
		for _, item in load.items do
			DropService.add("lobby", item.position, { species = item.species, mutation = item.mutation, level = item.level, temper = item.temper, spilled = true })
		end
		if player.Parent then
			Replicator.notify(player, "bad", "toast_spilled")
		end
	end
end

---------------------------------------------------------------- picking and putting down
-- Luck of the finder: a plain object may turn out to be a variant when it is caught. Never twice for the same object.
local function lucky(player: Player, profile: Profile, drop: DropService.Drop)
	local luck = KeeperService.talent(player, "fortune")
	if profile.charm > 0 then
		profile.charm -= 1
		luck += charmLuck
		Replicator.touch(player, "charm")
	end
	if drop.mutation == "none" and luck > 0 then
		drop.mutation = Mutations.roll(rng:NextNumber(), luck)
		if drop.mutation ~= "none" then
			Replicator.notify(player, "rare", "toast_lucky", { species = "species_" .. drop.species, mutation = "mutation_" .. drop.mutation })
		end
	end
end

function actions.PickUp(player: Player, profile: Profile, id: string): (boolean, any)
	local drop = DropService.get(id)
	if not drop then
		return false, "err_taken"
	end
	local problem = CarryService.canTake(player, profile)
	if problem then
		return false, problem
	elseif drop.area ~= "lobby" and not profile.biomes[drop.area] then
		return false, "err_locked"
	elseif not IslandService.near(player, drop.position, Balance.PICK_RANGE) then
		return false, "err_too_far"
	elseif drop.temper ~= "" and not drop.won then
		return false, "err_untamed"
	elseif drop.won and drop.won ~= player.UserId and drop.wonUntil > workspace:GetServerTimeNow() then
		return false, "err_not_yours"
	end
	DropService.remove(id)
	if not drop.spilled then
		lucky(player, profile, drop)
	end
	putIn(player, { species = drop.species, mutation = drop.mutation, level = drop.level, position = drop.position, temper = drop.temper })
	if not drop.spilled or profile.stats.picked == 0 then -- the very first one always counts: the tutorial waits for it
		QuestsService.bump(player, "picked", 1)
	end
	for _, fn in CarryService.onPick do
		task.spawn(fn, player, drop)
	end
	return true, { species = drop.species, mutation = drop.mutation }
end

function actions.PlaceCarried(player: Player, profile: Profile, slot: number): (boolean, any)
	local load = loads[player]
	local anchor = IslandService.slot(player, slot)
	if not load then
		return false, "err_hands_empty"
	elseif not CreatureService.slotOpen(profile, slot) or not anchor then
		return false, "err_nest_locked"
	elseif not IslandService.near(player, anchor.Position, Balance.PICK_RANGE) then
		return false, "err_too_far"
	end
	local current, free = CreatureService.inSlot(profile, slot)
	if current and not free then
		return false, "err_away"
	elseif current and Profiles.denCount(profile) >= Profiles.denCapacity(profile) then
		return false, "err_den_full"
	end
	local item = takeOut(player, bestOf(load))
	CreatureService.give(player, profile, item, slot)
	return true, { species = item.species, slot = slot }
end

function actions.StoreCarried(player: Player, profile: Profile): (boolean, any)
	local load = loads[player]
	if not load then
		return false, "err_hands_empty"
	elseif not CarryService.atHome(player) then
		return false, "err_not_home"
	end
	local placed, stored = 0, 0
	while loads[player] do
		local slot = CreatureService.freeSlot(profile)
		if not slot and Profiles.denCount(profile) >= Profiles.denCapacity(profile) then
			break
		end
		CreatureService.give(player, profile, takeOut(player, bestOf(loads[player])), slot)
		placed += if slot then 1 else 0
		stored += if slot then 0 else 1
	end
	if placed + stored == 0 then
		return false, "err_den_full"
	end
	return true, { placed = placed, stored = stored }
end

---------------------------------------------------------------- snatching
local function snatchProblem(player: Player, profile: Profile, target: Player): string?
	local now, other = os.clock(), Profiles.get(target)
	if target == player then
		return "err_self"
	elseif not other or not loads[target] then
		return "err_hands_empty_other"
	elseif KeeperService.veiled(target) then
		return "err_veiled"
	elseif CarryService.isStealing(player) then
		return "err_carrying"
	elseif (player:GetAttribute("Trial") or "") ~= "" then
		return "err_in_trial"
	elseif profile.stats.playtime < Balance.STEAL_MIN_PLAYTIME then
		return "err_steal_new"
	elseif other.stats.playtime < Balance.STEAL_MIN_PLAYTIME then
		return "err_protected"
	elseif CarryService.atHome(target) then
		return "err_safe_home"
	elseif (grace[target.UserId] or 0) > now then
		return "err_grace"
	elseif math.max(cooldowns[tostring(player.UserId)] or 0, cooldowns[`{player.UserId}:{target.UserId}`] or 0) > now then
		return "err_cooldown"
	elseif not room(player, profile) then
		return "err_hands_full"
	elseif not IslandService.near(player, IslandService.characterPosition(target), Balance.SNATCH_RANGE) then
		return "err_too_far"
	end
	return nil
end

function actions.SnatchBegin(player: Player, profile: Profile, target: Player): (boolean, any)
	local problem = snatchProblem(player, profile, target)
	if problem then
		return false, problem
	end
	local seconds = Balance.SNATCH_SECONDS * (1 + KeeperService.talent(target, "ward"))
	tries[player] = { target = target, at = os.clock(), seconds = seconds }
	Replicator.notify(target, "alarm", "toast_snatch_alarm", { name = player.DisplayName })
	return true, { seconds = seconds }
end

function actions.Snatch(player: Player, profile: Profile, target: Player): (boolean, any)
	local try, now = tries[player], os.clock()
	if not try or try.target ~= target or now - try.at > SNATCH_FORGET then
		return false, "err_too_soon"
	elseif now - try.at < try.seconds - JITTER then
		return false, "err_too_soon"
	end
	tries[player] = nil
	local problem = snatchProblem(player, profile, target)
	if problem then
		return false, problem
	end
	local item = takeOut(target, bestOf(loads[target]))
	putIn(player, item)
	cooldowns[tostring(player.UserId)] = now + Balance.SNATCH_COOLDOWN
	cooldowns[`{player.UserId}:{target.UserId}`] = now + Balance.SNATCH_PAIR_COOLDOWN
	grace[target.UserId] = now + Balance.SNATCH_GRACE
	QuestsService.bump(player, "snatched", 1)
	local coins = math.ceil(Economy.objectIncome(item) * Balance.SNATCH_COIN_SECONDS)
	Profiles.earn(target, coins, "snatched")
	local args = { name = player.DisplayName, victim = target.DisplayName, species = "species_" .. item.species, coins = Format.number(coins) }
	Replicator.notify(target, "bad", "toast_snatched", args)
	Replicator.notify(player, "rare", "toast_snatch_done", args)
	for _, who in { player, target } do
		Replicator.fx(who, "Snatch", { by = player.DisplayName, from = target.DisplayName, species = item.species })
	end
	return true, { species = item.species, mutation = item.mutation }
end

---------------------------------------------------------------- lifecycle
function CarryService.onLoad(player: Player)
	player:SetAttribute("Carrying", "")
end

function CarryService.onLeave(player: Player)
	CarryService.spill(player)
	tries[player] = nil
	for key, at in table.clone(cooldowns) do
		if at < os.clock() then
			cooldowns[key] = nil
		end
	end
end

function CarryService.start()
	while true do
		task.wait(TICK)
		for player, load in table.clone(loads) do
			local position = IslandService.characterPosition(player)
			if not position or player.Character ~= load.character or (position - load.position).Magnitude > TELEPORT_STUDS then
				CarryService.spill(player)
			else
				load.position = position
			end
		end
	end
end

return CarryService
