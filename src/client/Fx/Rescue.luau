--!strict
-- Which thieves am I allowed to tag? Match what a player carries with an empty nest on my island or a friend's.
local Players = game:GetService("Players")
local Where = require(script.Parent.Where)

local Rescue = {}
local friends: { [number]: boolean } = {}
local NESTS = 12

local function mineOrFriend(ownerId: number): boolean
	local me = Players.LocalPlayer
	if ownerId == me.UserId then
		return true
	elseif ownerId == 0 then
		return false
	end
	if friends[ownerId] == nil then
		friends[ownerId] = false
		task.spawn(function() -- web call: the answer is used from the next scan on
			local ok, yes = pcall(me.IsFriendsWithAsync, me, ownerId)
			friends[ownerId] = ok and yes == true
		end)
	end
	return friends[ownerId]
end

-- Island the Wildling was taken from, or nil when it is none of my business.
function Rescue.source(thief: Player): Model?
	local carrying = thief:GetAttribute("Carrying")
	local folder = workspace:FindFirstChild("Islands")
	if thief == Players.LocalPlayer or type(carrying) ~= "string" or carrying == "" or not folder then
		return nil
	end
	for _, island in folder:GetChildren() do
		local owner = island:GetAttribute("OwnerId")
		if type(owner) == "number" and owner ~= thief.UserId and mineOrFriend(owner) then
			for i = 1, NESTS do
				local slot = Where.piece(island, "Slots/Slot" .. i)
				if slot and slot:GetAttribute("Status") == "away"
					and `{slot:GetAttribute("Species")}|{slot:GetAttribute("Stage")}|{slot:GetAttribute("Form")}|{slot:GetAttribute("Mutation")}` == carrying then
					return island :: Model
				end
			end
		end
	end
	return nil
end

return Rescue
