--!strict
-- Builds the finished look of an object: template -> level (four looks) -> variant.
-- Pure function of its inputs. Used by the island renderer and by every ViewportFrame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = script.Parent.Parent.Config
local Balance = require(Config.Balance)
local Economy = require(script.Parent.Parent.Logic.Economy)
local Mutations = require(Config.Mutations)

type Palette = { Primary: Color3, Secondary: Color3, Accent: Color3, Glow: Color3, Iris: Color3 }
local rgb = Color3.fromRGB

local MUTATIONS: { [string]: Palette } = {
	golden = { Primary = rgb(255, 196, 44), Secondary = rgb(255, 242, 184), Accent = rgb(214, 128, 24), Glow = rgb(255, 250, 200), Iris = rgb(200, 120, 10) },
	crystal = { Primary = rgb(120, 214, 255), Secondary = rgb(226, 250, 255), Accent = rgb(150, 150, 255), Glow = rgb(200, 255, 255), Iris = rgb(60, 150, 240) },
	electric = { Primary = rgb(62, 74, 150), Secondary = rgb(156, 176, 244), Accent = rgb(255, 226, 74), Glow = rgb(112, 222, 255), Iris = rgb(70, 190, 255) },
	dark = { Primary = rgb(52, 36, 78), Secondary = rgb(104, 78, 146), Accent = rgb(214, 60, 120), Glow = rgb(196, 90, 255), Iris = rgb(255, 60, 90) },
	mutant = { Primary = rgb(128, 208, 58), Secondary = rgb(214, 255, 140), Accent = rgb(166, 74, 214), Glow = rgb(190, 255, 60), Iris = rgb(150, 40, 200) },
}
-- Growth per limb group (baby, young, adult, evolved): babies are mostly head.
local PROPORTION: { [string]: { number } } = {
	Head = { 1.32, 1.15, 1, 1 },
	Ear = { 0.8, 0.95, 1, 1 },
	Tail = { 0.75, 0.9, 1, 1 },
	Wing = { 0.7, 0.85, 1, 1.12 },
}
local BIG_EYES = { 1.22, 1.1, 1, 1 }
local EYE_PARTS = { Sclera = true, Lid = true, Pupil = true, Iris = true, Shine = true }
local SPARKS = 5
local SPARKLY = { electric = true, dark = true, mutant = true, rainbow = true }

local CreatureModel = { EYE_PARTS = EYE_PARTS }

local function wrapHue(h: number): number
	return h - math.floor(h)
end

-- Moves `color` to the new palette tone but keeps its shade relative to the species' own tone.
local function retint(color: Color3, base: Color3, tone: Color3): Color3
	local h, s, v = color:ToHSV()
	local bh, bs, bv = base:ToHSV()
	local th, ts, tv = tone:ToHSV()
	local dh = wrapHue(h - bh + 0.5) - 0.5
	return Color3.fromHSV(
		wrapHue(th + math.clamp(dh, -0.05, 0.05)),
		math.clamp(ts + (s - bs) * 0.5, 0, 1),
		math.clamp(tv + (v - bv) * 0.8, 0.12, 1)
	)
end

local function prismatic(role: string, at: Vector3): Color3
	local hue = wrapHue(0.52 + at.Y * 0.11 + at.X * 0.03 - at.Z * 0.05)
	if role == "Primary" then
		return Color3.fromHSV(hue, 0.5, 1)
	elseif role == "Secondary" then
		return Color3.fromHSV(hue, 0.13, 1)
	elseif role == "Accent" then
		return Color3.fromHSV(wrapHue(hue + 0.45), 0.62, 1)
	end
	return Color3.fromHSV(wrapHue(hue + 0.25), 0.4, 1)
end

local function colorOf(part: BasePart, model: Model, mutation: string): Color3
	local role = part:GetAttribute("Role") :: string
	local eye = role == "Eye"
	if eye and part.Name ~= "Iris" then
		return part.Color
	end
	if mutation == "rainbow" then
		return prismatic(if eye then "Accent" else role, part.CFrame.Position)
	end
	local look = MUTATIONS[mutation]
	if not look then
		return part.Color
	end
	local tone = (look :: any)[if eye then "Iris" else role]
	return if eye then tone else retint(part.Color, (model:GetAttribute("Base_" .. role) :: Color3?) or part.Color, tone)
end

local function template(species: string): Model
	local assets = ReplicatedStorage:WaitForChild("Assets")
	return assert(assets:WaitForChild("Creatures"):FindFirstChild(species), "Unknown object " .. species) :: Model
end

-- Floating bits around the wildest variants.
local function addSparks(model: Model, mutation: string, height: number, radius: number)
	local look = MUTATIONS[mutation]
	for i = 1, SPARKS do
		local a = i / SPARKS * math.pi * 2
		local size = if i % 2 == 0 then 0.2 else 0.3
		local spark = Instance.new("Part")
		spark.Name = "Spark"
		spark.Size = if mutation == "electric" then Vector3.new(0.12, size * 2.4, 0.12) else Vector3.new(size, size, size)
		spark.CFrame = CFrame.new(math.cos(a) * radius, height * (0.25 + 0.13 * i), math.sin(a) * radius)
			* CFrame.Angles(math.pi / 4, a, if mutation == "electric" then 0.5 else math.pi / 4)
		spark.Color = if not look then Color3.fromHSV(i / SPARKS, 0.65, 1) elseif i % 2 == 0 then look.Accent else look.Glow
		spark.Material = Enum.Material.Neon
		spark.Anchored, spark.CanCollide, spark.CanQuery, spark.CanTouch, spark.CastShadow = true, false, false, false, false
		spark:SetAttribute("Limb", "Extra")
		spark:SetAttribute("Role", "Glow")
		spark:SetAttribute("MinStage", 1)
		spark:SetAttribute("Spin", true)
		spark.Parent = model
	end
end

-- Attributes on the result: Species, Stage, Mutation, Height, and Pivot_<Limb> (relative to Root, already scaled).
function CreatureModel.build(species: string, level: number, mutation: string?): Model
	local mutationId = if mutation and Mutations.byId[mutation] then mutation else "none"
	local stage = Economy.stage(level)

	local model = template(species):Clone()
	local root = model.PrimaryPart :: BasePart
	local scale = Balance.STAGE_SCALE[stage] * Mutations.byId[mutationId].scale

	local pivots: { [string]: Vector3 } = {}
	for name, value in model:GetAttributes() do
		if string.sub(name, 1, 6) == "Pivot_" then
			pivots[string.sub(name, 7)] = value :: any
		end
	end
	local neck = pivots.Head or Vector3.zero
	local headScale = PROPORTION.Head[stage]
	-- A limb grows around its own pivot; ears ride on the (bigger) head.
	local function grow(limb: string, p: Vector3): (Vector3, number)
		local group = string.gsub(limb, "[LR]$", "")
		local own = if PROPORTION[group] then PROPORTION[group][stage] else 1
		local pivot = pivots[limb] or Vector3.zero
		local at = pivot + (p - pivot) * own
		if group == "Ear" then
			return neck + (at - neck) * headScale, own * headScale
		end
		return at, own
	end

	local eyes: { [number]: Vector3 } = {}
	local parts: { BasePart } = {}
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= root then
			if (child:GetAttribute("MinStage") :: number) > stage then
				child:Destroy()
			else
				table.insert(parts, child)
				if child.Name == "Pupil" then
					eyes[math.sign(child.CFrame.Position.X)] = child.CFrame.Position
				end
			end
		end
	end

	local height, radius = 0, 0
	for _, part in parts do
		part.Color = colorOf(part, model, mutationId)
		if part:GetAttribute("Role") ~= "Eye" then
			if mutationId == "golden" then
				part.Reflectance = 0.22
			elseif mutationId == "crystal" then
				part.Reflectance, part.Transparency = 0.12, math.max(part.Transparency, 0.28)
			end
		end
		local at, size = part.CFrame.Position, 1
		local eye = if EYE_PARTS[part.Name] then eyes[math.sign(at.X)] else nil
		if eye then
			size = BIG_EYES[stage]
			at = eye + (at - eye) * size
		end
		local moved, grown = grow(part:GetAttribute("Limb") :: string, at)
		size *= grown * scale
		part.Size *= size
		part.CFrame = part.CFrame.Rotation + moved * scale
		height = math.max(height, moved.Y * scale + part.Size.Y / 2)
		radius = math.max(radius, math.abs(moved.X) * scale + part.Size.X / 2)
	end
	for limb, pivot in pivots do
		model:SetAttribute("Pivot_" .. limb, (grow(limb, pivot)) * scale)
	end
	if SPARKLY[mutationId] then
		addSparks(model, mutationId, height, math.max(radius, 1) + 0.4)
	end

	model:SetAttribute("Species", species)
	model:SetAttribute("Stage", stage)
	model:SetAttribute("Mutation", mutationId)
	model:SetAttribute("Height", height)
	return model
end

return CreatureModel
