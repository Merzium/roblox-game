--!strict
-- Live sets of tagged instances. StreamingEnabled adds and removes them, so nobody may cache GetTagged.
local CollectionService = game:GetService("CollectionService")

local Tagged = {}
local sets: { [string]: { [Instance]: true } } = {}

function Tagged.set(tag: string): { [any]: true }
	local known = sets[tag]
	local set: { [any]: true } = known or {}
	if not known then
		sets[tag] = set
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(i)
			set[i] = true
		end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(i)
			set[i] = nil :: any
		end)
		for _, i in CollectionService:GetTagged(tag) do
			set[i] = true
		end
	end
	return set
end

-- Position of a part, attachment or model; nil while a model is only half streamed in.
function Tagged.position(i: any): Vector3?
	if i:IsA("BasePart") then
		return i.Position
	elseif i:IsA("Model") then
		return if i.PrimaryPart then i.PrimaryPart.Position else nil
	elseif i:IsA("Attachment") then
		return i.WorldPosition
	end
	return nil
end

return Tagged
