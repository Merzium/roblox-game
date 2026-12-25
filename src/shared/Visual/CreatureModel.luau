--!strict
-- Builds the finished look of a Wildling: template -> growth stage -> evolved form -> mutation.
-- Pure function of its inputs. Used by the island renderer and by every ViewportFrame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = script.Parent.Parent.Config
local Balance = require(Config.Balance)
local Forms = require(Config.Forms)
local Mutations = require(Config.Mutations)

type Palette = { Primary: Color3, Secondary: Color3, Accent: Color3, Glow: Color3, Iris: Color3 }
local rgb = Color3.fromRGB

local FORMS: { [string]: Palette } = {
	verdant = { Primary = rgb(58, 188, 92), Secondary = rgb(236, 255, 205), Accent = rgb(255, 126, 186), Glow = rgb(190, 255, 96), Iris = rgb(48, 170, 80) },
	solar = { Primary = rgb(250, 98, 46), Secondary = rgb(255, 218, 112), Accent = rgb(200, 36, 62), Glow = rgb(255, 214, 66), Iris = rgb(240, 110, 30) },
	glacial = { Primary = rgb(120, 194, 255), Secondary = rgb(243, 251, 255), Accent = rgb(56, 104, 226), Glow = rgb(140, 246, 255), Iris = rgb(50, 130, 240) },
	mystic = { Primary = rgb(146, 86, 232), Secondary = rgb(236, 212, 255), Accent = rgb(58, 218, 206), Glow = rgb(255, 132, 244), Iris = rgb(190, 80, 245) },
}
local PRIME = { Secondary = rgb(255, 230, 150), Accent = rgb(255, 196, 40), Glow = rgb(255, 230, 110), Iris = rgb(226, 150, 20) }
local MUTATIONS: { [string]: Palette } = {
	golden = { Primary = rgb(255, 196, 44), Secondary = rgb(255, 242, 184), Accent = rgb(214, 128, 24), Glow = rgb(255, 250, 200), Iris = rgb(200, 120, 10) },
	storm = { Primary = rgb(62, 74, 116), Secondary = rgb(156, 176, 224), Accent = rgb(255, 226, 74), Glow = rgb(112, 222, 255), Iris = rgb(70, 190, 255) },
	starlit = { Primary = rgb(72, 40, 150), Secondary = rgb(150, 112, 236), Accent = rgb(255, 150, 236), Glow = rgb(255, 246, 200), Iris = rgb(255, 120, 230) },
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

local function colorOf(part: BasePart, model: Model, form: string, mutation: string): Color3
	local role = part:GetAttribute("Role") :: string
	local eye = role == "Eye"
	if eye and part.Name ~= "Iris" then
		return part.Color
	end
	local key = if eye then "Iris" else role
	local color = part.Color
	local base = (model:GetAttribute("Base_" .. role) :: Color3?) or color
	if form == "prismatic" then
		color = prismatic(if eye then "Accent" else role, part.CFrame.Position)
		base = color
	elseif form == "prime" then
		local tone = (PRIME :: any)[key]
		if tone then
			color = if eye then tone else retint(color, base, tone)
		else
			local h, s, v = color:ToHSV()
			color = Color3.fromHSV(h, math.min(s * 1.18, 1), math.min(v * 1.04, 1))
		end
	elseif FORMS[form] then
		local tone = (FORMS[form] :: any)[key]
		color = if eye then tone else retint(color, base, tone)
	end
	local look = MUTATIONS[mutation]
	if look then
		local tone = (look :: any)[key]
		local shaded = if eye then tone else retint(part.Color, (model:GetAttribute("Base_" .. role) :: Color3?) or part.Color, tone)
		-- the evolved form still shows through the mutation
		local keep = if form == "base" then 0 elseif role == "Accent" or role == "Glow" then 0.55 else 0.18
		color = shaded:Lerp(color, keep)
	end
	return color
end

local function template(species: string): Model
	local assets = ReplicatedStorage:WaitForChild("Assets")
	return assert(assets:WaitForChild("Creatures"):FindFirstChild(species), "Unknown Wildling " .. species) :: Model
end

-- Floating bits around storm / starlit Wildlings.
local function addSparks(model: Model, mutation: string, height: number, radius: number)
	local color = MUTATIONS[mutation]
	for i = 1, SPARKS do
		local a = i / SPARKS * math.pi * 2
		local size = if i % 2 == 0 then 0.2 else 0.3
		local spark = Instance.new("Part")
		spark.Name = "Spark"
		spark.Size = if mutation == "storm" then Vector3.new(0.12, size * 2.4, 0.12) else Vector3.new(size, size, size)
		spark.CFrame = CFrame.new(math.cos(a) * radius, height * (0.25 + 0.13 * i), math.sin(a) * radius)
			* CFrame.Angles(math.pi / 4, a, if mutation == "storm" then 0.5 else math.pi / 4)
		spark.Color = if i % 2 == 0 then color.Accent else color.Glow
		spark.Material = Enum.Material.Neon
		spark.Anchored, spark.CanCollide, spark.CanQuery, spark.CanTouch, spark.CastShadow = true, false, false, false, false
		spark:SetAttribute("Limb", "Extra")
		spark:SetAttribute("Role", "Glow")
		spark:SetAttribute("MinStage", 1)
		spark:SetAttribute("Spin", true)
		spark.Parent = model
	end
end

-- Attributes on the result: Species, Stage, Form, Mutation, Height, and Pivot_<Limb> (relative to Root, already scaled).
function CreatureModel.build(species: string, stage: number, form: string?, mutation: string?): Model
	local formId = if form and Forms.byId[form] then form else "base"
	local mutationId = if mutation and Mutations.byId[mutation] then mutation else "none"
	stage = math.clamp(math.floor(stage), 1, 4)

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
		part.Color = colorOf(part, model, formId, mutationId)
		if mutationId == "golden" and part:GetAttribute("Role") ~= "Eye" then
			part.Reflectance = 0.22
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
	if mutationId == "storm" or mutationId == "starlit" then
		addSparks(model, mutationId, height, math.max(radius, 1) + 0.4)
	end

	model:SetAttribute("Species", species)
	model:SetAttribute("Stage", stage)
	model:SetAttribute("Form", formId)
	model:SetAttribute("Mutation", mutationId)
	model:SetAttribute("Height", height)
	return model
end

return CreatureModel
