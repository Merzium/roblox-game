--!strict
-- Visuals of event targets, built from plain Parts at runtime. Each builder returns
-- { model, height, frame(t, state) -> CFrame offset, hit() }; EventController owns position and lifetime.
local rgb = Color3.fromRGB
local Props = {}

local INK, CREAM, GOLD = rgb(44, 38, 66), rgb(255, 240, 210), rgb(255, 206, 74)
local MOSS = rgb(66, 140, 124) -- teal, like the map
local ROCK, ROCK_DARK, EMBER = rgb(74, 62, 92), rgb(48, 40, 66), rgb(255, 128, 48)
local STAR, VIOLET, VIOLET_LIGHT, CYAN = rgb(255, 224, 140), rgb(62, 54, 90), rgb(104, 92, 140), rgb(92, 225, 230) -- starlight, shadow and its edge, runes
local STONE, STONE_DARK = rgb(132, 122, 164), rgb(88, 78, 118)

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

-- A fallen star: burnt rock with crystals of light growing out of it.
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

-- A hooded shadow with two lit eyes: it steals entities from the ground.
function Props.wisp()
	local model, part = kit()
	part("Body", V(2, 2.6, 1.8), CFrame.new(0, 0, 0), VIOLET)
	part("Face", V(1.5, 1.5, 0.3), CFrame.new(0, 0.7, -0.95), INK)
	part("Hood", V(2.4, 0.9, 2.3), CFrame.new(0, 1.65, 0) * A(-8, 0, 0), VIOLET_LIGHT)
	part("Peak", V(1.3, 1.5, 1.3), CFrame.new(0, 2.5, 0.35) * A(20, 0, 0), VIOLET)
	for _, s in { -1, 1 } do
		part("HoodSide", V(0.5, 2, 2), CFrame.new(s * 1.05, 0.8, -0.1) * A(0, 0, s * 6), VIOLET_LIGHT)
		part("Eye", V(0.6, 0.24, 0.1), CFrame.new(s * 0.38, 0.75, -1.14) * A(0, 0, s * 18), EMBER, true)
		part("Arm", V(0.4, 2, 0.4), CFrame.new(s * 1.35, -0.4, -0.7) * A(-50, 0, s * 12), VIOLET)
		for k = -1, 1 do
			part("Claw", V(0.16, 0.8, 0.16), CFrame.new(s * 1.6 + k * 0.24, -1.15, -1.55) * A(-70, 0, k * 14), CREAM)
		end
		part("Rag", V(0.8, 1.8, 0.5), CFrame.new(s * 0.62, -1.9, 0.2) * A(12, 0, s * 8), VIOLET_LIGHT)
	end
	part("Rag", V(0.9, 2.4, 0.5), CFrame.new(0, -2.1, 0.45) * A(16, 0, 0), VIOLET)
	return {
		model = model, lift = 1.5, fx = "wisp", color = STAR,
		frame = function(t: number): CFrame
			return CFrame.new(0, math.sin(t * 3) * 0.5, 0) * A(math.sin(t * 2) * 6, math.sin(t * 1.3) * 25, math.sin(t * 4) * 5)
		end,
	}
end

-- An ancient colossus: a robed statue with a mask and a broken halo, woken in anger. calm 0 -> 1: the embers in its cracks
-- cool to cyan, the lids close over the eyes, breathing slows and the halo lights up.
function Props.boss()
	local model, part = kit()
	for k = 0, 3 do -- the robe, tapering
		part("Robe", V(17 - k * 1.6, 4.4, 12 - k * 0.9), CFrame.new(0, 2 + k * 4, k * 0.3) * A(0, k % 2 * 4 - 2, 0), if k % 2 == 0 then STONE_DARK else STONE)
	end
	for k = -2, 2 do
		part("Fold", V(1.3, 13, 0.9), CFrame.new(k * 3, 7, -5.9 + math.abs(k) * 0.12) * A(-6, 0, k * 2.4), if k % 2 == 0 then STONE else STONE_DARK)
	end
	part("Sash", V(4, 11, 0.6), CFrame.new(0, 9, -6.3) * A(-6, 0, 0), ROCK)
	part("Shoulders", V(16.5, 3.6, 8.6), CFrame.new(0, 17, 0.6), STONE)
	local eyes, brows, cracks, arcs = {}, {}, {}, {}
	for _, s in { -1, 1 } do
		part("Pauldron", V(6.4, 2.4, 9), CFrame.new(s * 8.6, 18.6, 0.4) * A(0, 0, -s * 22), STONE_DARK)
		part("PauldronEdge", V(6, 1, 7.6), CFrame.new(s * 9.4, 17, 0.2) * A(0, 0, -s * 22), ROCK)
		part("Moss", V(4.4, 0.8, 6), CFrame.new(s * 7.4, 20.1, 1) * A(0, s * 12, -s * 22), MOSS)
		part("Arm", V(4, 9, 4.4), CFrame.new(s * 10, 12.4, -1.4) * A(-16, 0, s * 6), STONE)
		part("Sleeve", V(5.2, 6, 5.6), CFrame.new(s * 9.8, 7.6, -4) * A(-34, 0, s * 4), STONE_DARK)
		part("Palm", V(4.4, 2, 4.4), CFrame.new(s * 9.4, 2.4, -7.2), STONE)
		for k = -1, 1 do
			part("Finger", V(1.1, 1.3, 3.4), CFrame.new(s * 9.4 + k * 1.45, 1.8, -10.4) * A(-15, 0, 0), STONE_DARK)
		end
		part("HoodSide", V(2, 9, 7), CFrame.new(s * 4.6, 23, -0.6) * A(0, 0, s * 5), STONE_DARK)
		table.insert(eyes, part("Eye", V(1.9, 0.9, 0.4), CFrame.new(s * 1.55, 23.4, -4.75), EMBER, true))
		table.insert(brows, { part = part("Lid", V(2.5, 1.2, 0.8), CFrame.new(s * 1.6, 24.7, -4.8), CREAM:Lerp(STONE, 0.35)), side = s })
		for _, c in { { 5.4, 11, -5.95, 24, 4.4 }, { 7.2, 6, -6.05, -32, 3.2 }, { 10, 12, -4.2, 14, 3.4 }, { 9.7, 7.6, -7.05, -20, 2.4 } } do
			table.insert(cracks, part("Crack", V(0.4, c[5], 0.3), CFrame.new(s * c[1], c[2], c[3]) * A(-10, 0, s * c[4]), EMBER, true))
		end
	end
	part("HoodBack", V(9.6, 9.4, 4), CFrame.new(0, 23, 1.6), STONE)
	part("HoodTop", V(10.4, 2.4, 8), CFrame.new(0, 28.2, -0.8) * A(-8, 0, 0), STONE)
	part("HoodPeak", V(5.4, 2.6, 5), CFrame.new(0, 30, 0.6) * A(-14, 0, 0), STONE_DARK)
	part("Void", V(7.6, 8.6, 1), CFrame.new(0, 23, -2.6), INK)
	part("Mask", V(6, 7.4, 1.2), CFrame.new(0, 23, -3.9), CREAM:Lerp(STONE, 0.25))
	part("Chin", V(3.6, 1.8, 1.1), CFrame.new(0, 18.8, -3.9), CREAM:Lerp(STONE, 0.4))
	part("Nose", V(0.9, 2.6, 0.7), CFrame.new(0, 22.4, -4.75), CREAM:Lerp(STONE, 0.4))
	table.insert(cracks, part("Crack", V(0.3, 3.6, 0.3), CFrame.new(1.9, 21, -4.5) * A(0, 0, 18), EMBER, true))
	for k = 0, 11 do -- the halo behind the head, two pieces missing
		if k ~= 2 and k ~= 7 then
			table.insert(arcs, part("Halo", V(6, 1.2, 1), CFrame.new(0, 24.5, 4.4) * A(0, 0, k * 30) * CFrame.new(0, 11, 0), STONE_DARK))
		end
	end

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
			for _, p in arcs do
				p.Color = STONE_DARK:Lerp(GOLD, calm)
			end
		end,
		-- the lids slope inwards when angry and close as it calms down
		pose = function(base: CFrame, calm: number)
			for _, b in brows do
				b.part.CFrame = base * browPose[b.part] * CFrame.new(0, -1.2 * calm, 0) * A(0, 0, b.side * 18 * (1 - calm))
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
