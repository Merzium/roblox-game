--!strict
-- Puts the sculpted model over every map prop tagged MeshProp (Model; PrimaryPart Root = where it stands; attributes Mesh and
-- MeshScale). Its child `Fallback`, the same thing made of Parts, is what players see until then, or always if meshes are off.
-- Colliders are other, invisible, children: the physics never changes.
-- Limbs that were built with a movement (orbiting rings, flames, hanging fruit) play it while the player is near.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MeshLibrary = require(ReplicatedStorage.Shared.Visual.MeshLibrary)

local Client = script.Parent.Parent
local Limbs = require(Client.Fx.Limbs)
local Quality = require(Client.Fx.Quality)
local Tagged = require(Client.Fx.Tagged)
local Where = require(Client.Fx.Where)

local MeshProps = {}
local EVERY = 0.5
local PER_PASS = 40
local NEAR = 150
type Moving = { prop: any, cf: CFrame, scale: number, parts: { BasePart }, rests: { CFrame }, limbs: { string }, frames: { CFrame }, moves: { [string]: { Limbs.Move } }, pivots: { [string]: Vector3 } }
local moving: { Moving } = {}
local covered: { [any]: Instance } = {} -- prop -> its Fallback, kept out of the world

local function animate(prop: any, model: Model, cf: CFrame)
	local one: Moving = { prop = prop, cf = cf, scale = prop:GetAttribute("MeshScale") or 1, parts = {}, rests = {}, limbs = {}, frames = {}, moves = {}, pivots = {} }
	for name, spec in model:GetAttributes() do
		if string.sub(name, 1, 5) == "Move_" and spec ~= "" then
			local limb = string.sub(name, 6)
			one.moves[limb] = Limbs.parse(spec :: any)
			one.pivots[limb] = (model:GetAttribute("Pivot_" .. limb) :: any) * one.scale
		end
	end
	for _, part in model:GetChildren() do
		local limb = part:GetAttribute("Limb") :: any
		if part:IsA("BasePart") and limb and one.moves[limb] then
			table.insert(one.parts, part)
			table.insert(one.rests, (cf:ToObjectSpace(part.CFrame)))
			table.insert(one.limbs, limb)
		end
	end
	if #one.parts > 0 then
		table.insert(moving, one)
	end
end

function MeshProps.move(t: number)
	local from = Where.position()
	if not from or #moving == 0 or Quality.tier == 1 then
		return
	end
	for _, one in moving do
		if (one.cf.Position - from).Magnitude < NEAR * math.max(1, one.scale) then
			local poses: { [string]: CFrame } = {}
			for limb, moves in one.moves do
				poses[limb] = Limbs.frame(moves, one.pivots[limb], one.scale, t, 1, 0, 0, false)
			end
			for i, limb in one.limbs do
				one.frames[i] = one.cf * poses[limb] * one.rests[i]
			end
			workspace:BulkMoveTo(one.parts, one.frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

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
		animate(prop, model, root.CFrame)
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
	for i = #moving, 1, -1 do
		if not moving[i].prop.Parent then
			table.remove(moving, i)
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
	RunService.Heartbeat:Connect(function()
		MeshProps.move(os.clock())
	end)
	task.spawn(function()
		while MeshLibrary.available do
			MeshProps.pass()
			task.wait(EVERY)
		end
	end)
end

return MeshProps
