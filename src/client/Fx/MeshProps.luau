--!strict
-- Puts the sculpted model over every map prop tagged MeshProp (Model; PrimaryPart Root = where it stands; attributes Mesh and
-- MeshScale). Its child `Fallback`, the same thing made of Parts, is what players see until then, or always if meshes are off.
-- Colliders are other, invisible, children: the physics never changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MeshLibrary = require(ReplicatedStorage.Shared.Visual.MeshLibrary)

local Client = script.Parent.Parent
local Tagged = require(Client.Fx.Tagged)
local Where = require(Client.Fx.Where)

local MeshProps = {}
local EVERY = 0.5
local PER_PASS = 40
local covered: { [any]: Instance } = {} -- prop -> its Fallback, kept out of the world

local function cover(prop: any): boolean
	local root, fallback = prop.PrimaryPart, prop:FindFirstChild("Fallback")
	if not root or not fallback then
		return false -- still streaming in
	end
	local model = MeshLibrary.place(prop:GetAttribute("Mesh"), root.CFrame, prop:GetAttribute("MeshScale"), prop)
	if model then
		model.Name = "Sculpted"
		covered[prop] = fallback
		fallback.Parent = nil
	end
	return model ~= nil
end

function MeshProps.pass()
	for prop, fallback in covered do
		if not prop.Parent then -- streamed out
			fallback:Destroy()
			covered[prop] = nil
		end
	end
	local from, todo: { { prop: any, distance: number } } = Where.position(), {}
	for prop in Tagged.set("MeshProp") do
		local at = not covered[prop] and Tagged.position(prop)
		if at then
			table.insert(todo, { prop = prop, distance = if from then (at :: Vector3 - from).Magnitude else 0 })
		end
	end
	table.sort(todo, function(a: any, b: any) -- what is close first: that also decides which meshes are built first
		return a.distance < b.distance
	end)
	local left = PER_PASS
	for _, one in todo do
		if left > 0 and cover(one.prop) then
			left -= 1
		end
	end
end

function MeshProps.start()
	task.spawn(function()
		while MeshLibrary.available do
			MeshProps.pass()
			task.wait(EVERY)
		end
	end)
end

return MeshProps
