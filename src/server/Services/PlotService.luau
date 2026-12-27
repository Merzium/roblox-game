--!strict
-- What an owner can do in their plot: place, store, level up, sell, lock, collect coins and be reborn.
local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Config.Balance)
local Economy = require(Shared.Logic.Economy)
local Keeper = require(Shared.Config.Keeper)
local Upgrades = require(Shared.Config.Upgrades)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local TradeJournal = require(Server.TradeJournal)
local CreatureService = require(script.Parent.CreatureService)
local IslandService = require(script.Parent.IslandService)
local KeeperService = require(script.Parent.KeeperService)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
local actions: { [string]: any } = {}

local COLLECT_RANGE = 25

-- Onto a taken pedestal it swaps, so a full storage never blocks rearranging.
function actions.Place(player: Player, profile: Profile, uid: string, slot: number): (boolean, any)
	if not profile.creatures[uid] then
		return false, "err_not_found"
	elseif Profiles.slotOf(profile, uid) then
		return false, "err_not_in_den"
	elseif not CreatureService.slotOpen(profile, slot) then
		return false, "err_nest_locked"
	end
	local current, free = CreatureService.inSlot(profile, slot)
	if current and not free then
		return false, "err_away"
	end
	profile.slots[tostring(slot)] = uid
	CreatureService.changed(player, profile, slot)
	Replicator.fxAll("Placed", { island = IslandService.index(player), slot = slot })
	return true, {}
end

function actions.Store(player: Player, profile: Profile, slot: number): (boolean, any)
	local o, free = CreatureService.inSlot(profile, slot)
	if not o then
		return false, "err_nest_empty"
	elseif not free then
		return false, "err_away"
	elseif Profiles.denCount(profile) >= Profiles.denCapacity(profile) then
		return false, "err_den_full"
	end
	profile.slots[tostring(slot)] = nil
	CreatureService.changed(player, profile, slot)
	return true, {}
end

function actions.LevelUp(player: Player, profile: Profile, uid: string, count: number): (boolean, any)
	local o = profile.creatures[uid]
	local slot = o and tonumber(Profiles.slotOf(profile, uid) or "")
	if not o then
		return false, "err_not_found"
	elseif slot and not select(2, CreatureService.inSlot(profile, slot)) then
		return false, "err_away"
	elseif not Economy.levelCost(o) then
		return false, "err_max"
	end
	local from, thrift = o.level, Keeper.talent(profile.talents, "thrift")
	while o.level - from < count do
		local cost = Economy.levelCost(o, thrift)
		if not cost or not Profiles.spend(player, cost, "level") then
			break
		end
		o.level += 1
	end
	if o.level == from then
		return false, "err_no_coins"
	end
	CreatureService.changed(player, profile, slot)
	QuestsService.bump(player, "leveled", o.level - from)
	local stage = Economy.stage(o.level)
	local evolved = stage - Economy.stage(from)
	KeeperService.xp(player, "evolve", Keeper.XP.evolve * evolved)
	if slot then
		Replicator.fxAll("LevelUp", { island = IslandService.index(player), slot = slot, stage = stage, evolved = evolved > 0 })
	end
	return true, { level = o.level }
end

function actions.Sell(player: Player, profile: Profile, uid: string): (boolean, any)
	local o = profile.creatures[uid]
	if not o then
		return false, "err_not_found"
	elseif Profiles.slotOf(profile, uid) then
		return false, "err_not_in_den"
	elseif o.locked then
		return false, "err_favorite"
	end
	local coins = Economy.sellPrice(o)
	profile.creatures[uid] = nil
	Replicator.touch(player, "creatures")
	Profiles.earn(player, coins, "sell")
	return true, { coins = coins }
end

function actions.SetLocked(player: Player, profile: Profile, uid: string, on: boolean): (boolean, any)
	local o = profile.creatures[uid]
	if not o then
		return false, "err_not_found"
	end
	o.locked = on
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

-- Coins, object levels and the land and production upgrades start over. Objects, codex, zones, gems and cosmetics stay.
function actions.Rebirth(player: Player, profile: Profile): (boolean, any)
	local cost = Economy.rebirthCost(profile.stats.rebirths)
	if not cost then
		return false, "err_max"
	elseif CreatureService.isHeld(profile) then
		return false, "err_steal_active"
	end
	for uid in profile.creatures do
		if TradeJournal.frozen[uid] then
			return false, "err_trade_frozen"
		end
	end
	if not Profiles.spend(player, cost, "rebirth") then
		return false, "err_no_coins"
	end
	Profiles.spend(player, profile.coins, "rebirth")
	profile.pot = 0
	for _, u in Upgrades.list do
		if u.resets then
			profile.upgrades[u.id] = 0
		end
	end
	for _, o in profile.creatures do
		o.level = 1
	end
	QuestsService.bump(player, "rebirths", 1)
	for slot = 1, Economy.SLOTS do -- objects on land that closed go to storage, even over its limit
		if not CreatureService.slotOpen(profile, slot) then
			profile.slots[tostring(slot)] = nil
		end
	end
	Profiles.earn(player, Balance.START_COINS, "rebirth")
	Profiles.earn(player, Balance.REBIRTH_GEMS, "rebirth", "gems")
	for _, key in { "pot", "upgrades", "creatures", "slots", "stats" } do
		Replicator.touch(player, key)
	end
	CreatureService.refreshAll(player, profile)
	Replicator.fxAll("Rebirth", { island = IslandService.index(player), name = player.DisplayName })
	Replicator.notifyAll("rare", "toast_rebirth", { name = player.DisplayName, n = profile.stats.rebirths })
	return true, { rebirths = profile.stats.rebirths }
end

return { actions = actions }
