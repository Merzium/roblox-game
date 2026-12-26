--!strict
-- Coins and gems counter: plot upgrades, cosmetics and island decor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared.Config.Cosmetics)
local Upgrades = require(Shared.Config.Upgrades)
local Economy = require(Shared.Logic.Economy)
local Profiles = require(script.Parent.Parent.Profiles)
local Replicator = require(script.Parent.Parent.Replicator)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
local ShopService = { actions = {} }
local actions = ShopService.actions :: { [string]: any }

function ShopService.owns(profile: Profile, cosmetic: Cosmetics.Cosmetic): boolean
	return profile.cosmetics.owned[cosmetic.id] == true or (cosmetic.pass ~= nil and profile.passes[cosmetic.pass] == true)
		or (cosmetic.rebirth ~= nil and profile.stats.rebirths >= cosmetic.rebirth)
end

function actions.BuyUpgrade(player: Player, profile: Profile, id: string): (boolean, any)
	if not Upgrades.byId[id] then
		return false, "err_not_found"
	end
	if (Upgrades.byId[id].rebirth or 0) > profile.stats.rebirths then
		return false, "err_need_rebirth"
	end
	local cost = Economy.upgradeCost(id, profile.upgrades[id])
	if not cost then
		return false, "err_max"
	elseif not Profiles.spend(player, cost, "upgrade_" .. id) then
		return false, "err_no_coins"
	end
	profile.upgrades[id] += 1
	Replicator.touch(player, "upgrades")
	if id == "land" then
		QuestsService.bump(player, "expanded", 1)
		Replicator.fx(player, "Expand", { land = profile.upgrades.land })
	end
	return true, { level = profile.upgrades[id] }
end

function actions.BuyCosmetic(player: Player, profile: Profile, id: string): (boolean, any)
	local cosmetic = Cosmetics.byId[id]
	if not cosmetic then
		return false, "err_not_found"
	elseif ShopService.owns(profile, cosmetic) then
		return false, "err_owned"
	elseif not cosmetic.gems then
		return false, if cosmetic.rebirth then "err_need_rebirth" else "err_pass"
	elseif not Profiles.spend(player, cosmetic.gems, "cosmetic_" .. id, "gems") then
		return false, "err_no_gems"
	end
	profile.cosmetics.owned[id] = true
	Replicator.touch(player, "cosmetics")
	return true, nil
end

function actions.EquipCosmetic(player: Player, profile: Profile, id: string, on: boolean): (boolean, any)
	local cosmetic = Cosmetics.byId[id]
	if not cosmetic or cosmetic.kind == "decor" then
		return false, "err_not_found"
	elseif not ShopService.owns(profile, cosmetic) then
		return false, "err_not_owned"
	end
	local worn = profile.cosmetics :: any
	if on then
		worn[cosmetic.kind] = id
	elseif worn[cosmetic.kind] == id then
		worn[cosmetic.kind] = nil
	end
	Replicator.touch(player, "cosmetics")
	return true, nil
end

function actions.PlaceDecor(player: Player, profile: Profile, spot: number, id: string): (boolean, any)
	local cosmetic = Cosmetics.byId[id]
	if spot > Cosmetics.DECOR_SPOTS then
		return false, "err_bad_request"
	elseif id ~= "" and (not cosmetic or cosmetic.kind ~= "decor") then
		return false, "err_not_found"
	elseif id ~= "" and not ShopService.owns(profile, cosmetic) then
		return false, "err_not_owned"
	end
	profile.cosmetics.decor[tostring(spot)] = if id ~= "" then id else nil
	Replicator.touch(player, "cosmetics")
	return true, nil
end

function ShopService.init()
	Replicator.observe("cosmetics", function(player, profile)
		player:SetAttribute("Trail", profile.cosmetics.trail or "")
	end)
end

return ShopService
