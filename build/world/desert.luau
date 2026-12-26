-- Ashen Abyss: a citadel with a burning eye, a lake of fire, horned gates on the trail and the bones of something very large.
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local M = require("../lib/mythic")
local T = require("../lib/terrain")
local Common = require("./common")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local DECO = { deco = true, pat = "U" }
local O = Vector3.new(1100, 0, 0)

local SAND, SAND2, SAND3, LIP = rgb(128, 92, 98), rgb(112, 78, 90), rgb(146, 106, 106), rgb(92, 60, 74)
local ROCK = { rgb(98, 62, 74), rgb(82, 50, 64), rgb(116, 74, 84) }
local STONE, STONE2, STONE3 = rgb(108, 78, 96), rgb(66, 44, 62), rgb(134, 98, 112)
local ASH, GREEN = rgb(84, 54, 66), rgb(98, 58, 66)
local LAVA, EMBER = rgb(255, 104, 36), rgb(255, 190, 90)
local WEST = Common.curve({ { 0, 118 }, { -70, 108 }, { -128, 62 }, { -142, -6 }, { -112, -70 }, { -54, -90 }, { 0, -78 } }, false, 2)
local EAST = Common.curve({ { 0, 118 }, { 72, 110 }, { 126, 70 }, { 146, 6 }, { 118, -62 }, { 58, -88 }, { 0, -78 } }, false, 2)
local SPINE = Common.curve({ { 0, 160 }, { 0, 118 }, { 10, 62 }, { 0, 0 }, { -8, -40 }, { 0, -78 }, { 0, -104 } }, false, 3)
local OASIS, CRATER = { -72, 14 }, { 72, 6 }
local RUNE_AT = { 60, -176 } -- in a cleft behind the temple
local SECRET = { { 84, -84 }, { 104, -128 }, { 92, -164 }, RUNE_AT }

local function trail(x, z) return math.min(Common.dist(WEST, x, z), Common.dist(EAST, x, z), Common.dist(SPINE, x, z)) end
local function around(p, x, z) return math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) end

local function height(x, z)
	local d = math.sqrt(x * x + z * z)
	if d > 204 + B.noise(x, z, 60, 91) * 14 then return nil end
	if trail(x, z) < 10 or Common.dist(SECRET, x, z) < 9 then return 0 end
	if around(OASIS, x, z) < 21 + B.noise(x, z, 18, 3) * 5 then return -4.2 end -- its own level, so water only fills the pond
	if around(CRATER, x, z) < 23 + B.noise(x, z, 18, 6) * 4 then return -4 end
	if z < -104 and math.abs(x) < 50 then return if z < -160 then 26 else 0 end -- temple yard
	local n = B.noise(x, z, 60, 45) * 14
	local rim = d - (166 + n)
	if rim > 16 then return 18 elseif rim > 0 then return 9 end
	local mesa = B.noise(x, z, 52, 77)
	if trail(x, z) > 18 and around(OASIS, x, z) > 40 and around(CRATER, x, z) > 38 then
		if mesa > 0.55 then return 14 elseif mesa > 0.3 then return 5 end
	end
	return 0
end

local function temple(m, r)
	local t = model(m, "SunTemple")
	local z0 = O.Z - 112 -- foot of the stairs
	for k = 0, 2 do -- stepped base
		part(t, "Base", 84 - k * 12, 4, 44 - k * 8, at(O.X, 2 + k * 4, z0 - 36 + k * 1.2), ({ STONE2, STONE, STONE3 })[k + 1], { pat = "U" })
		part(t, "BaseLip", 85.4 - k * 12, 0.9, 45.4 - k * 8, at(O.X, 3.7 + k * 4, z0 - 36 + k * 1.2), STONE2, { pat = "S" })
	end
	T.stairs(t, at(O.X, 0, z0 + 0.6), 20, 12.3, STONE, { color2 = STONE3, cheek = STONE2, run = 1.7 })
	local top = 12.1
	local g = at(O.X, top, z0 - 38, 180) -- gate, faces the arrival side (+Z)
	for _, s in { -1, 1 } do
		part(t, "GatePier", 9, 26, 9, g * CFrame.new(s * 13, 13, 0), STONE, { pat = "U" })
		part(t, "PierBand", 10, 1.6, 10, g * CFrame.new(s * 13, 9, 0), STONE2, DECO)
		part(t, "PierBand", 10, 1.6, 10, g * CFrame.new(s * 13, 19, 0), STONE2, DECO)
		part(t, "PierFoot", 11, 3, 11, g * CFrame.new(s * 13, 1.5, 0), STONE2, { pat = "U" })
		S.mark(t, g * CFrame.new(s * 13, 14, -4.5), 4.6, "eye", LAVA)
		part(t, "Shoulder", 14, 15, 8, g * CFrame.new(s * 23, 7.5, 1), STONE3, { pat = "U" })
		part(t, "ShoulderCap", 15.4, 1.6, 9.4, g * CFrame.new(s * 23, 15.4, 1), STONE2, { pat = "S" })
		part(t, "Corner", 5, 5, 5, g * CFrame.new(s * 6.6, 15.6, 0) * CFrame.Angles(0, 0, math.rad(45)), STONE2, DECO)
		local br = model(t, "Brazier")
		part(br, "Bowl", 4, 1.6, 4, g * CFrame.new(s * 9, 0.8 + 3, -12), STONE2, { pat = "W" })
		part(br, "Leg", 2, 3, 2, g * CFrame.new(s * 9, 1.5, -12), STONE, { pat = "W" })
		local f = part(br, "Fire", 2.2, 2.6, 2.2, g * CFrame.new(s * 9, 5.8, -12) * CFrame.Angles(0, math.rad(45), 0), rgb(255, 150, 50), { neon = true, deco = true, anim = { "Pulse", 2, 0.15 } })
		B.light(f, f.Color, 22, 1.4)
		S.column(t, g * CFrame.new(s * 31, -4, -10), 15, 3.4, STONE, STONE2, if s > 0 then nil else 0.55)
	end
	part(t, "Lintel", 38, 5, 9.6, g * CFrame.new(0, 24.4, 0), STONE3, { pat = "U" })
	part(t, "LintelLip", 41, 1.5, 11, g * CFrame.new(0, 27.4, 0), STONE2, { pat = "S" })
	part(t, "Crown", 24, 4.6, 8, g * CFrame.new(0, 30.2, 0), STONE, { pat = "U" })
	part(t, "Crown", 14, 4, 7, g * CFrame.new(0, 34.2, 0), STONE3, { pat = "U" })
	part(t, "GateBack", 17, 22, 2, g * CFrame.new(0, 11, 2.6), rgb(30, 18, 30), { pat = "U" })
	-- ten rays, in front of the frame: any four of them left visible could read as a cross
	local sc = g * CFrame.new(0, 10.4, -3.2)
	local sun = part(t, "SunDisc", 0.6, 9, 9, sc * CFrame.new(0, 0, 0.5) * CFrame.Angles(0, math.rad(90), 0), LAVA, { kind = "Cyl", neon = true, deco = true })
	B.light(sun, sun.Color, 46, 2)
	local rays = model(t, "SunRays")
	rays.PrimaryPart = B.ghost(rays, "Pivot", 0.4, 0.4, 0.4, sc)
	for k = 0, 9 do part(rays, "Ray", 1.5, 1.9, 0.5, sc * CFrame.Angles(0, 0, math.rad(k * 36 + 18)) * CFrame.new(0, 5.9, 0), EMBER, { neon = true, deco = true }) end
	B.anim(rays, "Spin", 0.25, 1)
	part(t, "Pupil", 1.5, 7.4, 0.6, sc, rgb(24, 12, 22), { deco = true, pat = "N" })
	for _, s in { -1, 1 } do M.horn(t, g * CFrame.new(s * 15, 27, 0) * CFrame.Angles(0, 0, math.rad(-s * 42)), 24, 5, -s, C.cream, EMBER) end
	S.pixels(t, "Icon", g * CFrame.new(0, 32, -4.4), S.icons.flame, 0.7, 0.8, { G = LAVA, D = EMBER })
	S.sign(t, g * CFrame.new(0, 24.4, -5.2), 20, 3, "sign_sungate", { frame = C.gold, color = rgb(40, 20, 34) })
end

-- A fan of black thorns with hot tips.
local function thorn(parent, x, y, z, r, h)
	local m = model(parent, "Thorn")
	local c, yaw = r.pick(ROCK), r.yaw()
	m.PrimaryPart = part(m, "Root", h * 0.42, h * 0.12, h * 0.42, at(x, y + h * 0.06, z, yaw), STONE2, { pat = "R" })
	for k = 0, 3 do
		local l = h * (if k == 0 then 1 else 0.45 + k * 0.09)
		local cf = at(x, y, z, yaw + k * 120) * CFrame.Angles(math.rad(if k == 0 then 0 else -30), 0, 0)
		part(m, "Spike", h * 0.13, l * 0.76, h * 0.13, cf * CFrame.new(0, l * 0.38, 0), c, { deco = k > 0, pat = "R" })
		N.pyramid(m, "Tip", cf * CFrame.new(0, l * 0.75, 0), h * 0.125, l * 0.25, LAVA, { neon = true, deco = true })
	end
end

return function(map)
	local r = B.rng(202)
	local m = model(map, "Desert")
	local land = T.land(m, {
		center = O, half = 224, cell = 14, seed = 23, height = height, coarse = 57, slope = 24, depth = 88, body = 13, chunk = 2, lip = function(h) return if h == -4 then ASH else LIP end, rock = ROCK, deep = { rgb(74, 44, 60), rgb(60, 36, 52), rgb(90, 52, 66) }, dirt = { rgb(120, 76, 82), rgb(102, 62, 74) },
		cap = function(x, z, h)
			if around(CRATER, x, z) < 34 then return ASH end
			if around(OASIS, x, z) < 40 and h == 0 then return GREEN end
			if h < 0 then return SAND2 end
			local n = B.noise(x, z, 46, 9)
			return if n > 0.45 then SAND3 elseif n < -0.5 then SAND2 else SAND
		end,
		noEdge = function(x, z, hi) return hi == 0 and trail(x, z) < 7 end,
	})
	local function y0(x, z) return land.y(x, z) or 0 end
	local trails = model(m, "Trails")
	for name, line in { West = WEST, East = EAST, Spine = SPINE } do
		T.path(trails, name, Common.shift(line, O), 11.5, function() return 0 end, r, { colors = { rgb(196, 158, 150), rgb(182, 142, 140), rgb(208, 172, 158) }, seg = 14, edge = { STONE2, ASH } })
	end
	temple(m, r)
	Common.home(m, O.X, 0, O.Z + 158, "sign_biome_desert", { stone = STONE, stoneD = STONE2, trim = LAVA })

	-- oasis
	local oa = model(m, "Oasis")
	local ox, oz = O.X + OASIS[1], O.Z + OASIS[2]
	land.fill(oa, -4.2, "Lava", -1.6, 2.2, LAVA, { deco = true, neon = true })
	for k = 0, 7 do
		local a = k * 45 + 12
		local x, z = ox + math.sin(math.rad(a)) * 33, oz + math.cos(math.rad(a)) * 33
		if land.y(x, z) == 0 and trail(x - O.X, z - O.Z) > 8 then part(oa, "Fang", 4, r.f(14, 26), 3, at(x, 6, z, a) * CFrame.Angles(math.rad(r.pick({ 15, 22 })), 0, 0), r.pick(ROCK), { pat = "R" }) end
	end
	for k = 0, 4 do
		local a = k * 72 + 30
		N.bush(oa, ox + math.sin(math.rad(a)) * 25.5, y0(ox + math.sin(math.rad(a)) * 25.5, oz + math.cos(math.rad(a)) * 25.5), oz + math.cos(math.rad(a)) * 25.5, r, { color = rgb(74, 38, 56), flower = EMBER })
		part(oa, "Crust", r.f(3, 6), 0.4, r.f(3, 5), at(ox + r.f(-9, 9), -1.4, oz + r.f(-9, 9), r.yaw()), ROCK[2], { deco = true, pat = "R", anim = { "Bob", 0.4, 0.2 } })
	end
	N.rock(oa, ox + 4, -4.2, oz - 4, r, { s = 8, tones = ROCK })

	-- ember crater: lava cracks and leaning basalt
	local cr = model(m, "EmberCrater")
	local cx, cz = O.X + CRATER[1], O.Z + CRATER[2]
	for k = 0, 7 do part(cr, "Crack", r.f(1, 2), 0.3, r.f(9, 16), at(cx, -3.95 + k * 0.02, cz, k * 45 + r.i(-1, 1) * 15) * CFrame.new(0, 0, -9), LAVA, { neon = true, deco = true }) end
	N.oct(cr, "Cone", at(cx, -2.2, cz), 13, 3.6, rgb(112, 70, 76), { pat = "R" })
	N.oct(cr, "Cone", at(cx, 1.4, cz, 15), 9, 4, rgb(128, 80, 82), { pat = "R" })
	local lava = part(cr, "Lava", 5, 0.8, 5, at(cx, 3.3, cz, 45), EMBER, { neon = true, deco = true, anim = { "Pulse", 1, 0.1 } })
	B.light(lava, lava.Color, 40, 2)
	for k = 0, 8 do
		local a = k * 40 + 9
		local x, z = cx + math.sin(math.rad(a)) * 29, cz + math.cos(math.rad(a)) * 29
		if trail(x - O.X, z - O.Z) > 9 then part(cr, "Basalt", 3.4, r.f(8, 17), 3.4, at(x, y0(x, z) + 3, z, a, r.pick({ -15, 0, 15 }), 0), r.pick({ rgb(104, 66, 74), rgb(122, 76, 80) }), { pat = "R" }) end
	end

	-- colonnade and arches along the spine
	local ru = model(m, "Ruins")
	for k, z in { 92, 66, 40 } do
		for _, s in { -1, 1 } do
			local x = O.X + (if z == 66 then 9 else if z == 40 then 7 else 3) + s * 13
			S.column(ru, at(x, 0, O.Z + z), 15, 3.2, STONE, STONE2, if (k + s) % 3 == 0 then 0.45 else nil)
		end
	end
	for _, q in { { 0, -52, 0 }, { -127, -40, 60 }, { 134, 44, -75 } } do
		local cf = at(O.X + q[1], 0, O.Z + q[2], q[3])
		M.hellgate(ru, cf, 17, 18, { stone = STONE, stoneD = STONE2, glow = LAVA, chains = q[2] == -52 })
	end
	for _, s in { -1, 1 } do -- fire that pours off the temple cliff, and chained rocks over the yard
		N.waterfall(ru, at(O.X + s * 34, 26.4, O.Z - 158.6, 180), 8, 26, r, { color = LAVA, foam = false })
		part(ru, "FirePool", 13, 0.5, 7, at(O.X + s * 34, 0.3, O.Z - 154), LAVA, { neon = true, deco = true })
		local i = N.islet(ru, "ChainedRock", O.X + s * 58, 46 + s * 5, O.Z - 96, 20, r, { cap = ASH, rock = ROCK, deep = { ROCK[2], STONE2 } })
		M.chain(ru, i.PrimaryPart.CFrame.Position - Vector3.new(0, 12, 0), Vector3.new(O.X + s * 64, 4, O.Z - 100), 9, 3, 1.5, STONE2)
	end
	-- the head of a horned giant, half swallowed by the ash
	local h = at(O.X - 44, 0, O.Z + 74, -150)
	local hd = model(ru, "BuriedHead")
	part(hd, "Head", 17, 13, 14, h * CFrame.new(0, 4.6, 0) * CFrame.Angles(0, 0, math.rad(15)), STONE2, { pat = "U" })
	part(hd, "Brow", 18, 3, 15, h * CFrame.new(-1.4, 9.4, 0) * CFrame.Angles(0, 0, math.rad(15)), STONE, { pat = "U" })
	for _, s in { -1, 1 } do
		part(hd, "Eye", 3, 4, 0.8, h * CFrame.new(s * 4.4 - 0.6, 5.4 + s * 1.2, -7.1) * CFrame.Angles(0, 0, math.rad(15)), LAVA, { neon = true, deco = true })
		M.horn(hd, h * CFrame.new(s * 6 - 2.6, 10 + s * 1.6, 0) * CFrame.Angles(0, 0, math.rad(15 - s * 30)), 13, 4, -s, C.cream, rgb(214, 180, 150))
	end
	N.oct(hd, "Dune", at(O.X - 44, 0.5, O.Z + 74, -150), 25, 1.2, SAND3, { pat = "S" })
	-- ribs over the east trail
	local bones = model(ru, "Bones")
	for k = 0, 4 do
		local cf = at(O.X + 145 - math.abs(k - 2) * 1.2, 0, O.Z + 26 - k * 10)
		for _, s in { -1, 1 } do
			local c = cf * CFrame.new(s * 10.5, 0, 0)
			part(bones, "Rib", 1.8, 9.6, 1.8, c * CFrame.new(s * 0.6, 4.4, 0) * CFrame.Angles(0, 0, math.rad(-s * 0)), C.cream, { pat = "S" })
			part(bones, "Rib", 1.5, 8.6, 1.5, c * CFrame.new(-s * 1.4, 12, 0) * CFrame.Angles(0, 0, math.rad(s * 30)), C.cream, DECO)
			part(bones, "Rib", 1.2, 6, 1.2, c * CFrame.new(-s * 5.4, 16.9, 0) * CFrame.Angles(0, 0, math.rad(s * 60)), C.cream, DECO)
		end
		part(bones, "Vertebra", 4, 2.4, 4.6, cf * CFrame.new(0, 18.6, 0), rgb(246, 224, 190), DECO)
	end

	local taken = { { O.X, O.Z, 34 }, { O.X, O.Z + 150, 46 }, { O.X, O.Z - 130, 96 }, { O.X + RUNE_AT[1], O.Z + RUNE_AT[2], 24 }, { ox, oz, 60 }, { cx, cz, 60 }, { O.X - 44, O.Z + 74, 30 } }
	for _, q in { { 0, -52, 30 }, { -127, -40, 32 }, { 134, 44, 32 }, { 3, 92, 34 }, { 9, 66, 34 }, { 7, 40, 34 } } do table.insert(taken, { O.X + q[1] - 12, O.Z + q[2], 9 }) table.insert(taken, { O.X + q[1] + 12, O.Z + q[2], 9 }) end
	for k = 0, 4 do table.insert(taken, { O.X + 134, O.Z + 26 - k * 10, 6 }) table.insert(taken, { O.X + 155, O.Z + 26 - k * 10, 6 }) end
	Common.plantsAlong(m, land, O, { WEST, EAST, SPINE }, { "sunfruitPalm", "emberVent", "sunfruitPalm", "sunfruitPalm", "emberVent" }, 10, 13, r, taken, function(_, z) return math.abs(z) < 134 end)
	Common.rune(m, "desert", at(O.X + RUNE_AT[1], 0, O.Z + RUNE_AT[2], -90), LAVA)
	M.brazier(m, at(O.X + 88, 0, O.Z - 140), 6, LAVA)

	local d = model(m, "Dressing")
	Common.scatter(land, O, 200, 16, 9, r, function(x, z, y) return y == 0 and trail(x, z) > 12 end, function(x, y, z) part(d, "Fissure", r.f(0.7, 1.6), 0.3, r.f(6, 13), at(x, y + 0.06, z, r.yaw()), LAVA, { neon = true, deco = true }) end, table.clone(taken))
	local function off(x, z) return trail(x, z) > 11 and Common.dist(SECRET, x, z) > 8 end
	local function dry(x, z, y) return y >= 0 and off(x, z) end
	Common.scatter(land, O, 205, 10, 17, r, dry, function(x, y, z) thorn(d, x, y, z, r, r.f(9, 19)) end, taken)
	Common.scatter(land, O, 205, 6, 22, r, dry, function(x, y, z) N.tree(d, x, y, z, r, { h = r.f(17, 26), leaf = r.pick({ rgb(186, 44, 56), rgb(220, 74, 52), rgb(150, 34, 60) }), trunk = rgb(50, 30, 44), trunk2 = rgb(40, 24, 38), glow = EMBER }) end, taken)
	Common.scatter(land, O, 205, 20, 13, r, dry, function(x, y, z) N.rock(d, x, y, z, r, { tones = ROCK, s = r.f(5, 12) }) end, taken)
	Common.scatter(land, O, 200, 8, 18, r, dry, function(x, y, z, k) S.column(d, at(x, y, z, r.yaw()), r.f(9, 15), 3, STONE, STONE2, r.pick({ 0.3, 0.5, 0.7 })) end, taken)
	Common.scatter(land, O, 200, 10, 9, r, dry, function(x, y, z) part(d, "RuinBlock", r.f(3, 5), r.f(2, 3.4), r.f(3, 4), at(x, y + 1, z, r.yaw(), 0, r.pick({ 0, 15 })), r.pick({ STONE, STONE2, STONE3 }), { pat = "U" }) end, taken)
	Common.scatter(land, O, 200, 10, 6, r, dry, function(x, y, z) N.tuft(d, x, y, z, r, rgb(210, 84, 60)) end, taken)
	Common.scatter(land, O, 200, 6, 6, r, dry, function(x, y, z) N.bush(d, x, y, z, r, { s = 3.6, color = rgb(78, 42, 60), flower = EMBER }) end, taken)
	Common.areaSpots(m, land, O, 212, taken, function(x, z) return trail(x, z) > 4 end)
	return land
end
