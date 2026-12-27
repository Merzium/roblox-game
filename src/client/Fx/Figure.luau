--!strict
-- A sculpted prop that moves (assets/meshes/<name>.json), or its twin made of Parts (Fx/PropParts) until the mesh is ready.
--   local f = Figure.new("Memory", 1)   f:pose(cframe, t)   f:glow(color)   f:show(false)   f:destroy()
-- Every limb plays the movements it was built with; `extra` turns or moves limbs on top of that, about their pivot.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MeshLibrary = require(ReplicatedStorage.Shared.Visual.MeshLibrary)
local Emit = require(script.Parent.Emit)
local Limbs = require(script.Parent.Limbs)
local PropParts = require(script.Parent.PropParts)

local Figure = {}
Figure.__index = Figure

export type Figure = typeof(setmetatable({} :: {
	name: string, scale: number, model: Model, rough: boolean, shown: boolean, size: number, tint: Color3?, clear: number,
	parts: { BasePart }, rests: { CFrame }, sizes: { Vector3 }, alphas: { number }, limbs: { string }, lit: { BasePart },
	moves: { [string]: { Limbs.Move } }, pivots: { [string]: Vector3 }, frames: { CFrame }, poses: { [string]: CFrame },
}, Figure))

local fallbacks: { [string]: Model } = {}

local function source(name: string): (Model, boolean)
	local sculpted = MeshLibrary.template(name)
	if sculpted then
		return sculpted, false
	end
	fallbacks[name] = fallbacks[name] or PropParts.build(name)
	return fallbacks[name], true
end

local function build(self: Figure)
	local from, rough = source(self.name)
	local model, k = from:Clone(), self.scale
	self.model, self.rough = model, rough
	self.parts, self.rests, self.sizes, self.alphas, self.limbs, self.lit = {}, {}, {}, {}, {}, {}
	self.moves, self.pivots, self.frames, self.poses = {}, {}, {}, {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "Root" then
			local rest = p.CFrame
			table.insert(self.parts, p)
			table.insert(self.rests, rest.Rotation + rest.Position * k)
			table.insert(self.sizes, p.Size * k)
			table.insert(self.alphas, p.Transparency)
			table.insert(self.limbs, (p:GetAttribute("Limb") :: string?) or "Body")
			p.Size *= k
			if p.Material == Enum.Material.Neon then
				table.insert(self.lit, p)
			end
		end
	end
	for name, value in model:GetAttributes() do
		if string.sub(name, 1, 6) == "Pivot_" then
			local limb = string.sub(name, 7)
			self.pivots[limb] = value :: any * k
			self.moves[limb] = Limbs.parse((model:GetAttribute("Move_" .. limb) :: string?) or "")
		end
	end
	self.size = 1
	model.Parent = if self.shown then Emit.root() else nil
	if self.tint then
		self:glow(self.tint)
	end
	if self.clear > 0 then
		self:fade(self.clear)
	end
end

function Figure.new(name: string, scale: number?): Figure
	local self: Figure = setmetatable({ name = name, scale = scale or 1, shown = true, clear = 0 } :: any, Figure)
	build(self)
	return self
end

-- size: 0 .. 1 while it grows or shrinks away. energy: how big its own movements are.
function Figure.pose(self: Figure, cf: CFrame, t: number, extra: { [string]: CFrame }?, size: number?, energy: number?)
	if self.rough and MeshLibrary.template(self.name) then -- the sculpted one just arrived
		self.model:Destroy()
		build(self)
	end
	local k = math.max(size or 1, 0.01)
	local poses = self.poses
	for limb, moves in self.moves do
		local pivot = self.pivots[limb]
		local frame = Limbs.frame(moves, pivot, self.scale, t, energy or 1, 0, 0, false)
		local more = extra and extra[limb]
		poses[limb] = if more then frame * CFrame.new(pivot) * more * CFrame.new(-pivot) else frame
	end
	local resize = k ~= self.size
	self.size = k
	for i, p in self.parts do
		local pose = poses[self.limbs[i]]
		local at = if pose then pose * self.rests[i] else self.rests[i]
		if resize then
			p.Size = self.sizes[i] * k
		end
		self.frames[i] = cf * (if k == 1 then at else at.Rotation + at.Position * k)
	end
	workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function Figure.glow(self: Figure, color: Color3)
	self.tint = color
	for _, p in self.lit do
		p.Color = color
	end
end

-- 0 = as built, 1 = gone
function Figure.fade(self: Figure, clear: number)
	self.clear = clear
	for i, p in self.parts do
		p.Transparency = 1 - (1 - self.alphas[i]) * (1 - clear)
	end
end

function Figure.show(self: Figure, on: boolean)
	if on ~= self.shown then
		self.shown = on
		self.model.Parent = if on then Emit.root() else nil
	end
end

function Figure.destroy(self: Figure)
	self.model:Destroy()
end

return Figure
