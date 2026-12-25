--!strict
-- Local cooldown look of a ResourceNode: its Fruit parts vanish when gathered and bounce back when ripe.
-- State is kept by NodeId, so a node that streams out and in again keeps its cooldown.
local Anim = require(script.Parent.Anim)
local Tagged = require(script.Parent.Tagged)

local Fruit = {}
local ripeAt: { [string]: number } = {}

local function fruits(node: Instance): { BasePart }
	local out = {}
	for _, d in node:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Fruit") then
			table.insert(out, d)
		end
	end
	return out
end

local function hide(node: Instance)
	for _, p in fruits(node) do
		p.LocalTransparencyModifier = 1
	end
end

local function show(node: Instance)
	for i, p in fruits(node) do
		local size: Vector3 = (p:GetAttribute("FullSize") :: any) or p.Size
		p:SetAttribute("FullSize", size)
		p.LocalTransparencyModifier = 0
		Anim.run(0.45 + i * 0.04, function(u)
			p.Size = size * math.max(0.05, Anim.back(u))
		end)
	end
end

function Fruit.ready(node: Instance): boolean
	return (ripeAt[node:GetAttribute("NodeId") :: string] or 0) <= os.clock()
end

local function wait(node: Instance)
	local id = node:GetAttribute("NodeId") :: string
	local at = ripeAt[id]
	hide(node)
	task.delay(at - os.clock(), function()
		if ripeAt[id] == at and node.Parent then
			show(node)
		end
	end)
end

function Fruit.picked(node: Instance, cooldown: number)
	ripeAt[node:GetAttribute("NodeId") :: string] = os.clock() + cooldown
	wait(node)
end

function Fruit.start()
	Tagged.set("ResourceNode")
	game:GetService("CollectionService"):GetInstanceAddedSignal("ResourceNode"):Connect(function(node)
		-- descendants arrive with the model only when it is Atomic, so look one frame later
		task.defer(function()
			if not Fruit.ready(node) then
				wait(node)
			end
		end)
	end)
end

return Fruit
