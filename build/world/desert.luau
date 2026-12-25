-- Sun Ruins: temple with the Sun Gate, oasis, ember crater, colonnade and the bones of something very large.
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local T = require("../lib/terrain")
local Common = require("./common")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local DECO = { deco = true, pat = "U" }
local O = Vector3.new(1100, 0, 0)

local SAND, SAND2, SAND3, LIP = rgb(244, 208, 146), rgb(236, 196, 132), rgb(250, 220, 164), rgb(228, 180, 112)
local ROCK = { rgb(222, 150, 108), rgb(204, 130, 96), rgb(236, 172, 124) }
local STONE, STONE2, STONE3 = rgb(238, 202, 148), rgb(216, 174, 118), rgb(250, 222, 174)
local ASH, GREEN = rgb(134, 84, 84), rgb(142, 196, 88)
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
		S.mark(t, g * CFrame.new(s * 13, 14, -4.5), 4.6, "paw", C.gold)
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
	part(t, "GateBack", 17, 22, 2, g * CFrame.new(0, 11, 2.6), rgb(150, 90, 50), { pat = "U" })
	-- ten rays, in front of the frame: any four of them left visible could read as a cross
	local sc = g * CFrame.new(0, 10.4, -3.2)
	local sun = part(t, "SunDisc", 0.6, 9, 9, sc * CFrame.new(0, 0, 0.5) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 186, 60), { kind = "Cyl", neon = true, deco = true })
	B.light(sun, sun.Color, 46, 2)
	local rays = model(t, "SunRays")
	rays.PrimaryPart = B.ghost(rays, "Pivot", 0.4, 0.4, 0.4, sc)
	for k = 0, 9 do part(rays, "Ray", 1.5, 1.9, 0.5, sc * CFrame.Angles(0, 0, math.rad(k * 36 + 18)) * CFrame.new(0, 5.9, 0), rgb(255, 236, 150), { neon = true, deco = true }) end
	B.anim(rays, "Spin", 0.25, 1)
	part(t, "SunHeart", 3.6, 3.6, 0.5, sc * CFrame.Angles(0, 0, math.rad(45)), rgb(255, 246, 200), { neon = true, deco = true })
	S.pixels(t, "Icon", g * CFrame.new(0, 32, -4.4), S.icons.sun, 0.7, 0.8, { G = C.gold })
	S.sign(t, g * CFrame.new(0, 24.4, -5.2), 20, 3, "sign_sungate", { frame = STONE2, color = rgb(170, 104, 60) })
end

return function(map)
	local r = B.rng(202)
	local m = model(map, "Desert")
	local land = T.land(m, {
		center = O, half = 224, cell = 14, seed = 23, height = height, coarse = 57, slope = 24, depth = 88, body = 13, chunk = 2, lip = function(h) return if h == -4 then ASH else LIP end, rock = ROCK, deep = { rgb(184, 112, 92), rgb(164, 96, 84), rgb(196, 126, 98) }, dirt = { rgb(236, 176, 122), rgb(214, 150, 104) },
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
		T.path(trails, name, Common.shift(line, O), 11.5, function() return 0 end, r, { colors = { STONE3, rgb(246, 214, 162), STONE }, seg = 14, edge = { STONE, STONE2 } })
	end
	temple(m, r)
	Common.home(m, O.X, 0, O.Z + 158, "sign_biome_desert", { stone = STONE, stoneD = STONE2, board = rgb(200, 130, 80) })

	-- oasis
	local oa = model(m, "Oasis")
	local ox, oz = O.X + OASIS[1], O.Z + OASIS[2]
	land.fill(oa, -4.2, "Water", -1.6, 2.2, C.water, { deco = true, pat = "N", t = 0.22, shadow = false })
	for k = 0, 7 do
		local a = k * 45 + 12
		local x, z = ox + math.sin(math.rad(a)) * 33, oz + math.cos(math.rad(a)) * 33
		if land.y(x, z) == 0 and trail(x - O.X, z - O.Z) > 8 then N.palm(oa, x, 0, z, r, { h = r.f(18, 27), yaw = a }) end
	end
	for k = 0, 4 do
		local a = k * 72 + 30
		N.bush(oa, ox + math.sin(math.rad(a)) * 25.5, y0(ox + math.sin(math.rad(a)) * 25.5, oz + math.cos(math.rad(a)) * 25.5), oz + math.cos(math.rad(a)) * 25.5, r, { color = rgb(104, 176, 76), flower = C.pink[1] })
		part(oa, "LilyPad", 3, 0.24, 2.4, at(ox + r.f(-9, 9), -1.4, oz + r.f(-9, 9), r.yaw()), rgb(104, 196, 96), { deco = true, pat = "S" })
	end
	N.rock(oa, ox + 4, -4.2, oz - 4, r, { s = 8, tones = ROCK, moss = GREEN })

	-- ember crater: lava cracks and leaning basalt
	local cr = model(m, "EmberCrater")
	local cx, cz = O.X + CRATER[1], O.Z + CRATER[2]
	for k = 0, 7 do part(cr, "Crack", r.f(1, 2), 0.3, r.f(9, 16), at(cx, -3.95 + k * 0.02, cz, k * 45 + r.i(-1, 1) * 15) * CFrame.new(0, 0, -9), rgb(255, 128, 40), { neon = true, deco = true }) end
	N.oct(cr, "Cone", at(cx, -2.2, cz), 13, 3.6, rgb(112, 70, 76), { pat = "R" })
	N.oct(cr, "Cone", at(cx, 1.4, cz, 15), 9, 4, rgb(128, 80, 82), { pat = "R" })
	local lava = part(cr, "Lava", 5, 0.8, 5, at(cx, 3.3, cz, 45), rgb(255, 150, 50), { neon = true, deco = true, anim = { "Pulse", 1, 0.1 } })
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
		local a = model(ru, "Arch")
		for _, s in { -1, 1 } do
			part(a, "Pier", 5, 17, 5, cf * CFrame.new(s * 11, 8.5, 0), STONE, { pat = "U" })
			part(a, "PierFoot", 6.4, 2.4, 6.4, cf * CFrame.new(s * 11, 1.2, 0), STONE2, { pat = "U" })
			part(a, "Capital", 6.2, 1.6, 6.2, cf * CFrame.new(s * 11, 17.4, 0), STONE2, DECO)
		end
		part(a, "Beam", 25, 3.4, 4.6, cf * CFrame.new(-1, 19.8, 0), STONE3, { pat = "U" })
		part(a, "BeamBreak", 4.6, 3.4, 4, cf * CFrame.new(13.2, 19.8, 0) * CFrame.Angles(0, math.rad(-90), 0), STONE3, { kind = "Wedge" })
		part(a, "TopBlock", 8, 2.6, 4, cf * CFrame.new(-6, 22.8, 0), STONE, { pat = "U" })
		part(a, "Fallen", 4, 3, 3.6, cf * CFrame.new(16.5, 1.4, -3) * CFrame.Angles(0, math.rad(30), math.rad(15)), STONE, { pat = "U" })
	end
	-- a giant stone Wildling head, half swallowed by the dune
	local h = at(O.X - 44, 0, O.Z + 74, -150)
	local hd = model(ru, "BuriedHead")
	part(hd, "Head", 17, 13, 14, h * CFrame.new(0, 4.6, 0) * CFrame.Angles(0, 0, math.rad(15)), STONE2, { pat = "U" })
	part(hd, "Brow", 18, 3, 15, h * CFrame.new(-1.4, 9.4, 0) * CFrame.Angles(0, 0, math.rad(15)), STONE, { pat = "U" })
	for _, s in { -1, 1 } do
		part(hd, "Eye", 3, 4, 0.8, h * CFrame.new(s * 4.4 - 0.6, 5.4 + s * 1.2, -7.1) * CFrame.Angles(0, 0, math.rad(15)), rgb(120, 72, 60), DECO)
		N.pyramid(hd, "Ear", h * CFrame.new(s * 6 - 3, 10.6 + s * 1.6, 0) * CFrame.Angles(0, 0, math.rad(15)), 6, 8, STONE, { pat = "U" })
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
	Common.nodesAlong(m, "desert", land, O, { WEST, EAST, SPINE }, { "sunfruitPalm", "emberVent", "sunfruitPalm", "sunfruitPalm", "emberVent" }, 28, 13, r, taken, function(_, z) return math.abs(z) < 134 end, 17)
	Common.rune(m, "desert", at(O.X + RUNE_AT[1], 0, O.Z + RUNE_AT[2], -90), rgb(255, 176, 56))
	N.cactus(m, O.X + 88, 0, O.Z - 140, r, { h = 13 })

	local d = model(m, "Dressing")
	local function off(x, z) return trail(x, z) > 11 and Common.dist(SECRET, x, z) > 8 end
	local function dry(x, z, y) return y >= 0 and off(x, z) end
	Common.scatter(land, O, 205, 15, 17, r, dry, function(x, y, z) N.cactus(d, x, y, z, r, { h = r.f(9, 17) }) end, taken)
	Common.scatter(land, O, 205, 7, 22, r, dry, function(x, y, z) N.palm(d, x, y, z, r, { h = r.f(17, 26) }) end, taken)
	Common.scatter(land, O, 205, 20, 13, r, dry, function(x, y, z) N.rock(d, x, y, z, r, { tones = ROCK, s = r.f(5, 12) }) end, taken)
	Common.scatter(land, O, 200, 8, 18, r, dry, function(x, y, z, k) S.column(d, at(x, y, z, r.yaw()), r.f(9, 15), 3, STONE, STONE2, r.pick({ 0.3, 0.5, 0.7 })) end, taken)
	Common.scatter(land, O, 200, 10, 9, r, dry, function(x, y, z) part(d, "RuinBlock", r.f(3, 5), r.f(2, 3.4), r.f(3, 4), at(x, y + 1, z, r.yaw(), 0, r.pick({ 0, 15 })), r.pick({ STONE, STONE2, STONE3 }), { pat = "U" }) end, taken)
	Common.scatter(land, O, 200, 10, 6, r, dry, function(x, y, z) N.tuft(d, x, y, z, r, rgb(178, 170, 84)) end, taken)
	Common.scatter(land, O, 200, 10, 6, r, dry, function(x, y, z) N.bush(d, x, y, z, r, { s = 3.6, color = rgb(150, 172, 80), flower = C.gold }) end, taken)
	Common.eggSpots(m, land, O, 212, taken, function(x, z) return trail(x, z) > 4 end)
	return land
end
