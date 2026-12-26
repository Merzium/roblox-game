--!strict
-- Which thieves am I allowed to tag? Those who carry something stolen from me or from a friend.
local Players = game:GetService("Players")

local Rescue = {}
local friends: { [number]: boolean } = {}

function Rescue.allowed(thief: Player): boolean
	local me, owner = Players.LocalPlayer, thief:GetAttribute("StolenFrom") :: number? or 0
	if thief == me or owner == 0 then
		return false
	elseif owner == me.UserId then
		return true
	end
	if friends[owner] == nil then
		friends[owner] = false
		task.spawn(function() -- web call: the answer is used from the next scan on
			local ok, yes = pcall(me.IsFriendsWithAsync, me, owner)
			friends[owner] = ok and yes == true
		end)
	end
	return friends[owner]
end

return Rescue
