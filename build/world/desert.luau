-- Ashen Abyss: the bones of one enormous beast. Its skull bites the trail, its ribs arch over the way to the citadel with the burning eye;
-- black mesas and hanging rocks on both sides, fire below.
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local M = require("../lib/mythic")
local T = require("../lib/terrain")
local P = require("../lib/props")
local Common = require("./common")
local X = require("./explore")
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
local WEST = Common.curve({ { 0, 118 }, { -44, 126 }, { -96, 134 }, { -136, 92 }, { -126, 36 }, { -118, -22 }, { -66, -66 }, { 0, -78 } }, false, 2)
local EAST = Common.curve({ { 0, 118 }, { 48, 120 }, { 100, 104 }, { 112, 66 }, { 146, 30 }, { 130, -30 }, { 70, -84 }, { 0, -78 } }, false, 2)
local SPINE = Common.curve({ { 0, 160 }, { 0, 118 }, { 0, 62 }, { 0, 0 }, { 0, -40 }, { 0, -78 }, { 0, -104 } }, false, 3)
local SKULL, MESA, CAVE = { 0, 14 }, { -62, 88 }, { 112, 142 }
local HOLD = { { 66, 84, 22, 20 }, { 150, 92, 16, 20 } } -- lower mesas of the first area: centre and half size
local OASIS, CRATER = { -72, 14 }, { 72, 6 }
local RUNE_AT = { 60, -176 } -- in a cleft behind the temple
local SECRET = { { 84, -84 }, { 104, -128 }, { 92, -164 }, RUNE_AT }

local function trail(x, z) return math.min(Common.dist(WEST, x, z), Common.dist(EAST, x, z), Common.dist(SPINE, x, z)) end
local function around(p, x, z) return math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) end

local function height(x, z)
	local d = math.sqrt(x * x + z * z)
	if d > 204 + B.noise(x, z, 60, 91) * 14 then return nil end
	if around(CAVE, x, z) < 17 then return 0 end
	if trail(x, z) < 10 or Common.dist(SECRET, x, z) < 9 then return 0 end
	if around(OASIS, x, z) < 21 + B.noise(x, z, 18, 3) * 5 then return -4.2 end -- its own level, so water only fills the pond
	if around(CRATER, x, z) < 23 + B.noise(x, z, 18, 6) * 4 then return -4 end
	if z < -104 and math.abs(x) < 50 then return if z < -160 then 26 else 0 end -- temple yard
	local mx, mz = math.abs(x - MESA[1]), math.abs(z - MESA[2]) -- the great mesa: three terraces, a jump each
	if mx < 15 and mz < 14 then return 18 elseif mx < 27 and mz < 21 then return 12 elseif mx < 39 and mz < 27 then return 6 end
	for _, q in HOLD do if math.abs(x - q[1]) < q[3] and math.abs(z - q[2]) < q[4] then return if math.abs(x - q[1]) < q[3] - 12 and math.abs(z - q[2]) < q[4] - 8 then 12 else 6 end end
	if around(SKULL, x, z) < 34 or (math.abs(x) < 26 and z < 40 and z > -104) then return 0 end
	local n = B.noise(x, z, 60, 45) * 14
	local rim = d - (166 + n)
	if rim > 26 then return 18 elseif rim > 13 then return 12 elseif rim > 0 then return 6 end
	local mesa = B.noise(x, z, 52, 77)
	if trail(x, z) > 18 and around(OASIS, x, z) > 40 and around(CRATER, x, z) > 38 then
		if mesa > 0.5 then return 12 elseif mesa > 0.26 then return 6 end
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
		P.place(t, "AbyssBrazier", g * CFrame.new(s * 9.4, 0, -12), 1, { light = { LAVA, 24, 1.5 } })
		P.place(t, "AbyssSpire", g * CFrame.new(s * 31, -4, -9), 1.1)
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
		if land.y(x, z) == 0 and trail(x - O.X, z - O.Z) > 8 then P.put(oa, "AbyssSpire", x, 0, z, a, r.f(0.6, 1.15)) end
	end
	for k = 0, 4 do
		local a = k * 72 + 30
		N.bush(oa, ox + math.sin(math.rad(a)) * 25.5, y0(ox + math.sin(math.rad(a)) * 25.5, oz + math.cos(math.rad(a)) * 25.5), oz + math.cos(math.rad(a)) * 25.5, r, { color = rgb(74, 38, 56), flower = EMBER })
		part(oa, "Crust", r.f(3, 6), 0.4, r.f(3, 5), at(ox + r.f(-9, 9), -1.4, oz + r.f(-9, 9), r.yaw()), ROCK[2], { deco = true, pat = "R", anim = { "Bob", 0.4, 0.2 } })
	end
	local crag = P.put(oa, "AbyssRock", ox + 2, -4.2, oz - 2, 30, 1.9)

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
		if trail(x - O.X, z - O.Z) > 9 then P.put(cr, if k % 3 == 0 then "AbyssSpire" else "AbyssRock", x, y0(x, z), z, a, r.f(0.7, 1.2)) end
	end

	-- the beast: skull on the trail with its mouth open towards the portal, then its ribs, a pair every 17 studs
	local ru = model(m, "Ruins")
	local skull = P.put(m, "AbyssSkull", O.X + SKULL[1], 0, O.Z + SKULL[2], 180, 1.7, { streaming = "Persistent", light = { LAVA, 50, 2 } })
	local side = P.leans("AbyssRib")
	for k = 0, 4 do
		for _, s in { -1, 1 } do P.put(ru, "AbyssRib", O.X + s * (16 - math.abs(k - 1.5)), 0, O.Z - 14 - k * 16, if s == side then 180 else 0, 1.75 - math.abs(k - 1.5) * 0.18) end
	end
	for _, q in { { -124, -10, 85 }, { 141, 12, -75 } } do M.hellgate(ru, at(O.X + q[1], 0, O.Z + q[2], q[3]), 17, 18, { stone = STONE, stoneD = STONE2, glow = LAVA, chains = false }) end
	for _, s in { -1, 1 } do -- fire that pours off the temple cliff, and chained rocks over the yard
		N.waterfall(ru, at(O.X + s * 34, 26.4, O.Z - 158.6, 180), 8, 26, r, { color = LAVA, foam = false })
		part(ru, "FirePool", 13, 0.5, 7, at(O.X + s * 34, 0.3, O.Z - 154), LAVA, { neon = true, deco = true })
		local i = N.islet(ru, "ChainedRock", O.X + s * 58, 46 + s * 5, O.Z - 96, 20, r, { cap = ASH, rock = ROCK, deep = { ROCK[2], STONE2 } })
		for k = 0, 3 do P.put(ru, "AbyssChain", O.X + s * 58, 31 - k * 6 + s * 5, O.Z - 96, 0, 1.05) end
	end
	local taken = { { O.X, O.Z + 150, 46 }, { O.X, O.Z - 130, 96 }, { O.X + RUNE_AT[1], O.Z + RUNE_AT[2], 24 }, { ox, oz, 60 }, { cx, cz, 60 }, { O.X, O.Z + SKULL[2], 76 }, { O.X - 124, O.Z - 10, 32 }, { O.X + 141, O.Z + 12, 32 }, { O.X + CAVE[1], O.Z + CAVE[2], 40 }, { O.X - 24, O.Z + 136, 22 } }
	for k = 0, 4 do table.insert(taken, { O.X, O.Z - 14 - k * 16, 44 }) end
	local function keep(x, z, d) table.insert(taken, { O.X + x, O.Z + z, d }) end

	---------------------------------------------------------------- exploring
	local function ground(x, z) return assert(land.y(O.X + x, O.Z + z), `no ground at {x}, {z}`) end
	local function chest(x, z, yaw, y) X.chest(m, O.X + x, y or ground(x, z), O.Z + z, yaw) keep(x, z, 12) end
	local rock = { cap = LIP, rock = ROCK }
	local GLOW = rgb(255, 170, 80)
	-- east: a cave behind a curtain of fire
	local cave = X.hollow(m, B.face(O.X + CAVE[1] - 3, 0, O.Z + CAVE[2] - 5, O.X + 70, O.Z + 92), 14, 11, 11, r, { rock = ROCK, cap = LIP, fall = LAVA, glow = GLOW, foam = false })
	X.fragment(m, "desert1", cave.X, 0, cave.Z)
	chest(CAVE[1] - 1, CAVE[2] - 1, 160, 15.1)
	-- west: the great mesa with a tower of basalt on it; from there, chained rocks lead over the wall to the crown of the skull
	local top = ground(MESA[1], MESA[2])
	X.vista(m, "vista_desert_mesa", O.X + MESA[1] + 5, top, O.Z + MESA[2] + 4, { stone = STONE2, lamp = "AbyssBrazier", glow = LAVA })
	X.fragment(m, "desert2", O.X + MESA[1] - 34, ground(MESA[1] - 34, MESA[2] + 20), O.Z + MESA[2] + 20) -- behind it, on the first step
	X.fragment(m, "desert3", O.X - 25, X.drift(m, O.X - 25, 15, O.Z + 110, 10, rock), O.Z + 110) -- hangs beside the trail: glide or dash from the mesa
	local crown = assert(P.top(skull, O.X, O.Z + SKULL[2]), "the skull has no top")
	for k, q in { { -50, 70 }, { -42, 54 }, { -30, 42 }, { -22, 28 } } do
		local y = top + (crown - top) * k / 5
		X.drift(m, O.X + q[1], y, O.Z + q[2], 9, rock)
		P.put(ru, "AbyssChain", O.X + q[1], y - 4, O.Z + q[2], k * 40, 0.9)
	end
	chest(SKULL[1], SKULL[2] - 2, 180, crown)
	X.fragment(m, "desert4", O.X, 0.4, O.Z + SKULL[2] - 6) -- inside the skull
	X.fragment(m, "desert5", O.X + OASIS[1] + 2, P.top(crag, ox + 2, oz - 2) or 6, O.Z + OASIS[2] - 2) -- on the crag in the lake of fire
	-- citadel: from the shoulders of the gate to its lintel, between the horns
	X.drifts(m, { { O.X + 46, 14, O.Z - 126, 9 }, { O.X + 44, 25, O.Z - 144, 9 } }, rock)
	X.fragment(m, "desert6", O.X, 48.3, O.Z - 150)
	X.vista(m, "vista_desert_citadel", O.X - 23, 28.3, O.Z - 151, { stone = STONE2, glow = LAVA })
	chest(32, 108, 160)
	chest(66, 84, 180)
	chest(-96, 104, 90, ground(-96, 104))
	chest(152, 92, 90)
	chest(-150, 60, 90)
	chest(CRATER[1] + 14, CRATER[2] - 14, 135)
	chest(-84, -100, 200)
	chest(30, -112, 180, ground(30, -112))
	chest(23, -151, 180, 28.3)
	chest(RUNE_AT[1] + 12, RUNE_AT[2] + 12, 90)
	local course = {}
	for _, q in { { -66, 126 }, { -116, 128 }, { -136, 92 }, { -104, 70 }, { -50, 67.5 }, { 4, 78 }, { 66, 84 }, { 112, 68 }, { 152, 92 }, { 108, 108 }, { 52, 122 }, { 10, 100 } } do
		table.insert(course, { O.X + q[1], ground(q[1], q[2]), O.Z + q[2] })
		keep(q[1], q[2], 15)
	end
	X.trial(m, "desert", B.face(O.X - 24, 0, O.Z + 136, O.X, O.Z + 150), course)

	Common.plantsAlong(m, land, O, { WEST, EAST }, { "sunfruitPalm", "emberVent", "emberVent" }, 5, 13, r, taken, function(_, z) return math.abs(z) < 134 end)
	Common.rune(m, "desert", at(O.X + RUNE_AT[1], 0, O.Z + RUNE_AT[2], -90), LAVA)
	P.put(m, "AbyssBrazier", O.X + 88, 0, O.Z - 140, 0, 1, { light = { LAVA, 24, 1.4 } })

	-- places for objects first: the dressing grows round them
	Common.areaSpots(m, land, O, 212, taken, function(x, z) return trail(x, z) > 4 end)
	local d = model(m, "Dressing")
	Common.scatter(land, O, 200, 16, 9, r, function(x, z, y) return y == 0 and trail(x, z) > 12 end, function(x, y, z) part(d, "Fissure", r.f(0.7, 1.6), 0.3, r.f(6, 13), at(x, y + 0.06, z, r.yaw()), LAVA, { neon = true, deco = true }) end, table.clone(taken))
	local function dry(x, z, y) return y >= 0 and trail(x, z) > 12 and Common.dist(SECRET, x, z) > 9 and not (math.abs(x) < 34 and z > 30) end -- the view of the skull stays open
	local function put(name, n, gap, low, high, ok) Common.scatter(land, O, 205, n, gap, r, ok or dry, function(x, y, z) P.put(d, name, x, y, z, r.i(0, 11) * 30, r.f(low, high)) end, taken) end
	for k, q in { { -13, 104 }, { 13, 88 }, { -120, 108 }, { 124, 60 }, { -108, -44 }, { 118, -52 } } do
		if land.y(O.X + q[1], O.Z + q[2]) == 0 then P.put(d, "AbyssBrazier", O.X + q[1], 0, O.Z + q[2], 0, 1.1, { light = if k % 2 == 1 then { LAVA, 22, 1.3 } else nil }) end
	end
	put("AbyssSpire", 9, 24, 1.3, 2.3, function(x, z, y) return y >= 6 and dry(x, z, y) end)
	put("AbyssSpire", 8, 19, 0.6, 1.2)
	put("AbyssTree", 16, 16, 0.9, 1.7)
	put("AbyssRock", 17, 13, 0.7, 1.9)
	put("AbyssRib", 4, 20, 0.8, 1.2)
	Common.scatter(land, O, 200, 6, 16, r, dry, function(x, y, z) S.column(d, at(x, y, z, r.yaw()), r.f(9, 15), 3, STONE, STONE2, r.pick({ 0.3, 0.5, 0.7 })) end, taken)
	Common.scatter(land, O, 200, 9, 6, r, dry, function(x, y, z) N.tuft(d, x, y, z, r, rgb(210, 84, 60)) end, taken)
	-- beyond the edge: needles of basalt, another skull, a chain as thick as a tower
	local far = { cap = ASH, rock = ROCK, deep = { rgb(74, 44, 60), rgb(60, 36, 52) } }
	for _, q in { { "AbyssSpire", -170, -50, -290, 7, 20 }, { "AbyssSpire", 130, -40, -320, 9, 70 }, { "AbyssSkull", 310, -30, -70, 4, 100 }, { "AbyssSpire", -320, -44, 30, 8, 0 }, { "AbyssRib", -270, -30, -170, 7, 30 }, { "AbyssSpire", 300, -50, 120, 6, 40 } } do X.horizon(m, q[1], O.X + q[2], q[3], O.Z + q[4], q[5], q[6], r, far) end
	return land
end
