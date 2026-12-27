--!strict
-- Puts the sculpted model over every map prop tagged MeshProp (Model; PrimaryPart Root = where it stands; attributes Mesh and
-- MeshScale). Its child `Fallback`, the same thing made of Parts, is what players see until then, or always if meshes are off.
-- Colliders are other, invisible, children: the physics never changes.
-- Limbs that were built with a movement (orbiting rings, flames, hanging fruit) play it while the player is near.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local MeshLibrary = require(ReplicatedStorage.Shared.Visual.MeshLibrary)
local ThemeTint = require(ReplicatedStorage.Shared.Visual.ThemeTint)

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
-- What a sanctuary theme paints on the props of an island, by the start of their name: role of the mesh -> role of the theme.
local THEMED: { [string]: { [string]: string } } = {
	WorldTree = { Secondary = "leaf", Glow = "glow" },
	Pedestal = { Primary = "stone", Glow = "glow" },
}
local themed: { [any]: { island: Instance, theme: string, roles: { [string]: string }, parts: { [BasePart]: Color3 } } } = {}
local covered: { [any]: { root: BasePart, fallback: Instance, model: Model } } = {} -- the Fallback is kept out of the world
local home: Folder? = nil -- ours: what hangs from an instance of the server is streamed out piece by piece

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

local function dress(prop: any, model: Model)
	local islands = workspace:FindFirstChild("Islands")
	local roles = THEMED[string.match(prop:GetAttribute("Mesh"), "^%a+") or ""]
	if not islands or not roles or not prop:IsDescendantOf(islands) then
		return
	end
	local island: Instance = prop
	while island.Parent and island.Parent ~= islands do
		island = island.Parent :: Instance
	end
	local parts = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and roles[part:GetAttribute("Role") :: any] then
			parts[part] = part.Color
		end
	end
	themed[prop] = { island = island, theme = "", roles = roles, parts = parts }
end

local function repaint()
	for prop, one in themed do
		local theme = (one.island:GetAttribute("Theme") :: string?) or ""
		if theme ~= one.theme then
			one.theme = theme
			local cosmetic: any = Cosmetics.byId[theme]
			for part, base in one.parts do
				part.Color = if cosmetic then ThemeTint(base, cosmetic.palette, one.roles[part:GetAttribute("Role") :: any]) else base
			end
		end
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
	if not root or not root:IsDescendantOf(workspace) or not fallback then
		return false -- still streaming in
	end
	if not home then
		local folder = Instance.new("Folder")
		folder.Name, folder.Parent = "SculptedProps", workspace
		home = folder
	end
	local model = MeshLibrary.place(prop:GetAttribute("Mesh"), root.CFrame, prop:GetAttribute("MeshScale"), home)
	if model then
		model.Name = "Sculpted"
		covered[prop] = { root = root, fallback = fallback, model = model }
		fallback.Parent = nil
		animate(prop, model, root.CFrame)
		dress(prop, model)
	end
	return model ~= nil
end

function MeshProps.pass()
	for prop, one in covered do
		if not one.root:IsDescendantOf(workspace) then -- streamed out or taken away; the same instances may come back
			covered[prop], themed[prop] = nil, nil
			one.model:Destroy()
			pcall(function() -- fails when the server destroyed it
				one.fallback.Parent = prop
			end)
		end
	end
	for i = #moving, 1, -1 do
		if not covered[moving[i].prop] then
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
	repaint()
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
