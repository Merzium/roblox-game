-- Celestial Spires: marble over the clouds. Everything climbs: stairs to the plateau where a sun hangs broken in its rings, clouds that carry
-- your weight, faceless angels, and the Temple of Dawn inside the great peak.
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
local O = Vector3.new(-1100, 0, 0)

local SNOW, SNOW2, SNOW3 = rgb(212, 206, 228), rgb(194, 188, 216), rgb(226, 220, 238)
local ROCK = { rgb(150, 146, 190), rgb(128, 124, 172), rgb(172, 168, 206) }
local ICE, ICE2, SEA = rgb(140, 196, 238), rgb(176, 218, 246), rgb(86, 146, 220)
local ICES = { rgb(120, 206, 250), rgb(168, 228, 255), rgb(96, 170, 240) }
local WEST = Common.curve({ { 0, 118 }, { -52, 104 }, { -110, 88 }, { -146, 36 }, { -140, -30 }, { -90, -84 }, { 0, -92 } }, false, 2)
local EAST = Common.curve({ { 0, 118 }, { 46, 124 }, { 100, 100 }, { 136, 40 }, { 122, -40 }, { 58, -94 }, { 0, -92 } }, false, 2)
local SPINE = Common.curve({ { 0, 160 }, { 0, 118 }, { 0, 60 }, { 0, 0 }, { 0, -50 }, { 0, -92 }, { 0, -170 } }, false, 3)
local RIVER = Common.curve({ { 196, -120 }, { 150, -92 }, { 92, -34 }, { 60, 30 }, { 58, 84 }, { 74, 150 }, { 82, 230 } }, false, 6)
local LAKE, CAVE, HOLD = { -92, 14 }, { -88, 140 }, { 118, 128 }
local PLATEAU = 48
local RUNE_AT = { 170, 104 }
local SECRET = { { 126, 58 }, { 158, 70 }, RUNE_AT }

local function trail(x, z) return math.min(Common.dist(WEST, x, z), Common.dist(EAST, x, z), Common.dist(SPINE, x, z)) end

local function around(p, x, z) return math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) end
local function height(x, z)
	local d = math.sqrt(x * x + z * z)
	if d > 204 + B.noise(x, z, 60, 61) * 14 then return nil end
	local river = Common.dist(RIVER, x, z)
	if river < 9 then return -5 end
	if d < PLATEAU then return 6 end -- the plateau of the orrery, stairs on both sides
	if around(CAVE, x, z) < 17 then return 0 end
	if trail(x, z) < 10 or Common.dist(SECRET, x, z) < 9 then return 0 end
	if math.sqrt((x - LAKE[1]) ^ 2 + ((z - LAKE[2]) * 1.15) ^ 2) < 34 + B.noise(x, z, 26, 14) * 9 then return -1.4 end
	local hold = ((x - HOLD[1]) / 40) ^ 2 + ((z - HOLD[2]) / 30) ^ 2 -- terraces that carry the way up to the clouds
	if hold < 0.2 then return 18 elseif hold < 0.5 then return 12 elseif hold < 1 then return 6 end
	if z < -118 and math.abs(x) < 112 then -- the great peak, hollow in the middle
		if math.abs(x) < 24 and z > -182 then return 0 end
		local e = math.abs(x) + B.noise(x, z, 30, 19) * 14 + math.max(0, -150 - z) * 0.2
		if z < -126 then return if e < 40 then 48 elseif e < 58 then 36 elseif e < 76 then 24 else 12 end
		return if math.abs(x) < 36 then 0 else 6
	end
	local rim = d - (164 + B.noise(x, z, 60, 33) * 14)
	if rim > 13 then return 12 elseif rim > 0 then return 6 end
	local hill = B.noise(x, z, 56, 52)
	if trail(x, z) > 18 and river > 20 then
		if hill > 0.5 then return 12 elseif hill > 0.25 then return 6 end
	end
	return 0
end

local function grotto(m, r)
	local g = model(m, "IceGrotto")
	local ox, oz = O.X, O.Z
	-- roof over the hollow: thick stone, snow on top, icicles below
	part(g, "Roof", 64, 14, 56, at(ox, 34, oz - 160), ROCK[1], { pat = "R" })
	part(g, "Roof", 52, 12, 50, at(ox, 46.6, oz - 163), ROCK[3], { pat = "R" })
	part(g, "SnowCap", 70, 4, 60, at(ox, 42, oz - 161), SNOW2, { pat = "S" })
	part(g, "SnowCap", 58, 4, 50, at(ox, 54, oz - 164), SNOW, { pat = "S" })
	part(g, "SnowCap", 36, 5, 34, at(ox + 4, 58, oz - 168), SNOW3, { pat = "S" })
	N.pyramid(g, "Peak", at(ox, 60, oz - 170, 15), 34, 30, SNOW, { pat = "S" })
	M.halo(g, at(ox, 98, oz - 170), 20, 18, C.gold, { tilt = 8, w = 2, d = 1.6, gaps = { [5] = true }, speed = 0.1 })
	N.pyramid(g, "Peak", at(ox - 24, 52, oz - 172, 30), 24, 24, SNOW2, { pat = "S" })
	N.pyramid(g, "Peak", at(ox + 26, 52, oz - 166, 45), 22, 20, SNOW2, { pat = "S" })
	-- mouth: stacked ice arch
	for _, s in { -1, 1 } do
		part(g, "MouthPier", 9, 22, 9, at(ox + s * 22, 11, oz - 131, s * 15), ROCK[2], { pat = "R" })
		part(g, "MouthIce", 5, 24, 5, at(ox + s * 16.4, 12, oz - 128.6, s * 30), ICES[1], { pat = "N" })
		part(g, "MouthIce", 5, 12, 5, at(ox + s * 13.4, 23, oz - 129, 0, 0, s * 45), ICES[2], { deco = true, pat = "N" })
		part(g, "MouthDrift", 14, 3, 9, at(ox + s * 27, 1.5, oz - 125, s * 15), SNOW3, { pat = "S" })
		P.put(g, "SpireCrystalA", ox + s * 28, 0, oz - 118, s * 30, 1.2)
	end
	part(g, "MouthBeam", 26, 6, 7, at(ox, 28.4, oz - 129.4), ICES[1], { deco = true, pat = "N" })
	part(g, "MouthSnow", 44, 4, 13, at(ox, 32.6, oz - 131), SNOW, { pat = "S" })
	for k = -4, 4 do
		local h = 3 + (k * 7 % 4) * 1.5
		N.pyramid(g, "Icicle", at(ox + k * 3.1, 25.6, oz - 128.6 + (k % 2) * 1.2, 45) * CFrame.Angles(math.rad(180), 0, 0), 2, h, ICES[k % 3 + 1], { deco = true, pat = "N" })
	end
	S.sign(g, at(ox, 33.4, oz - 123.8, 180), 20, 3.4, "sign_icecave", { frame = C.gold, color = rgb(52, 44, 92) })
	-- inside: glowing heart crystal and side clusters
	part(g, "Floor", 46, 0.5, 48, at(ox, 0.1, oz - 158), rgb(236, 214, 168), { pat = "S" })
	part(g, "BackGlow", 34, 20, 0.8, at(ox, 11, oz - 181), rgb(255, 214, 130), { neon = true, deco = true })
	for k = -2, 2 do N.crystal(g, at(ox + k * 7, 0, oz - 178 + math.abs(k), 45), 4.2, 20 - math.abs(k) * 4, ICES[(k + 2) % 3 + 1], { pat = "N", deco = k ~= 0 }) end
	local heart = part(g, "Heart", 3, 3, 3, at(ox, 5, oz - 170, 45), rgb(200, 250, 255), { neon = true, deco = true, anim = { "Bob", 0.7, 0.8 } })
	B.light(heart, rgb(110, 216, 255), 46, 2.2)
	N.oct(g, "HeartStand", at(ox, 1.1, oz - 170), 6, 1.6, ROCK[2], { pat = "U" })
	for _, s in { -1, 1 } do for k = 0, 2 do P.put(g, if k == 1 then "SpireCrystalA" else "SpireCrystalB", ox + s * 19.5, 0.36, oz - 144 - k * 13, s * 90 + k * 40, 1 + k * 0.2) end end
end

return function(map)
	local r = B.rng(303)
	local m = model(map, "Frost")
	local land = T.land(m, {
		center = O, half = 224, cell = 14, keep = function(x, z) return Common.dist(RIVER, x, z) < 16 end, seed = 29, height = height, coarse = 57, slope = 24, depth = 92, body = 14, chunk = 2, lip = function(h) return if h < 0 then ICE2 else SNOW3 end, rock = ROCK, deep = { rgb(118, 112, 162), rgb(100, 94, 146), rgb(136, 130, 178) }, dirt = { rgb(220, 178, 104), rgb(200, 156, 88) }, capThick = 3,
		cap = function(x, z, h)
			if h == -5 then return rgb(92, 118, 178) elseif h < 0 then return if B.noise(x, z, 24, 3) > 0.1 then ICE2 else ICE end
			return if B.noise(x, z, 46, 12) > 0.35 then SNOW2 else SNOW
		end,
		noEdge = function(x, z, hi) return hi == 0 and trail(x, z) < 7 or (z < -116 and math.abs(x) < 34) end,
	})
	local function y0(x, z) return land.y(x, z) or 0 end
	local trails = model(m, "Trails")
	for name, line in { West = WEST, East = EAST, Spine = SPINE } do
		T.path(trails, name, Common.shift(line, O), 11.5, if name == "Spine" then function(x, z) return land.y(x, z) or 0 end else function() return 0 end, r, { step = rgb(226, 220, 240), step2 = SNOW3, cheek = ROCK[1], colors = { rgb(238, 214, 164), rgb(226, 200, 150), rgb(242, 226, 190) }, seg = 14, edge = { C.gold, ROCK[1] } })
	end
	grotto(m, r)
	Common.home(m, O.X, 0, O.Z + 158, "sign_biome_frost", { stone = rgb(226, 222, 240), stoneD = ROCK[2] })

	-- cold river with drifting floes
	local water = model(m, "River")
	land.fill(water, -5, "Water", -2.2, 2.4, SEA, { deco = true, pat = "N", t = 0.2, shadow = false })
	local mouth
	for k, q in Common.shift(RIVER, O) do
		if land.y(q[1], q[2]) == -5 then
			mouth = q
			if k % 2 == 0 then part(water, "Floe", r.f(4, 7), 0.8, r.f(3, 6), at(q[1] + r.f(-4, 4), -2, q[2] + r.f(-4, 4), r.yaw()), SNOW, { pat = "S", anim = { "Bob", 0.5, 0.25 } }) end
		end
	end
	if mouth then
		local ez = mouth[2]
		while land.y(mouth[1], ez) do ez += 1 end
		N.waterfall(m, at(mouth[1], -2, ez + 1.4, 180), 20, 56, r, { color = SEA, streaks = 6, foam = false })
	end
	for _, line in { EAST } do
		for k = 2, #line - 1 do
			if Common.dist(RIVER, line[k][1], line[k][2]) < 11 and (k == 2 or Common.dist(RIVER, line[k - 1][1], line[k - 1][2]) >= 11) then
				local a, b = line[k - 1], line[math.min(k + 1, #line)]
				local bx, bz, best = 0, 0, 99
				for u = 0, 20 do
					local x, z = a[1] + (b[1] - a[1]) * u / 20, a[2] + (b[2] - a[2]) * u / 20
					local dd = Common.dist(RIVER, x, z)
					if dd < best then bx, bz, best = x, z, dd end
				end
				local dir = Vector3.new(b[1] - a[1], 0, b[2] - a[2]).Unit
				local c = O + Vector3.new(bx, 0.35, bz)
				S.bridge(m, c - dir * 23, c + dir * 23, r, { width = 13, rise = 5.5, plank = 3.8, bays = 4, name = "RiverBridge", caps = C.gold, wood = SNOW3, wood2 = ROCK[3], post = ROCK[2] })
			end
		end
	end

	-- mirror lake: cracks of light under two slow halos
	local lk = model(m, "FrozenLake")
	local lx, lz = O.X + LAKE[1], O.Z + LAKE[2]
	for k = 0, 8 do part(lk, "Crack", 0.5, 0.2, r.f(8, 18), at(lx + r.f(-22, 22), -1.36 + k * 0.004, lz + r.f(-18, 18), r.i(0, 11) * 15), C.white, { deco = true, pat = "N", shadow = false }) end
	M.halo(lk, at(lx, 17, lz), 19, 20, C.gold, { tilt = 10, w = 1.6, d = 1.3, gaps = { [6] = true, [13] = true }, speed = 0.12 })
	M.halo(lk, at(lx, 17, lz), 13, 16, rgb(255, 240, 200), { tilt = -16, w = 0.9, d = 0.9, gaps = { [3] = true }, speed = -0.2 })
	N.crystal(lk, at(lx, 13, lz, 45), 3.4, 11, ICES[2], { deco = true, neon = true })
	P.put(lk, "SpireCrystalA", lx - 12, -1.4, lz - 8, 20, 1.7, { light = { rgb(110, 210, 255), 30, 1.4 } })
	P.put(lk, "SpireCrystalB", lx + 14, -1.4, lz + 6, 70, 1.6)

	-- the landmark: a sun in broken rings on its plateau; angels line the way to it and to the temple
	local te = model(m, "Temples")
	local W1 = rgb(226, 220, 240)
	local py = 6
	P.put(m, "SpireOrrery", O.X, py, O.Z, 180, 1.8, { streaming = "Persistent", light = { rgb(255, 222, 140), 60, 2 } })
	N.oct(te, "Dais", at(O.X, py + 0.3, O.Z), 40, 0.8, W1, { pat = "S", shadow = false })
	for _, q in { { 24, 92, 0 }, { -24, 92, 0 }, { -30, -106, 0 }, { 30, -106, 0 } } do P.put(te, "SpireAngel", O.X + q[1], y0(O.X + q[1], O.Z + q[2]), O.Z + q[2], 180 + q[1] * 0.6, 1.5) end
	for k = 0, 3 do P.put(te, "SpireArch", O.X + math.sin(math.rad(k * 90 + 45)) * 37, py, O.Z + math.cos(math.rad(k * 90 + 45)) * 37, k * 90 + 45, 1.1) end
	for _, s in { -1, 1 } do P.put(te, "SpireLamp", O.X + s * 12, 0, O.Z - 112, 180, 1.8, { light = { rgb(255, 222, 140), 24, 1.3 } }) end

	local taken = { { O.X, O.Z + 150, 46 }, { O.X, O.Z - 130, 74 }, { O.X, O.Z - 160, 60 }, { O.X + RUNE_AT[1], O.Z + RUNE_AT[2], 24 }, { lx, lz, 66 }, { O.X + 24, O.Z + 92, 22 }, { O.X - 24, O.Z + 92, 22 }, { O.X - 30, O.Z - 106, 20 }, { O.X + 30, O.Z - 106, 20 }, { O.X, O.Z, 94 }, { O.X + CAVE[1], O.Z + CAVE[2], 40 }, { O.X + 22, O.Z + 138, 20 } }
	local function keep(x, z, d) table.insert(taken, { O.X + x, O.Z + z, d }) end

	---------------------------------------------------------------- exploring
	local function ground(x, z) return assert(land.y(O.X + x, O.Z + z), `no ground at {x}, {z}`) end
	local function chest(x, z, yaw, y) X.chest(m, O.X + x, y or ground(x, z), O.Z + z, yaw) keep(x, z, 12) end
	local rock = { cap = SNOW3, rock = ROCK }
	local DAWN = rgb(255, 224, 150)
	-- west: a cave behind falling dawn
	local cave = X.hollow(m, B.face(O.X + CAVE[1] + 3, 0, O.Z + CAVE[2] - 5, O.X - 50, O.Z + 90), 14, 11, 11, r, { rock = ROCK, cap = SNOW3, fall = DAWN, glow = DAWN })
	X.fragment(m, "frost1", cave.X, 0, cave.Z)
	chest(CAVE[1] + 1, CAVE[2] + 1, 200, 15.1)
	-- east: terraces, then clouds as a stair to an island in the sky; from it, a glide to a second one over the trail
	local sky = 18
	for k, q in { { 104, 116 }, { 92, 104 }, { 84, 118 } } do
		local c = P.put(te, "SpireCloud", O.X + q[1], sky - 1 + k * 2, O.Z + q[2], k * 50, 1)
		sky = P.top(c, O.X + q[1], O.Z + q[2]) or sky + 5
	end
	X.drift(m, O.X + 70, sky + 5, O.Z + 128, 17, rock)
	X.vista(m, "vista_frost_clouds", O.X + 70, sky + 5, O.Z + 128, { stone = W1, lamp = "SpireLamp", glow = DAWN })
	X.fragment(m, "frost2", O.X + 32, X.drift(m, O.X + 32, 19, O.Z + 104, 10, rock), O.Z + 104)
	chest(HOLD[1] + 2, HOLD[2] + 2, 200)
	-- a fallen crystal and a rock as steps
	local step = P.put(te, "SpireRock", O.X - 40, ground(-40, 82), O.Z + 82, 20, 0.95)
	local ledge = X.drift(m, O.X - 49, (P.top(step, O.X - 40, O.Z + 82) or 5) + 5.6, O.Z + 86, 8, rock)
	X.fragment(m, "frost3", O.X - 49, ledge, O.Z + 86)
	keep(-40, 82, 12) keep(-49, 86, 10)
	X.fragment(m, "frost4", O.X, py + 5.4, O.Z + 10) -- under the broken sun
	X.fragment(m, "frost5", lx - 12, -1.4, lz - 17) -- on the ice, behind the great crystal
	X.fragment(m, "frost6", O.X - 34, ground(-34, -140), O.Z - 140) -- a shoulder of the great peak
	X.vista(m, "vista_frost_peak", O.X + 46, ground(46, -146), O.Z - 146, { stone = W1, lamp = "SpireLamp", glow = DAWN })
	chest(-30, 116, 200)
	chest(-132, 100, 120)
	chest(168, 78, 90)
	chest(28, -28, 200)
	chest(LAKE[1] + 10, LAKE[2] + 14, 0)
	chest(-64, -104, 200)
	chest(74, -150, 180)
	chest(-12, -174, 180, 0.36)
	chest(-66, -150, 160)
	local arch = X.drift(m, O.X + 30, py + 12, O.Z - 14, 9, rock)
	chest(30, -14, 200, arch)
	local course = {}
	for _, q in { { 54, 122 }, { 92, 134 }, { 124, 108 }, { 112, 84 }, { 74, 76 }, { 28, 76 }, { -26, 78 }, { -70, 76 }, { -112, 90 }, { -136, 112 }, { -104, 118 }, { -52, 110 } } do
		table.insert(course, { O.X + q[1], ground(q[1], q[2]), O.Z + q[2] })
		keep(q[1], q[2], 15)
	end
	X.trial(m, "frost", B.face(O.X + 22, 0, O.Z + 138, O.X, O.Z + 150), course)

	Common.plantsAlong(m, land, O, { WEST, EAST }, { "frostplumTree", "iceGeode", "frostplumTree" }, 5, 13, r, taken, function(x, z) return Common.dist(RIVER, x, z) > 18 and math.abs(z) < 134 end)
	Common.rune(m, "frost", at(O.X + RUNE_AT[1], 0, O.Z + RUNE_AT[2], 60), C.cyan)
	P.put(m, "SpireCrystalA", O.X + RUNE_AT[1] - 8, 0, O.Z + RUNE_AT[2] + 5, 30, 1.1)

	-- places for objects first: the dressing grows round them
	Common.areaSpots(m, land, O, 312, taken, function(x, z) return trail(x, z) > 4 and Common.dist(RIVER, x, z) > 16 end)
	local d = model(m, "Dressing")
	local function dry(x, z, y) return y >= 0 and trail(x, z) > 11 and Common.dist(SECRET, x, z) > 8 and not (z < -112 and math.abs(x) < 40) end
	for k, q in { { -13, 104 }, { 13, 78 }, { -13, 60 }, { 13, -62 }, { -118, 96 }, { 108, 98 }, { -130, -44 }, { 132, -34 } } do
		if y0(O.X + q[1], O.Z + q[2]) == 0 then P.put(d, "SpireLamp", O.X + q[1], 0, O.Z + q[2], 180, 1, { light = if k % 2 == 1 then { DAWN, 20, 1.2 } else nil }) end
	end
	local function clear(x, z, y) return dry(x, z, y) and not (math.abs(x) < 34 and z > 30) end -- the view of the orrery stays open
	local function put(name, n, gap, low, high, ok, lift) Common.scatter(land, O, 205, n, gap, r, ok or clear, function(x, y, z) P.put(d, name, x, y + (lift or 0), z, r.i(0, 11) * 30, r.f(low, high)) end, taken) end
	local function high(x, z, y) return y >= 6 and clear(x, z, y) end
	put("SpireCrystalA", 10, 20, 1.1, 2.6, high)
	put("SpireCrystalA", 7, 18, 0.8, 1.5)
	put("SpireCrystalB", 12, 13, 0.8, 1.8)
	put("SpireArch", 4, 30, 1, 1.4)
	put("SpireAngel", 3, 30, 1, 1.3, high)
	put("SpireRock", 11, 13, 0.8, 1.7)
	Common.scatter(land, O, 205, 9, 18, r, clear, function(x, y, z) N.tree(d, x, y, z, r, { h = r.f(18, 27), leaf = r.pick({ rgb(236, 184, 92), rgb(250, 208, 122), rgb(222, 160, 84) }), trunk = rgb(216, 208, 228), trunk2 = rgb(196, 188, 214), glow = ICES[2] }) end, taken)
	Common.scatter(land, O, 200, 9, 8, r, clear, function(x, y, z) part(d, "Drift", r.f(5, 9), r.f(0.8, 1.6), r.f(4, 7), at(x, y + 0.4, z, r.yaw()), SNOW3, { pat = "S", deco = true }) end, taken)
	Common.scatter(land, O, 200, 6, 8, r, clear, function(x, y, z) N.bush(d, x, y, z, r, { color = rgb(232, 190, 110), color2 = rgb(250, 216, 140), s = 4 }) end, taken)
	-- a sea of clouds round the land, and spires that rise out of it
	for k = 0, 11 do
		local a = math.rad(k * 30 + 12)
		local rad = 222 + (k * 37 % 40)
		P.put(d, "SpireCloud", O.X + math.sin(a) * rad, -20 + (k * 29 % 26), O.Z + math.cos(a) * rad, k * 50, 2.6 + k % 3 * 0.8, { ghost = true })
	end
	local far = { cap = SNOW2, rock = ROCK, deep = { rgb(118, 112, 162), rgb(100, 94, 146) } }
	for _, q in { { "SpireCrystalA", -160, -10, -300, 8, 20 }, { "SpireArch", 110, 24, -320, 7, -16 }, { "SpireAngel", 300, 0, -90, 6, 70 }, { "SpireCrystalA", -310, -20, 20, 9, 40 }, { "SpireArch", -290, 30, -150, 5, 60 }, { "SpireCrystalB", 290, 10, 110, 9, 0 } } do X.horizon(m, q[1], O.X + q[2], q[3], O.Z + q[4], q[5], q[6] + 180, r, far) end
	return land
end
