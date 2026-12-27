--!strict
-- The props of the adventure made of plain Parts, with the names, sizes and limbs of the sculpted ones (docs/ART.md). They are
-- seen while a mesh is being built, or always where Roblox does not allow meshes.
local PropParts = {}
local V, C, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local function A(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local WOOD, WOOD_DARK, IRON = rgb(110, 78, 84), rgb(70, 48, 66), rgb(58, 52, 80)
local GOLD, BONE, INK = rgb(255, 206, 74), rgb(230, 211, 179), rgb(26, 18, 48)
local STONE, STONE_DARK, JADE, CYAN, MAGENTA = rgb(124, 132, 148), rgb(74, 68, 104), rgb(79, 224, 180), rgb(87, 214, 255), rgb(255, 92, 146)
local LIGHT = rgb(196, 178, 255)

type Add = (limb: string, size: Vector3, cf: CFrame, color: Color3, neon: boolean?, shape: string?) -> ()

local function chest(add: Add, model: Model, w: number, h: number, body: Color3, band: Color3, glow: Color3)
	local d, low = w * 0.66, h * 0.55
	add("Body", V(w, low, d), C(0, low / 2, 0), body)
	add("Body", V(w + 0.3, 0.4, d + 0.3), C(0, 0.2, 0), band)
	for _, s in { -1, 1 } do
		add("Body", V(0.45, low, d + 0.24), C(s * w * 0.33, low / 2, 0), band)
		add("Lid", V(0.45, h - low + 0.15, d + 0.24), C(s * w * 0.33, (h + low) / 2, 0), band)
	end
	add("Lid", V(w, h - low, d), C(0, (h + low) / 2, 0), body:Lerp(Color3.new(1, 1, 1), 0.12))
	add("Lid", V(0.9, 1, 0.4), C(0, low, -d / 2 - 0.15), glow, true)
	model:SetAttribute("Pivot_Lid", V(0, low, d / 2))
end

-- Broken ring of light behind the shoulders, with `n` pieces, and from rank 5 wings of light.
local function rank(add: Add, model: Model, r: number)
	local color = ({ LIGHT, LIGHT, CYAN, CYAN, GOLD, GOLD })[r - 1]
	if r == 2 then
		for _, s in { -1, 1 } do
			local limb = if s < 0 then "WingL" else "WingR"
			add(limb, V(0.35, 1.1, 0.35), C(s * 1.9, 0.5, 0.4) * A(0, 45, s * 14), color, true)
			model:SetAttribute("Pivot_" .. limb, V(s * 1.9, 0.5, 0.4))
			model:SetAttribute("Move_" .. limb, `bob,0,1,0,1.6,0.3,{s};spin,0,1,0,0.7`)
		end
		return
	end
	local n, radius = 2 + r, 1.3 + r * 0.17
	for i = 1, n do -- a halo that never closes
		local a = math.rad(-200 + 220 * (i - 1) / (n - 1) + 100)
		add("Extra", V(0.28, 2.6 * radius / n + 0.3, 0.22), C(math.cos(a) * radius, 0.9 + math.sin(a) * radius, 0.9) * CFrame.Angles(0, 0, a), color, true)
	end
	model:SetAttribute("Pivot_Extra", V(0, 0.9, 0.9))
	model:SetAttribute("Move_Extra", "sway,0,0,1,0.8,0.12;bob,0,1,0,1.4,0.08")
	for i = 1, math.max(0, r - 4) do
		for _, s in { -1, 1 } do
			local limb = if s < 0 then "WingL" else "WingR"
			add(limb, V(0.3, 2.4 - i * 0.35, 0.5), C(s * (1.3 + i * 0.5), 0.8 - i * 0.55, 0.8) * A(0, 0, s * -(38 + i * 16)), color, true)
			model:SetAttribute("Pivot_" .. limb, V(s * 0.5, 0.3, 0.8))
			model:SetAttribute("Move_" .. limb, `sway,0,{s},0,1.8,0.2`)
		end
	end
end

local BUILD: { [string]: (add: Add, model: Model) -> () } = {
	ChestOld = function(add, model)
		chest(add, model, 4, 3, WOOD, IRON, GOLD)
	end,
	ChestGilded = function(add, model)
		chest(add, model, 4.6, 3.4, WOOD_DARK, GOLD, CYAN)
	end,
	ChestAncient = function(add, model)
		chest(add, model, 6, 4.4, STONE_DARK, GOLD, MAGENTA)
		for _, s in { -1, 1 } do
			add("Lid", V(0.6, 1.8, 0.6), C(s * 2.6, 4.9, 0) * A(0, 0, -s * 24), BONE)
		end
	end,
	Memory = function(add, model) -- half a mask
		add("Body", V(1, 1.8, 0.35), C(-0.3, 1.2, 0) * A(0, 0, 6), BONE)
		add("Body", V(0.6, 1, 0.35), C(0.4, 1.5, 0) * A(0, 0, -24), BONE)
		add("Body", V(0.5, 0.26, 0.2), C(-0.3, 1.45, -0.18) * A(0, 0, -12), CYAN, true)
		add("Extra", V(0.35, 0.5, 0.2), C(0.8, 0.7, 0) * A(0, 0, 40), CYAN, true)
		model:SetAttribute("Pivot_Extra", V(0, 1.2, 0))
		model:SetAttribute("Move_Extra", "spin,0,1,0,1.4")
	end,
	SealStone = function(add)
		add("Body", V(2, 0.8, 2), C(0, 0.4, 0) * A(0, 12, 0), STONE_DARK)
		add("Body", V(1.5, 3.4, 1.2), C(0, 2, 0) * A(0, 0, 4), STONE)
		add("Body", V(1.7, 0.6, 1.4), C(0.12, 3.6, 0) * A(0, 0, 12), STONE_DARK)
		add("Body", V(0.3, 1.8, 0.2), C(0, 2.2, -0.62) * A(0, 0, 4), JADE, true)
		add("Body", V(0.9, 0.3, 0.2), C(0, 2.7, -0.62) * A(0, 0, 4), JADE, true)
	end,
	TrialRing = function(add)
		for i = 1, 16 do
			local a = i / 16 * math.pi * 2
			add("Body", V(0.7, 2.4, 0.7), C(math.cos(a) * 7, math.sin(a) * 7, 0) * CFrame.Angles(0, 0, a), GOLD, i % 4 ~= 0)
		end
	end,
	WatchEye = function(add, model)
		add("Ball", V(1.9, 1.9, 1.9), C(), BONE, false, "Ball")
		add("Ball", V(0.9, 0.9, 0.5), C(0, 0, -0.75), MAGENTA, true, "Ball")
		add("Ball", V(0.4, 0.5, 0.3), C(0, 0, -0.96), INK, false, "Ball")
		add("LidUp", V(2.4, 1.3, 2.1), C(0, 0.75, -0.15), STONE_DARK)
		add("LidUp", V(0.3, 0.9, 0.3), C(0, 1.6, -0.4) * A(-20, 0, 0), GOLD)
		add("LidLow", V(2.4, 1.3, 2.1), C(0, -0.75, -0.15), STONE_DARK)
		for _, limb in { "Ball", "LidUp", "LidLow" } do
			model:SetAttribute("Pivot_" .. limb, V(0, 0, 0))
		end
	end,
}
for r = 2, 7 do
	BUILD["Rank" .. r] = function(add, model)
		rank(add, model, r)
	end
end

function PropParts.build(name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	local function finish(p: any)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Parent = model
	end
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency = "Root", V(0.2, 0.2, 0.2), 1
	finish(root)
	model.PrimaryPart = root
	BUILD[name](function(limb: string, size: Vector3, cf: CFrame, color: Color3, neon: boolean?, shape: string?)
		local p = Instance.new("Part")
		p.Shape = if shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block
		p.Size, p.CFrame, p.Color = size, cf, color
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.CastShadow = not neon
		p:SetAttribute("Limb", limb)
		finish(p)
	end, model)
	return model
end

return PropParts
