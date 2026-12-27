--!strict
-- The gift of the day: one of three, all in plain sight. A missed day costs nothing and there is nothing to keep up.
local Shared = game:GetService("ReplicatedStorage").Shared
local Tasks = require(Shared.Config.Tasks)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
local MAX_CHARM = 1000 -- as in ProfileSchema

local actions: { [string]: any } = {}

function actions.ClaimGift(player: Player, profile: Profile, id: string): (boolean, any)
	local today, gift = QuestsService.today(), nil :: any
	for _, g in Tasks.GIFTS do
		gift = if g.id == id then g else gift
	end
	if not gift then
		return false, "err_not_found"
	elseif not QuestsService.tutorialDone(profile) then -- its coins would skip the first steps
		return false, "err_tutorial"
	elseif profile.gift >= today then
		return false, "err_claimed"
	end
	profile.gift = today
	Replicator.touch(player, "gift")
	if gift.coins then
		local coins = math.floor(math.max(gift.coins, (Replicator.value(player, "income") or 0) * 60 * gift.minutes))
		Profiles.earn(player, coins, "gift")
		return true, { id = id, coins = coins }
	elseif gift.gems then
		Profiles.earn(player, gift.gems, "gift", "gems")
		return true, { id = id, gems = gift.gems }
	end
	profile.charm = math.min(MAX_CHARM, profile.charm + gift.finds)
	Replicator.touch(player, "charm")
	return true, { id = id, finds = gift.finds }
end

return { actions = actions }
