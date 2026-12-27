--!strict
-- The colour of a player: the one of the trail they wear, or one of their own that never changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)

local rgb = Color3.fromRGB
local OWN = { rgb(87, 214, 255), rgb(255, 146, 92), rgb(150, 236, 120), rgb(255, 122, 178), rgb(255, 214, 92), rgb(176, 140, 255), rgb(96, 232, 206), rgb(255, 104, 104) }

return function(player: Player): Color3
	local trail = Cosmetics.byId[player:GetAttribute("Trail") :: any]
	return if trail then trail.color else OWN[player.UserId % #OWN + 1]
end
