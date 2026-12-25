--!strict
-- What an owner can do with Wildlings: plant, place, store, feed, evolve, release, lock, collect coins.
local Shared = game:GetService("ReplicatedStorage").Shared
local Economy = require(Shared.Logic.Economy)
local Growth = require(Shared.Logic.Growth)
local Items = require(Shared.Config.Items)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local CreatureService = require(script.Parent.CreatureService)
local IslandService = require(script.Parent.IslandService)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
local actions: { [string]: any } = {}

local COLLECT_RANGE = 25
local RELEASE_SECONDS = 30 -- release pays this much of the Wildling's own income, below any seed price

local rng = Random.new()

local function unlocked(profile: Profile, slot: number): boolean
	return slot <= Economy.upgradeValue("slots", profile.upgrades.slots)
end

local function slotsChanged(player: Player, profile: Profile, slot: number)
	Replicator.touch(player, "slots")
	CreatureService.changed(player, profile, slot)
end

function actions.Plant(player: Player, profile: Profile, uid: string, slot: number): (boolean, any)
	local seed, key = profile.seeds[uid], tostring(slot)
	if not seed then
		return false, "err_not_found"
	elseif not unlocked(profile, slot) then
		return false, "err_nest_locked"
	elseif profile.slots[key] then
		return false, "err_nest_taken"
	end
	profile.seeds[uid] = nil
	profile.creatures[uid] = Growth.new(uid, seed.species, seed.stats, Growth.rollMutation(rng:NextNumber()))
	profile.slots[key] = uid
	Replicator.touch(player, "seeds")
	slotsChanged(player, profile, slot)
	QuestsService.bump(player, "planted", 1)
	return true, {}
end

-- Onto a taken nest it swaps, so a full den never blocks rearranging.
function actions.Place(player: Player, profile: Profile, uid: string, slot: number): (boolean, any)
	if not profile.creatures[uid] then
		return false, "err_not_found"
	elseif Profiles.slotOf(profile, uid) then
		return false, "err_not_in_den"
	elseif not unlocked(profile, slot) then
		return false, "err_nest_locked"
	end
	local current, free = CreatureService.inSlot(profile, slot)
	if current and not free then
		return false, "err_away"
	end
	profile.slots[tostring(slot)] = uid
	slotsChanged(player, profile, slot)
	return true, {}
end

function actions.Store(player: Player, profile: Profile, slot: number): (boolean, any)
	local c, free = CreatureService.inSlot(profile, slot)
	if not c then
		return false, "err_nest_empty"
	elseif not free then
		return false, "err_away"
	elseif Profiles.denCount(profile) >= Profiles.denCapacity(profile) then
		return false, "err_den_full"
	end
	profile.slots[tostring(slot)] = nil
	slotsChanged(player, profile, slot)
	return true, {}
end

function actions.Feed(player: Player, profile: Profile, slot: number, id: string, count: number): (boolean, any)
	local c, free = CreatureService.inSlot(profile, slot)
	local item = Items.byId[id]
	if not c then
		return false, "err_nest_empty"
	elseif not free then
		return false, "err_away"
	elseif not item or item.kind ~= "food" then
		return false, "err_not_food"
	elseif c.stage >= 4 then
		return false, "err_evolved"
	elseif (profile.items[id] or 0) < 1 then
		return false, "err_no_items"
	end
	local eaten, ups = CreatureService.eat(player, profile, slot, c, id, count)
	return true, { eaten = eaten, stageUps = ups, stage = c.stage }
end

function actions.Evolve(player: Player, profile: Profile, slot: number): (boolean, any)
	local c, free = CreatureService.inSlot(profile, slot)
	if not c then
		return false, "err_nest_empty"
	elseif not free then
		return false, "err_away"
	elseif c.stage ~= 3 then
		return false, if c.stage > 3 then "err_evolved" else "err_not_adult"
	end
	local coins, materials = Growth.evolveCost(c.species)
	for id, n in materials do
		if (profile.items[id] or 0) < n then
			return false, "err_no_items"
		end
	end
	if not Profiles.spend(player, coins, "evolve") then
		return false, "err_no_coins"
	end
	for id, n in materials do
		Profiles.takeItem(player, id, n)
	end
	local _, share = Growth.resolveForm(c)
	Growth.evolve(c)
	QuestsService.bump(player, "evolved", 1)
	Replicator.fxAll("Evolve", { island = IslandService.index(player), slot = slot, species = c.species, form = c.form })
	CreatureService.discover(player, profile, c, c.species .. ":" .. c.form)
	CreatureService.changed(player, profile, slot)
	return true, { form = c.form, share = share }
end

function actions.Release(player: Player, profile: Profile, uid: string): (boolean, any)
	local c = profile.creatures[uid]
	if not c then
		return false, "err_not_found"
	elseif Profiles.slotOf(profile, uid) then
		return false, "err_not_in_den"
	elseif c.locked then
		return false, "err_favorite"
	end
	local coins = math.max(1, math.floor(Economy.creatureIncome(CreatureService.publicCopy(c)) * RELEASE_SECONDS))
	profile.creatures[uid] = nil
	Replicator.touch(player, "creatures")
	Profiles.earn(player, coins, "release")
	return true, { coins = coins }
end

function actions.SetLocked(player: Player, profile: Profile, uid: string, on: boolean): (boolean, any)
	local c = profile.creatures[uid]
	if not c then
		return false, "err_not_found"
	end
	c.locked = on
	Replicator.touch(player, "creatures")
	return true, {}
end

function actions.Collect(player: Player, profile: Profile): (boolean, any)
	if profile.upgrades.collector == 0 and not IslandService.near(player, IslandService.position(player, "CollectPad"), COLLECT_RANGE) then
		return false, "err_too_far"
	end
	local amount = CreatureService.emptyPot(player, profile)
	if amount == 0 then
		return false, "err_pot_empty"
	end
	QuestsService.bump(player, "collected", 1)
	Replicator.fx(player, "Collect", { amount = amount })
	return true, { amount = amount }
end

return { actions = actions }
