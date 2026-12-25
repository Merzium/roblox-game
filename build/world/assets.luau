-- ServerStorage.Assets: island template, World Tree tiers 1-5 and purchasable decor. Pivots sit on the ground (invisible Root).
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local DECO = { deco = true, pat = "U" }
local STUD = { deco = true, pat = "S" }

local function rooted(parent, name)
	local m = model(parent, name, "Model", "Atomic")
	m.PrimaryPart = B.ghost(m, "Root", 1, 1, 1, CFrame.new())
	return m
end

-- Limb made of tapering chained segments that bend upwards; returns the tip CFrame.
local function limb(m, cf, len, w, n, bend, c1, c2, solid)
	for k = 1, n do
		local l, ww = len / n, w * (1 - (k - 1) * 0.6 / n)
		part(m, "Limb", ww, l + ww * 0.5, ww, cf * CFrame.new(0, l / 2, 0), if k % 2 == 0 then c2 else c1, { pat = "W", deco = not solid })
		cf = cf * CFrame.new(0, l, 0) * CFrame.Angles(math.rad(bend), 0, 0)
	end
	return cf
end

local LEAF = { rgb(120, 206, 84), rgb(98, 190, 78), rgb(146, 220, 92) }
local BARK, BARK2 = rgb(150, 98, 82), rgb(132, 84, 74)

local function worldTree(parent, tier)
	local m = rooted(parent, "WorldTree" .. tier)
	local r = B.rng(400 + tier)
	if tier == 1 then
		limb(m, at(0, 0, 0), 5, 1, 3, 5, BARK, BARK2, true)
		for k = 0, 2 do
			local c = at(0, 3.4 + k * 0.9, 0.2, k * 120)
			part(m, "Leaf", 1.8, 0.4, 3.4, c * CFrame.Angles(math.rad(30), 0, 0) * CFrame.new(0, 0, -1.8), LEAF[k + 1], STUD)
			part(m, "LeafTip", 1.1, 0.36, 1.6, c * CFrame.Angles(math.rad(15), 0, 0) * CFrame.new(0, 0.55, -3.9), LEAF[k + 1], STUD)
		end
		part(m, "Bud", 1.5, 1.8, 1.5, at(0, 5.8, 0.5, 45), LEAF[3], STUD)
		local g = part(m, "Glow", 0.9, 0.9, 0.9, at(0, 7, 0.6, 45), rgb(200, 255, 150), { neon = true, deco = true })
		B.light(g, g.Color, 12, 1)
		for k = 0, 3 do part(m, "Pebble", 1.4, 0.8, 1, at(0, 0.3, 0, k * 90 + 30) * CFrame.new(0, 0, -2.6), C.stone, { deco = true, pat = "R" }) end
		return
	end
	local H = ({ 0, 14, 24, 35, 47 })[tier] -- height of the canopy centre
	local w = ({ 0, 2.4, 4, 6, 8.4 })[tier]
	-- trunk: four stacked, slightly turned blocks, flared foot, roots
	for k = 0, 3 do
		local ww = w * (1.12 - k * 0.12)
		part(m, "Trunk", ww, H / 4 + 0.6, ww, at((k % 2 - 0.5) * w * 0.08, H / 8 + k * H / 4, 0, k * 15), if k % 2 == 0 then BARK else BARK2, { pat = "W" })
	end
	part(m, "Trunk", w * 1.06, H * 0.5, w * 1.06, at(0, H * 0.25, 0, 45), BARK2, { pat = "W" })
	for k = 0, tier + 1 do
		local c = at(0, 0, 0, k * 360 / (tier + 2) + 10)
		part(m, "Root", w * 0.42, w * 1.7, w * 0.42, c * CFrame.new(0, w * 0.55, -w * 0.72) * CFrame.Angles(math.rad(-45), 0, 0), BARK, { pat = "W", deco = true })
		part(m, "RootToe", w * 0.4, w * 0.36, w * 0.9, c * CFrame.new(0, w * 0.12, -w * 1.45), BARK2, { pat = "W", deco = true })
	end
	local R = H * 0.42
	local boughs = tier + 1
	for k = 0, boughs - 1 do
		local c = at(0, H * (0.6 + (k % 2) * 0.08), 0, k * 360 / boughs) * CFrame.Angles(math.rad(-60), 0, 0)
		local tip = limb(m, c, R * 1.05, w * 0.42, if tier > 3 then 3 else 2, 15, BARK, BARK2)
		local s = R * r.f(0.92, 1.08)
		local p = tip.Position
		N.blob(m, at(p.X, p.Y + s * 0.2, p.Z, k * 15), s, s * 0.62, LEAF[k % 3 + 1], LEAF[(k + 1) % 3 + 1])
	end
	N.blob(m, at(0, H, 0, 15), R * 1.5, R * 0.9, LEAF[1], LEAF[3])
	N.blob(m, at(R * 0.1, H + R * 0.55, 0, 45), R * 1.05, R * 0.7, LEAF[2], LEAF[3])
	-- hanging glow fruit, then crystals, then a halo of light for the last tier
	for k = 0, tier + 2 do
		local a = k * 360 / (tier + 3) + 20
		local rr = R * (0.55 + (k % 2) * 0.35)
		local c = at(0, H * 0.74 - (k % 3) * 0.9, 0, a) * CFrame.new(0, 0, -rr)
		part(m, "Cord", 0.25, H * 0.12, 0.25, c * CFrame.new(0, H * 0.06, 0), C.lip, { deco = true, pat = "N" })
		local f = part(m, "GlowFruit", w * 0.3 + 0.4, w * 0.36 + 0.4, w * 0.3 + 0.4, c * CFrame.Angles(0, math.rad(45), 0), if k % 2 == 0 then rgb(255, 224, 120) else rgb(170, 255, 180), { neon = true, deco = true })
		if k < tier - 1 then B.light(f, f.Color, 14 + tier * 2, 1.1) end
	end
	if tier >= 3 then
		for k = 0, tier - 1 do
			N.crystal(m, at(0, 0, 0, k * 360 / tier + 40) * CFrame.new(0, 0, -w * 1.5) * CFrame.Angles(math.rad(-15), math.rad(45), 0), w * 0.24, w * (0.9 + (k % 2) * 0.4), C.crystal[k % 3 + 1], { deco = true, pat = "N" })
		end
	end
	if tier >= 4 then
		for k = 0, 3 do part(m, "TrunkRune", w * 0.14, H * 0.1, 0.3, at(0, H * 0.3 + (k % 2) * 2, 0, k * 90 + 0) * CFrame.new(0, 0, -w * 0.57), rgb(170, 255, 180), { neon = true, deco = true }) end
		for k = 0, 5 do part(m, "Blossom", 2.4, 1.2, 2.4, at(0, H + R * (0.12 + (k % 2) * 0.2), 0, k * 60) * CFrame.new(0, 0, -R * 0.76), C.pink[k % 3 + 1], STUD) end
	end
	if tier == 5 then
		local halo = model(m, "Halo")
		halo.PrimaryPart = B.ghost(halo, "Pivot", 0.4, 0.4, 0.4, at(0, H + R * 1.25, 0))
		for k = 0, 7 do part(halo, "Arc", R * 0.62, 0.7, 0.9, at(0, H + R * 1.25, 0, k * 45) * CFrame.new(0, 0, -R * 0.86), rgb(255, 236, 150), { neon = true, deco = true }) end
		B.anim(halo, "Spin", 0.25, 1)
		N.crystal(m, at(0, H + R * 0.95, 0, 45), 3, 9, rgb(170, 255, 200), { deco = true, neon = true })
	end
end

local decor = {
	decor_lantern = function(m)
		S.lantern(m, at(0, 0, 0), { h = 10, stone = C.stone, metal = C.woodD, glow = rgb(255, 206, 110) })
		for k = 0, 3 do N.flower(m, at(0, 0, 0, k * 90 + 45) * CFrame.new(0, 0, -2.4), C.gold, 1) end
		for s = -1, 1, 2 do -- staggered arms: level ones made the post a cross
			local y = if s > 0 then 0 else -2.2
			part(m, "Arm", 3, 0.4, 0.4, at(s * 1.6, 7.2 + y, 0), C.woodD, DECO)
			part(m, "SmallLamp", 1, 1.3, 1, at(s * 2.8, 6.2 + y, 0), rgb(255, 170, 80), { neon = true, deco = true })
			part(m, "SmallHood", 1.5, 0.4, 1.5, at(s * 2.8, 7 + y, 0), C.woodD, DECO)
		end
	end,
	decor_fountain = function(m)
		for k = 0, 7 do part(m, "Basin", 3.7, 1.8, 0.9, at(0, 0.9 + (k % 2) * 0.02, 0, k * 45) * CFrame.new(0, 0, -4), C.stone, { pat = "U" }) end
		part(m, "Water", 7.3, 1.2, 7.3, at(0, 0.7, 0), C.water, { deco = true, pat = "N", t = 0.15 })
		N.oct(m, "Stem", at(0, 2, 0), 1.9, 4, C.stoneD, { pat = "W" })
		N.oct(m, "Bowl", at(0, 4.2, 0), 4.4, 0.8, C.stone, { pat = "S" })
		part(m, "BowlWater", 2.9, 0.4, 2.9, at(0, 4.6, 0, 22.5), C.water, { deco = true, pat = "N", t = 0.1 })
		for k = 0, 3 do part(m, "Fall", 0.9, 3, 0.3, at(0, 2.7, 0, k * 90) * CFrame.new(0, 0, -2.4), rgb(170, 230, 252), { deco = true, pat = "N", t = 0.2, anim = { "Flow", 1.4, 1 } }) end
		N.crystal(m, at(0, 4.4, 0, 45), 1.1, 4, C.crystal[1], { deco = true, pat = "N" })
	end,
	decor_mushring = function(m)
		local r = B.rng(9)
		for k = 0, 6 do
			local h = 2 + (k * 5 % 4) * 0.7
			local c = at(0, 0, 0, k * 360 / 7) * CFrame.new(0, 0, -4)
			part(m, "Stem", 0.8, h, 0.8, c * CFrame.new(0, h / 2, 0), C.cream, DECO)
			part(m, "Cap", 2.6, 0.9, 2, c * CFrame.new(0, h + 0.2, 0), if k % 2 == 0 then C.red else rgb(255, 140, 90), STUD)
			part(m, "Cap", 1.8, 1.3, 2.6, c * CFrame.new(0, h + 0.3, 0), if k % 2 == 0 then C.red else rgb(255, 140, 90), STUD)
			part(m, "Spot", 0.7, 0.3, 0.7, c * CFrame.new(0.2, h + 1, 0), C.white, DECO)
		end
		N.oct(m, "FairyFloor", at(0, 0.1, 0), 5.4, 0.3, C.grass3, STUD)
		local g = part(m, "Glow", 1.2, 0.4, 1.2, at(0, 0.4, 0, 45), rgb(255, 214, 140), { neon = true, deco = true })
		B.light(g, g.Color, 12, 1)
	end,
	decor_crystal = function(m) N.crystals(m, 0, 0, 0, B.rng(31), { h = 11, n = 6, colors = C.violet, glow = C.purple }) end,
	decor_statue = function(m) -- a golden Wildling on a plinth
		part(m, "Plinth", 6.4, 1.2, 6.4, at(0, 0.6, 0), C.stoneD, { pat = "U" })
		part(m, "Plinth", 5, 2.2, 5, at(0, 2.2, 0), C.stone, { pat = "S" })
		part(m, "Plinth", 5.8, 0.6, 5.8, at(0, 3.5, 0), C.stoneD, { pat = "W" })
		part(m, "Plaque", 2.8, 1, 0.3, at(0, 2.2, -2.6), C.gold, DECO)
		part(m, "Body", 2.8, 2.6, 2.4, at(0, 5.5, 0), C.gold, STUD)
		part(m, "Belly", 1.8, 1.7, 0.4, at(0, 5.3, -1.25), rgb(255, 224, 130), DECO)
		part(m, "Head", 3.4, 2.7, 2.8, at(0, 7.9, -0.1), C.gold, STUD)
		for s = -1, 1, 2 do
			N.pyramid(m, "Ear", at(s * 1.1, 9.2, 0), 1.3, 1.8, C.gold, DECO)
			part(m, "Eye", 0.5, 0.8, 0.3, at(s * 0.8, 8, -1.55), C.ink, DECO)
			part(m, "Foot", 1.1, 0.8, 1.6, at(s * 0.8, 4.2, -0.4), C.goldD, DECO)
			part(m, "Arm", 0.8, 1.9, 0.9, at(s * 1.75, 6.1, -0.2, 0, 0, s * 150), C.goldD, DECO)
		end
		part(m, "Tail", 0.9, 0.9, 2.2, at(0, 5.6, 1.9, 0, 30), C.goldD, DECO)
		N.crystal(m, at(0, 9, 0, 45), 0.7, 2.4, C.red, { deco = true, pat = "N" })
	end,
	decor_windmill = function(m)
		for k = 0, 3 do
			local w = 6.4 - k * 0.8
			part(m, "Tower", w, 4, w, at(0, 2 + k * 3.9, 0), if k % 2 == 0 then rgb(240, 240, 250) else rgb(226, 226, 242), { pat = "S" })
		end
		part(m, "Band", 6.2, 0.7, 6.2, at(0, 7.8, 0), rgb(94, 152, 220), DECO)
		N.pyramid(m, "Roof", at(0, 15.6, 0), 6, 4, rgb(94, 152, 220), DECO)
		part(m, "Door", 2.2, 3.6, 0.4, at(0, 1.8, -3.25), C.wood2, DECO)
		part(m, "Window", 1.4, 1.6, 0.4, at(0, 9.8, -2.45), C.warm, { neon = true, deco = true })
		part(m, "Axle", 0.9, 0.9, 2.4, at(0, 13.4, -2.6), C.woodD, DECO)
		local rotor = model(m, "Rotor")
		rotor.PrimaryPart = B.ghost(rotor, "Pivot", 0.4, 0.4, 0.4, at(0, 13.4, -3.7))
		part(rotor, "Hub", 1.6, 1.6, 0.8, at(0, 13.4, -3.7, 0, 0, 45), C.gold, DECO)
		for k = 0, 4 do -- five centred sails: four, or sails hooked to one side, would read as a cross or a hate symbol
			local c = at(0, 13.4, -3.7, 0, 0, k * 72)
			part(rotor, "Spar", 0.5, 7.4, 0.4, c * CFrame.new(0, 3.9, 0), C.woodD, DECO)
			part(rotor, "Sail", 2.4, 5.2, 0.25, c * CFrame.new(0, 4.8, 0.05), C.white, STUD)
		end
		B.anim(rotor, "Spin", 0.5, 1)
	end,
}

return function(root)
	for tier = 1, 5 do worldTree(root, tier) end
	local folder = model(root, "Decor", "Folder")
	for id, fn in decor do fn(rooted(folder, id)) end
end
