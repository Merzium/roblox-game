--!strict
-- Visuals of event targets, built from plain Parts at runtime. Each builder returns
-- { model, height, frame(t, state) -> CFrame offset, hit() }; EventController owns position and lifetime.
local rgb = Color3.fromRGB
local Props = {}

local INK, CREAM, GOLD = rgb(44, 38, 66), rgb(255, 240, 210), rgb(255, 206, 74)
local LEAF, LEAF_DARK, MOSS = rgb(112, 204, 84), rgb(70, 160, 74), rgb(96, 178, 82)
local ROCK, ROCK_DARK, EMBER = rgb(96, 82, 122), rgb(70, 60, 98), rgb(255, 128, 48)
local STAR, VIOLET, VIOLET_LIGHT, CYAN = rgb(204, 130, 255), rgb(150, 92, 240), rgb(206, 172, 255), rgb(120, 240, 255)
local STONE, STONE_DARK, BLUSH = rgb(150, 134, 186), rgb(116, 102, 154), rgb(255, 146, 168)

local function A(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local function kit()
	local model = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency = "Root", Vector3.one, 1
	local function finish(p: any, name: string)
		p.Name, p.Anchored = name, true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Parent = model
	end
	finish(root, "Root")
	model.PrimaryPart = root
	local function part(name: string, size: Vector3, cf: CFrame, color: Color3, neon: boolean?, shape: string?): any
		local p: any = Instance.new((if shape == "Wedge" then "WedgePart" else "Part") :: any)
		if shape == "Ball" then
			p.Shape = Enum.PartType.Ball
		elseif shape == "Cyl" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size, p.CFrame, p.Color = size, cf, color
		p.Material = if neon then Enum.Material.Neon else Enum.Material.Plastic
		if not neon and not shape then
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Studs, Enum.SurfaceType.Inlet
		end
		p.CastShadow = not neon
		finish(p, name)
		return p
	end
	return model, part
end
local V = Vector3.new

-- A chunky cream egg with a belt and spots in its rarity colour (all grey, a Common one looked like a rock); rare ones also raise a thin ray that shows from far away.
function Props.egg(color: Color3, ray: boolean)
	local model, part = kit()
	part("Base", V(1.7, 0.5, 1.7), CFrame.new(0, -1.6, 0), CREAM:Lerp(INK, 0.15))
	part("Low", V(2.6, 0.9, 2.6), CFrame.new(0, -1, 0), CREAM)
	part("Belt", V(3, 1.2, 3), CFrame.new(0, -0.1, 0), color)
	part("High", V(2.5, 0.9, 2.5), CFrame.new(0, 0.9, 0), CREAM)
	part("Neck", V(1.9, 0.6, 1.9), CFrame.new(0, 1.6, 0), CREAM)
	part("Top", V(1.1, 0.4, 1.1), CFrame.new(0, 2, 0), color)
	for i, c in { { 0.6, 0, 0.7 }, { -0.7, 0.2, 0.5 }, { 0.2, -0.3, 0.8 }, { -0.4, 0.1, 0.6 } } do
		part("Spot", V(c[3], c[3], 0.2), A(0, i * 90, 0) * CFrame.new(c[1], c[2] - 0.1, -1.5), CREAM)
		part("Spot", V(0.5, 0.5, 0.2), A(0, i * 90 + 180, 0) * CFrame.new(c[2], 0.9, -1.25), color)
	end
	if ray then
		part("Ray", V(0.5, 46, 0.5), CFrame.new(0, 25, 0), color).Transparency = 0.55
	end
	return {
		model = model, color = color,
		frame = function(t: number): CFrame
			return CFrame.new(0, math.sin(t * 2) * 0.35, 0) * A(0, t * 50, math.sin(t * 5) * math.max(0, math.sin(t * 0.8)) * 9)
		end,
	}
end

-- A golden egg hanging from a dandelion-like leaf parasol.
function Props.pod()
	local model, part = kit()
	part("Seed", V(1.9, 2.1, 1.9), CFrame.new(0, 0, 0), GOLD)
	part("Belly", V(2.2, 1.1, 2.2), CFrame.new(0, -0.1, 0), rgb(255, 184, 52))
	part("Tip", V(1, 0.6, 1), CFrame.new(0, -1.3, 0), rgb(226, 146, 40))
	part("Cap", V(2.3, 0.5, 2.3), CFrame.new(0, 1.15, 0), LEAF_DARK)
	part("Shine", V(0.4, 0.8, 0.1), CFrame.new(-0.5, 0.3, -1.12), CREAM, true)
	part("Stem", V(0.3, 1.8, 0.3), CFrame.new(0, 2.2, 0), LEAF_DARK)
	for i = 0, 5 do
		local cf = CFrame.new(0, 3.1, 0) * A(0, i * 60, 0)
		part("Leaf", V(1, 0.25, 1.9), cf * CFrame.new(0, 0.1, -1.05) * A(-14, 0, 0), if i % 2 == 0 then LEAF else CREAM)
		part("LeafTip", V(0.7, 0.22, 0.8), cf * CFrame.new(0, 0.12, -2.15) * A(16, 0, 0), if i % 2 == 0 then LEAF_DARK else LEAF)
	end
	part("Knob", V(0.8, 0.5, 0.8), CFrame.new(0, 3.35, 0), GOLD)
	return {
		model = model, lift = 0.5, fx = "seed", color = GOLD,
		frame = function(t: number): CFrame
			return CFrame.new(0, math.sin(t * 1.7) * 0.6, 0) * A(math.sin(t * 1.1) * 8, t * 40, math.cos(t * 1.3) * 8)
		end,
	}
end

-- A cracked rock with star crystals growing out of it.
function Props.meteor()
	local model, part = kit()
	part("Core", V(4.2, 3, 4), CFrame.new(0, 0.9, 0), ROCK)
	part("Bulk", V(3, 3.8, 3), CFrame.new(-0.4, 1, 0.3) * A(0, 45, 8), ROCK_DARK)
	part("Foot", V(5, 1.2, 4.6), CFrame.new(0.2, 0, 0) * A(0, 20, 0), ROCK_DARK)
	for i, c in { { 1, 2.6, -0.6, 20, 0, -18, 2.6 }, { -1.2, 2.5, 0.4, 0, 40, 20, 2.1 }, { 0.2, 3, 0.8, -16, 15, 0, 3 }, { 1.9, 1.5, 0.9, 0, 0, -46, 1.7 } } do
		local cf = CFrame.new(c[1], c[2], c[3]) * A(c[4], c[5], c[6])
		part("Crystal", V(0.9, c[7], 0.9), cf, if i % 2 == 0 then VIOLET_LIGHT else STAR, true)
		part("CrystalTip", V(0.6, 0.6, 0.6), cf * CFrame.new(0, c[7] / 2, 0) * A(45, 0, 45), CREAM, true)
	end
	for _, c in { { 0, 0.8, -2.03, 0, 12 }, { -1.1, 1.4, -2.03, 0, -40 }, { 2.13, 0.9, 0, 90, 24 } } do
		part("Crack", V(0.28, 1.9, 0.1), CFrame.new(c[1], c[2], c[3]) * A(0, c[4], c[5]), EMBER, true)
	end
	return {
		model = model, lift = 0, fx = "seed", color = STAR,
		frame = function(): CFrame
			return CFrame.identity
		end,
	}
end

-- A hooded little rune spirit with big eyes.
function Props.wisp()
	local model, part = kit()
	part("Body", V(2.4, 2.2, 2.2), CFrame.new(0, 0, 0), VIOLET)
	part("Face", V(1.7, 1.2, 0.3), CFrame.new(0, 0.1, -1.05), INK)
	for _, s in { -1, 1 } do
		part("Eye", V(0.42, 0.62, 0.1), CFrame.new(s * 0.42, 0.18, -1.24), CYAN, true)
		part("Hand", V(0.7, 0.7, 0.7), CFrame.new(s * 1.6, -0.4, -0.5) * A(0, 0, s * 20), VIOLET_LIGHT)
		part("Horn", V(0.5, 1, 0.5), CFrame.new(s * 0.85, 1.75, 0.1) * A(0, 0, -s * 24), CYAN, true)
	end
	part("Hood", V(2.7, 0.8, 2.5), CFrame.new(0, 1.15, 0.05), VIOLET_LIGHT)
	part("Peak", V(1.3, 0.8, 1.3), CFrame.new(0, 1.8, 0.3) * A(12, 0, 0), VIOLET)
	part("Skirt", V(1.9, 0.9, 1.7), CFrame.new(0, -1.4, 0.1), VIOLET_LIGHT)
	part("Wick", V(1.1, 0.8, 1), CFrame.new(0, -2.15, 0.3), VIOLET)
	part("Rune", V(0.2, 0.9, 0.1), CFrame.new(0, 1.2, -1.24), CYAN, true)
	return {
		model = model, lift = 1.5, fx = "wisp", color = STAR,
		frame = function(t: number): CFrame
			return CFrame.new(0, math.sin(t * 3) * 0.5, 0) * A(math.sin(t * 2) * 6, math.sin(t * 1.3) * 25, math.sin(t * 4) * 5)
		end,
	}
end

-- A grumpy mossy giant. calm 0 -> 1: the red cracks cool to cyan, the brows relax, breathing slows, flowers open.
function Props.boss()
	local model, part = kit()
	part("Body", V(15, 11, 11), CFrame.new(0, 9, 0), STONE)
	part("Belly", V(9, 6.5, 1.2), CFrame.new(0, 7.6, -5.7), CREAM:Lerp(STONE, 0.2))
	part("Shoulders", V(17.5, 4, 9), CFrame.new(0, 13.4, 0.4), STONE_DARK)
	part("Moss", V(18, 1.2, 9.6), CFrame.new(0, 15.6, 0.4), MOSS)
	for _, s in { -1, 1 } do
		part("Leg", V(5, 5, 6), CFrame.new(s * 4.6, 2.5, -0.4), STONE_DARK)
		part("Toe", V(5.6, 1.8, 3), CFrame.new(s * 4.6, 0.9, -3.8), STONE)
		part("Arm", V(4.4, 9, 5), CFrame.new(s * 10.4, 9.4, -1) * A(-14, 0, s * 8), STONE)
		part("Fist", V(5.6, 4.6, 6), CFrame.new(s * 11, 4.2, -2.6) * A(0, s * 8, 0), STONE_DARK)
		part("Tuft", V(5, 1.2, 5.6), CFrame.new(s * 10.2, 14, -0.4) * A(0, 0, -s * 10), LEAF)
	end
	part("Head", V(11, 8, 9), CFrame.new(0, 19.6, -1.6), STONE)
	part("Jaw", V(11.8, 3, 9.4), CFrame.new(0, 17, -2), STONE_DARK)
	part("HeadMoss", V(11.6, 1.4, 9.6), CFrame.new(0, 24.1, -1.6), LEAF)
	part("Sprout", V(0.7, 2.6, 0.7), CFrame.new(0, 26, -1.6), LEAF_DARK)
	local eyes, brows, cracks, petals = {}, {}, {}, {}
	for _, s in { -1, 1 } do
		part("Socket", V(3, 3.2, 0.5), CFrame.new(s * 2.7, 20.4, -6.1), INK)
		table.insert(eyes, part("Eye", V(1.7, 2, 0.4), CFrame.new(s * 2.5, 20.3, -6.3), EMBER, true))
		table.insert(brows, { part = part("Brow", V(4.2, 1.2, 1.2), CFrame.new(s * 2.8, 22.6, -6.5), LEAF_DARK), side = s })
		part("Cheek", V(1.7, 0.9, 0.3), CFrame.new(s * 4.4, 18, -6.6), BLUSH)
		for _, c in { { 6.1, 10.2, -5.55, 30 }, { 6.6, 13.4, -4.15, -24 }, { 10.4, 10.6, -3.75, 12 } } do
			table.insert(cracks, part("Crack", V(0.45, 2.6, 0.2), CFrame.new(s * c[1], c[2], c[3]) * A(0, 0, s * c[4]), EMBER, true))
		end
	end
	part("Mouth", V(4, 0.7, 0.4), CFrame.new(0, 17.3, -6.75), INK)
	for i = 0, 4 do
		local cf = CFrame.new(0, 27.3, -1.6) * A(0, i * 72, 0) * CFrame.new(0, 0, -1.1)
		table.insert(petals, { part = part("Petal", V(1.2, 0.4, 1.9), cf, BLUSH), size = V(1.2, 0.4, 1.9) })
	end
	part("Bud", V(1.3, 1, 1.3), CFrame.new(0, 27.4, -1.6), GOLD)

	local browPose: { [any]: CFrame } = {}
	for _, b in brows do
		browPose[b.part] = b.part.CFrame
	end
	return {
		model = model, lift = 0, fx = nil, color = CYAN, still = true,
		calm = function(calm: number)
			local glow = EMBER:Lerp(CYAN, calm)
			for _, p in eyes do
				p.Color = glow
			end
			for _, p in cracks do
				p.Color = glow
			end
			for _, p in petals do
				p.part.Size = p.size * (0.3 + 0.7 * calm)
			end
		end,
		-- brows slope inwards when angry; the whole giant leans in and stomps less as it calms down
		pose = function(base: CFrame, calm: number)
			for _, b in brows do
				b.part.CFrame = base * browPose[b.part] * CFrame.new(0, calm * 0.8, 0) * A(0, 0, b.side * (24 - 34 * calm))
			end
		end,
		frame = function(t: number, calm: number?): CFrame
			local rage = 1 - (calm or 0)
			local stomp = math.abs(math.sin(t * (1 + rage * 1.6)))
			return CFrame.new(0, stomp * (0.25 + rage * 0.9), 0) * A(math.sin(t * 1.2) * 2 + rage * 3, math.sin(t * 0.8) * (3 + rage * 6), math.sin(t * (1 + rage * 1.6)) * (1 + rage * 3))
		end,
	}
end

return Props
