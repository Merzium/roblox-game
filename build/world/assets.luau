-- ServerStorage.Assets: island template, World Tree tiers 1-5 and purchasable decor. Pivots sit on the ground (invisible Root).
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local M = require("../lib/mythic")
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

local LEAF = { rgb(236, 96, 96), rgb(206, 66, 92), rgb(255, 144, 112) }
local BARK, BARK2 = rgb(92, 68, 96), rgb(74, 52, 82)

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
		local g = part(m, "Glow", 0.9, 0.9, 0.9, at(0, 7, 0.6, 45), C.warm, { neon = true, deco = true })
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
		local f = part(m, "GlowFruit", w * 0.3 + 0.4, w * 0.36 + 0.4, w * 0.3 + 0.4, c * CFrame.Angles(0, math.rad(45), 0), if k % 2 == 0 then C.warm else C.cyan, { neon = true, deco = true })
		if k < tier - 1 then B.light(f, f.Color, 14 + tier * 2, 1.1) end
	end
	if tier >= 3 then
		for k = 0, tier - 1 do
			N.crystal(m, at(0, 0, 0, k * 360 / tier + 40) * CFrame.new(0, 0, -w * 1.5) * CFrame.Angles(math.rad(-15), math.rad(45), 0), w * 0.24, w * (0.9 + (k % 2) * 0.4), C.crystal[k % 3 + 1], { deco = true, pat = "N" })
		end
	end
	if tier >= 4 then
		for k = 0, 3 do part(m, "TrunkRune", w * 0.14, H * 0.1, 0.3, at(0, H * 0.3 + (k % 2) * 2, 0, k * 90 + 0) * CFrame.new(0, 0, -w * 0.57), C.cyan, { neon = true, deco = true }) end
		for k = 0, 5 do part(m, "Blossom", 2.4, 1.2, 2.4, at(0, H + R * (0.12 + (k % 2) * 0.2), 0, k * 60) * CFrame.new(0, 0, -R * 0.76), C.pink[k % 3 + 1], STUD) end
	end
	if tier == 5 then
		local halo = model(m, "Halo")
		halo.PrimaryPart = B.ghost(halo, "Pivot", 0.4, 0.4, 0.4, at(0, H + R * 1.25, 0))
		for k = 0, 7 do part(halo, "Arc", R * 0.62, 0.7, 0.9, at(0, H + R * 1.25, 0, k * 45) * CFrame.new(0, 0, -R * 0.86), rgb(255, 236, 150), { neon = true, deco = true }) end
		B.anim(halo, "Spin", 0.25, 1)
		N.crystal(m, at(0, H + R * 0.95, 0, 45), 3, 9, C.warm, { deco = true, neon = true })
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
			part(m, "Cap", 2.6, 0.9, 2, c * CFrame.new(0, h + 0.2, 0), if k % 2 == 0 then rgb(92, 70, 160) else rgb(40, 110, 120), STUD)
			part(m, "Cap", 1.8, 1.3, 2.6, c * CFrame.new(0, h + 0.3, 0), if k % 2 == 0 then rgb(92, 70, 160) else rgb(40, 110, 120), STUD)
			part(m, "Spot", 0.7, 0.3, 0.7, c * CFrame.new(0.2, h + 1, 0), C.cyan, { neon = true, deco = true })
		end
		N.oct(m, "FairyFloor", at(0, 0.1, 0), 5.4, 0.3, C.grass3, STUD)
		local g = part(m, "Glow", 1.2, 0.4, 1.2, at(0, 0.4, 0, 45), rgb(255, 214, 140), { neon = true, deco = true })
		B.light(g, g.Color, 12, 1)
	end,
	decor_crystal = function(m) N.crystals(m, 0, 0, 0, B.rng(31), { h = 11, n = 6, colors = C.violet, glow = C.purple }) end,
	decor_brazier = function(m)
		N.oct(m, "Foot", at(0, 0.6, 0), 5.4, 1.2, C.stoneD, { pat = "U" })
		for k = 0, 2 do part(m, "Leg", 0.8, 5, 0.8, at(0, 3.2, 0, k * 120) * CFrame.new(0, 0, -1.5) * CFrame.Angles(math.rad(-15), 0, 0), C.ink, DECO) end
		N.oct(m, "Bowl", at(0, 6, 0), 5, 1.4, C.ink, { pat = "W" })
		N.oct(m, "BowlRim", at(0, 6.9, 0), 5.8, 0.5, C.goldD, DECO)
		for k = 0, 4 do part(m, "Fire", 1.3, 3 + k % 2 * 1.4, 1.3, at(0, 7.8, 0, k * 72) * CFrame.new(0, k % 2 * 0.6, -0.9) * CFrame.Angles(math.rad(15), 0, 0), if k % 2 == 0 then rgb(255, 120, 50) else C.gold, { neon = true, deco = true }) end
		B.light(part(m, "FireCore", 1.4, 4.6, 1.4, at(0, 9, 0, 45), C.warm, { neon = true, deco = true }), rgb(255, 150, 80), 18, 1.4)
	end,
	decor_obelisk = function(m)
		N.oct(m, "Foot", at(0, 0.6, 0), 6.6, 1.2, C.stoneD, { pat = "U" })
		part(m, "Plinth", 4, 1.4, 4, at(0, 1.8, 0), C.stone, { pat = "S" })
		for k = 0, 2 do part(m, "Shaft", 3 - k * 0.5, 4.2, 3 - k * 0.5, at(0, 4.4 + k * 4, 0), if k % 2 == 0 then C.slate else C.stoneD, { pat = "U" }) end
		N.pyramid(m, "Tip", at(0, 14.4, 0), 2.2, 2.8, C.gold, DECO)
		for k = 0, 3 do for j = 0, 2 do part(m, "Rune", 0.5 + (k + j) % 2 * 0.6, 1.5, 0.3, at(0, 4.6 + j * 4, 0, k * 90) * CFrame.new(0, 0, -1.5 + j * 0.25), C.cyan, { neon = true, deco = true }) end end
		M.halo(m, at(0, 10.4, 0), 3.2, 10, C.cyan, { w = 0.35, d = 0.5, gaps = { [2] = true, [7] = true }, speed = 0.5 })
	end,
	decor_portal = function(m)
		part(m, "Step", 9, 0.8, 4.6, at(0, 0.4, 0), C.stoneD, { pat = "U" })
		part(m, "Step", 7, 0.8, 3.2, at(0, 1.2, 0), C.stone, { pat = "S" })
		M.ring(m, "Frame", at(0, 6.2, 0), 4.4, 12, C.slate, { w = 1.5, d = 1.6 })
		M.ring(m, "FrameEdge", at(0, 6.2, 0), 3.7, 12, C.purple, { w = 0.35, d = 1.9 })
		N.oct(m, "Rift", at(0, 6.2, 0) * CFrame.Angles(math.rad(90), 0, 0), 6.8, 0.5, C.ink, DECO)
		N.oct(m, "RiftGlow", at(0, 6.2, 0) * CFrame.Angles(math.rad(90), 0, 0), 4.2, 0.8, C.purple, { neon = true, deco = true })
		N.oct(m, "RiftHeart", at(0, 6.2, 0) * CFrame.Angles(math.rad(90), 0, 0), 2, 1.1, rgb(226, 206, 255), { neon = true, deco = true })
		for s = -1, 1, 2 do part(m, "Claw", 1.1, 5, 1.4, at(s * 4.4, 3, 0) * CFrame.Angles(0, 0, math.rad(s * 15)), C.stoneD, { pat = "U" }) end
	end,
	decor_statue = function(m) -- a golden guardian
		M.colossus(m, at(0, 0, 0), 12, { stone = C.gold, stoneD = C.goldD, trim = C.cream, glow = C.red })
	end,
	decor_windmill = function(m) -- an orrery: three rings turning round a small dark sun
		N.oct(m, "Foot", at(0, 0.7, 0), 7, 1.4, C.stoneD, { pat = "U" })
		N.oct(m, "Foot", at(0, 1.8, 0), 5, 1, C.stone, { pat = "S" })
		part(m, "Mast", 1, 5, 1, at(0, 4.6, 0), C.gold, DECO)
		local c = at(0, 11.4, 0)
		M.eclipse(m, c, 1.9, { n = 10, color = C.warm })
		for k = 0, 2 do M.halo(m, c, 3.4 + k * 1.15, 12, ({ C.cyan, C.gold, C.stone })[k + 1], { tilt = ({ 24, -34, 60 })[k + 1], w = 0.4 + k * 0.12, d = 0.6, gaps = { [k * 3 + 1] = true }, speed = 0.7 - k * 0.45, opts = if k == 2 then STUD else nil }) end
	end,
}

return function(root)
	for tier = 1, 5 do worldTree(root, tier) end
	local folder = model(root, "Decor", "Folder")
	for id, fn in decor do fn(rooted(folder, id)) end
end
