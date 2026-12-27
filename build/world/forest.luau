-- Whispering Ruins: a drowned kingdom under jade trees. A giant stone head sleeps by its lake, a watchtower stands in the east, a cave hides behind
-- falling light in the west, and the sealed gate waits under the north cliff.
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
local O = Vector3.new(0, 0, -1100)

local GRASS, GRASS2, GRASS3, BANK = rgb(66, 138, 108), rgb(54, 120, 102), rgb(84, 158, 116), rgb(158, 150, 140)
local ROCK = { rgb(104, 122, 128), rgb(86, 104, 116), rgb(126, 142, 142) }
local WEST = Common.curve({ { 0, 118 }, { -62, 104 }, { -118, 60 }, { -138, -8 }, { -110, -72 }, { -52, -92 }, { 0, -86 } }, false, 2)
local EAST = Common.curve({ { 0, 118 }, { 66, 108 }, { 122, 66 }, { 140, 4 }, { 116, -62 }, { 60, -88 }, { 0, -86 } }, false, 2)
local SPINE = Common.curve({ { 0, 160 }, { 0, 118 }, { -3, 62 }, { -6, 14 }, { -33, -14 }, { -24, -56 }, { 0, -86 }, { 0, -128 } }, false, 3)
local RIVER = Common.curve({ { -96, -170 }, { -88, -128 }, { -64, -52 }, { -40, 22 }, { 34, 40 }, { 88, 34 }, { 150, 74 }, { 226, 104 } }, false, 8)
local RUNE_AT = { -166, 112 } -- behind the west hill, reached by an unmarked gap in the rocks
local HEAD, TOWER, CAVE = { 16, -36 }, { 114, 118 }, { -62, 140 }
local JADE = rgb(79, 224, 180)
local SECRET = { { -124, 50 }, { -160, 66 }, { -176, 100 }, RUNE_AT }

local function around(p, x, z) return math.sqrt((x - p[1]) ^ 2 + (z - p[2]) ^ 2) end
local function lake(x, z) return ((x - 14) / 46) ^ 2 + ((z - 27) / 19) ^ 2 < 1 end
local function trail(x, z) return math.min(Common.dist(WEST, x, z), Common.dist(EAST, x, z), Common.dist(SPINE, x, z)) end

local function height(x, z)
	local d = math.sqrt(x * x + z * z)
	if d > 204 + B.noise(x, z, 46, 31) * 16 then return nil end
	local river = Common.dist(RIVER, x, z)
	local t = trail(x, z)
	if z > -136 and (river < 9 or lake(x, z)) then return -5 end
	if t < 10 or Common.dist(SECRET, x, z) < 9 or around(CAVE, x, z) < 17 then return 0 end
	if around(HEAD, x, z) < 42 then return 6 end -- the head rests on a hill of its own
	if z > -136 and river < 16 and B.noise(x, z, 30, 40) > 0.1 then return -2 end
	local keep = ((x - TOWER[1]) / 38) ^ 2 + ((z - TOWER[2]) / 30) ^ 2 -- the hill of the watchtower
	if keep < 0.36 then return 12 elseif keep < 1 then return 6 end
	if z < -122 then -- cave cliff, stepped, with the river notch on its west shoulder
		if math.abs(x) < 15 and z > -142 then return 0 end
		local n = B.noise(x, z, 26, 8) * 8
		if river < 9 and z < -136 then return 25 end
		if math.abs(x) < 46 + n and z < -140 then return 36 end
		if math.abs(x) < 92 + n and z < -132 then return 24 end
		if z < -128 + n * 0.4 then return 12 end
	end
	local rim = d - (166 + B.noise(x, z, 60, 5) * 14)
	if rim > 14 then return 12 elseif rim > 0 then return 6 end
	local hill = B.noise(x, z, 60, 13)
	if t > 17 and river > 22 then
		if hill > 0.5 then return 12 elseif hill > 0.24 then return 6 end
	end
	return 0
end

return function(map)
	local r = B.rng(101)
	local m = model(map, "Forest")
	local land = T.land(m, {
		center = O, half = 231, cell = 14, keep = function(x, z) return Common.dist(RIVER, x, z) < 16 or lake(x, z) end, seed = 17, height = height, coarse = 57, slope = 24, depth = 92, body = 14, chunk = 2.1, lip = rgb(48, 108, 92), rock = ROCK, deep = { rgb(72, 80, 104), rgb(60, 66, 92), rgb(84, 92, 114) },
		cap = function(x, z, h)
			if h <= -5 then return rgb(54, 88, 108) elseif h == -2 then return BANK end
			local n = B.noise(x, z, 40, 7)
			return if n > 0.45 then GRASS3 elseif n < -0.6 then GRASS2 else GRASS
		end,
		noEdge = function(x, z, hi) return hi == 0 and trail(x, z) < 7 or (math.abs(x) < 20 and z < -120 and z > -148) end,
	})
	local function y0(x, z) return land.y(x, z) or 0 end
	-- dry trails; the river is crossed by bridges
	local trails = model(m, "Trails")
	local popt = { colors = { rgb(184, 188, 170), rgb(166, 172, 158), rgb(150, 158, 150) }, seg = 13, edge = ROCK }
	local function flat() return 0 end
	for name, line in { West = WEST, East = EAST, Spine = SPINE } do T.path(trails, name, Common.shift(line, O), 11.5, flat, r, popt) end

	-- water
	local water = model(m, "River")
	land.fill(water, -5, "Water", -2.4, 2.2, rgb(48, 160, 164), { deco = true, pat = "N", t = 0.25, shadow = false })
	local mouth
	for k, q in Common.shift(RIVER, O) do
		if land.y(q[1], q[2]) == -5 then
			mouth = q
			if k % 2 == 0 then
				part(water, "Ripple", r.f(0.6, 1.1), 0.2, r.f(5, 10), at(q[1] + r.f(-5, 5), -2.36, q[2] + r.f(-5, 5), r.i(1, 8) * 15), rgb(150, 236, 220), { deco = true, pat = "N", t = 0.1, shadow = false })
			elseif k % 4 == 1 then
				P.put(water, "RuinRock", q[1] + r.f(-6, 6), -5, q[2] + r.f(-6, 6), r.i(0, 7) * 45, r.f(0.9, 1.3))
			end
			if k % 5 == 0 then
				local lx, lz = q[1] + r.f(-6, 6), q[2] + r.f(-6, 6)
				part(water, "LilyPad", 3.4, 0.24, 2.8, at(lx, -2.24, lz, r.yaw()), rgb(60, 140, 108), { deco = true, pat = "S" })
				N.flower(water, at(lx, -2.12, lz), C.pink[1], 0.9)
			end
		end
	end
	N.waterfall(m, at(O.X - 92, 25.4, O.Z - 131.6, 180), 16, 28, r, { streaks = 6 })
	local ex = mouth[1]
	while land.y(ex, mouth[2]) do ex += 1 end
	N.waterfall(m, at(ex + 1.4, -2.3, mouth[2], -90), 20, 60, r, { streaks = 6, foam = false })

	-- arched bridges where trails meet the river
	local function crossing(line)
		local best, mx, mz, a, b = 99, 0, 0, nil, nil
		for k = 1, #line - 1 do
			local p, n = line[k], line[k + 1]
			for u = 0, 9 do
				local x, z = p[1] + (n[1] - p[1]) * u / 10, p[2] + (n[2] - p[2]) * u / 10
				local d = Common.dist(RIVER, x, z)
				if d < best then best, mx, mz, a, b = d, x, z, p, n end
			end
		end
		if best < 6 then
			local dir = Vector3.new(b[1] - a[1], 0, b[2] - a[2]).Unit
			local c = O + Vector3.new(mx, 0.35, mz)
			S.bridge(m, c - dir * 23, c + dir * 23, r, { width = 13, rise = 5.5, plank = 3.8, bays = 4, name = "RiverBridge", wood = ROCK[3], wood2 = ROCK[2], post = ROCK[1], caps = C.gold })
		end
	end
	crossing(WEST)
	crossing(EAST)
	crossing(SPINE)

	-- the glowing cave gate
	local cave = model(m, "CaveGate")
	S.portal(cave, at(O.X, 0, O.Z - 143.4, 180), { to = "secret", style = "void", r = 6.4, color = rgb(92, 60, 220), color2 = rgb(214, 246, 255), signKey = "sign_cave", stone = ROCK[3], stoneD = ROCK[2], signColor = C.ink })
	for _, s in { -1, 1 } do
		P.put(cave, "RuinPillar", O.X + s * 20, 0, O.Z - 127, 180, 1.6, { light = { C.cyan, 22, 1.2 } })
	end
	for k, c in { rgb(92, 240, 170), rgb(255, 120, 40), C.cyan } do -- three rune sockets: one per world
		local cf = at(O.X + (k - 2) * 9, 0, O.Z - 116, 180)
		part(cave, "Socket", 3.6, 3, 2.4, cf * CFrame.new(0, 1.5, 0), ROCK[2], { pat = "U" })
		part(cave, "SocketTop", 4.2, 0.7, 3, cf * CFrame.new(0, 3.3, 0), ROCK[3], DECO)
		part(cave, "SocketRune", 1.4, 1.4, 0.4, cf * CFrame.new(0, 1.7, -1.2) * CFrame.Angles(0, 0, math.rad(45)), c, { neon = true, deco = true })
	end
	S.sign(cave, at(O.X + 14, 3.4, O.Z - 104, 180 + 15), 9, 2.2, "sign_runes_hint", { color = C.ink, frame = C.gold })
	part(cave, "HintPost", 0.9, 3.4, 0.9, at(O.X + 14, 1.7, O.Z - 104.6, 15), C.woodD, { pat = "W" })

	-- return portal: arrivals land 14 studs in front of it, looking at the clearing
	S.portal(m, at(O.X, 0, O.Z + 158, 0), { to = "lobby", r = 5.6, color = C.purple, color2 = C.cream, signKey = "sign_to_lobby", stone = ROCK[3], stoneD = ROCK[2] })
	S.sign(m, at(O.X - 24, 7, O.Z + 122, 180 + 30), 15, 3.4, "sign_biome_forest", { color = C.ink, frame = C.gold })
	for _, s in { -1, 1 } do part(m, "SignPost", 1.2, 9, 1.2, at(O.X - 24.4, 4.5, O.Z + 122.7, 30) * CFrame.new(s * 6, 0, 0), C.woodD, { pat = "W" }) end

	-- the landmark: a stone head asleep by its lake, facing whoever arrives. Floating rocks climb round it.
	local head = P.put(m, "RuinHead", O.X + HEAD[1], 6, O.Z + HEAD[2], 180, 2.8, { streaming = "Persistent", light = { JADE, 46, 1.6 } })
	local crown = assert(P.top(head, O.X + HEAD[1], O.Z + HEAD[2]), "the head has no top")
	local rock = { cap = GRASS3, rock = ROCK }
	for k = 1, 6 do
		local a = math.rad(-150 + k * 38)
		X.drift(m, O.X + HEAD[1] + math.sin(a) * 35, 6 + (crown - 6) * k / 7, O.Z + HEAD[2] + math.cos(a) * 35, 9, rock)
	end
	X.fragment(m, "forest4", O.X + HEAD[1], crown, O.Z + HEAD[2])

	-- arches the trails still pass under
	local ru = model(m, "Ruins")
	for _, s in { -1, 1 } do P.put(ru, if s < 0 then "RuinPillar" else "RuinPillarBroken", O.X + s * 13, 0, O.Z + 98, 180, 1.8) end -- low on purpose: the head shows between them
	for _, q in { { -130, 26, 78, 1.35 }, { 134, 34, -72, 1.35 }, { -4, -66, 20, 1.35 } } do P.put(ru, "RuinArch", O.X + q[1], 0, O.Z + q[2], q[3], q[4]) end
	for k = -2, 2 do if k ~= 0 then P.put(ru, if k % 2 == 0 then "RuinPillarBroken" else "RuinPillar", O.X + k * 13, y0(O.X + k * 13, O.Z - 104), O.Z - 104, 180, 1.2) end end

	-- gather nodes along both loops
	local taken = { { O.X, O.Z + 150, 44 }, { O.X - 30, O.Z + 134, 26 }, { O.X, O.Z - 120, 60 }, { O.X + RUNE_AT[1], O.Z + RUNE_AT[2], 26 }, { O.X + HEAD[1], O.Z + HEAD[2], 92 }, { O.X, O.Z + 96, 30 }, { O.X - 130, O.Z + 26, 32 }, { O.X + 134, O.Z + 34, 32 }, { O.X + TOWER[1], O.Z + TOWER[2], 36 }, { O.X + CAVE[1], O.Z + CAVE[2], 40 }, { O.X + 24, O.Z + 134, 22 } }
	for k = -2, 2 do table.insert(taken, { O.X + k * 13, O.Z - 104, 12 }) end
	local function keep(x, z, d) table.insert(taken, { O.X + x, O.Z + z, d }) end

	---------------------------------------------------------------- exploring
	local function ground(x, z) return assert(land.y(O.X + x, O.Z + z), `no ground at {x}, {z}`) end
	local function chest(x, z, yaw, y) X.chest(m, O.X + x, y or ground(x, z), O.Z + z, yaw) keep(x, z, 12) end
	-- west: a cave behind a fall of light; its roof is a balcony
	local cave1 = X.hollow(m, B.face(O.X + CAVE[1], 0, O.Z + CAVE[2] - 5, O.X - 20, O.Z + 84), 14, 11, 11, r, { rock = ROCK, cap = GRASS3, fall = rgb(120, 240, 206), glow = JADE })
	X.fragment(m, "forest1", cave1.X, 0, cave1.Z)
	chest(CAVE[1] - 4, CAVE[2] + 1, 200, 15.1)
	-- east: a watchtower to climb, and a rock that only a glide or a dash reaches from its top
	local ty = ground(TOWER[1], TOWER[2])
	ty += X.tower(m, at(O.X + TOWER[1], ty, O.Z + TOWER[2], 0), 11, 3, { stone = ROCK[3], stoneD = ROCK[2], glow = JADE })
	X.vista(m, "vista_forest_tower", O.X + TOWER[1], ty, O.Z + TOWER[2], { stone = ROCK[2], lamp = "UmbralLantern", glow = JADE })
	X.fragment(m, "forest2", O.X + 82, X.drift(m, O.X + 82, 15, O.Z + 142, 11, rock), O.Z + 142)
	chest(138, 118, 90)
	-- broken pillars as steps: the first secret most people find
	for k, q in { { -38, 88, "RuinPillarBroken", 0.95 }, { -46, 92, "RuinPillar", 0.9 } } do
		local p = P.put(ru, q[3], O.X + q[1], ground(q[1], q[2]), O.Z + q[2], 180, q[4])
		if k == 2 then X.fragment(m, "forest3", O.X + q[1], P.top(p, O.X + q[1], O.Z + q[2]) or 11, O.Z + q[2]) end
		keep(q[1], q[2], 9)
	end
	X.fragment(m, "forest5", O.X - 1, -5, O.Z + 25) -- under the bridge of the lake
	X.fragment(m, "forest6", O.X + 6, ground(6, -164), O.Z - 164) -- on top of the sealed gate
	X.vista(m, "vista_forest_falls", O.X - 34, ground(-34, -156), O.Z - 156, { stone = ROCK[2], lamp = "UmbralLantern", glow = JADE })
	-- mushrooms as steps to a chest on the biggest cap
	for k, q in { { -86, 118, 1 }, { -96, 124, 2 } } do
		local p = P.put(ru, "RuinMushroom", O.X + q[1], ground(q[1], q[2]), O.Z + q[2], k * 40, q[3])
		if k == 2 then chest(q[1], q[2], 220, P.top(p, O.X + q[1], O.Z + q[2]) or 12) end
		keep(q[1], q[2], 13)
	end
	chest(-26, 112, 200)
	chest(56, 136, 150)
	local isle = P.put(m, "RuinRock", O.X + 40, -5, O.Z + 28, 30, 2.1)
	chest(40, 28, 180, P.top(isle, O.X + 40, O.Z + 28))
	chest(22, -84, 0)
	chest(-104, 0, 90)
	chest(-70, -152, 180)
	chest(52, -112, 200)
	chest(24, -156, 180)
	X.drifts(m, { { O.X - 118, 11, O.Z + 118, 9 }, { O.X - 128, 20, O.Z + 128, 11 } }, rock) -- a double jump each
	chest(-128, 128, 140, 20)
	local course = {}
	for _, q in { { 58, 109 }, { 106, 88 }, { 142, 104 }, { 106, 134 }, { 64, 148 }, { 16, 114 }, { -32, 104 }, { -80, 98 }, { -126, 84 }, { -106, 106 }, { -70, 114 }, { -30, 134 } } do
		table.insert(course, { O.X + q[1], ground(q[1], q[2]), O.Z + q[2] })
		keep(q[1], q[2], 15)
	end
	X.trial(m, "forest", B.face(O.X + 24, 0, O.Z + 134, O.X, O.Z + 150), course)

	-- gather nodes along both loops
	Common.plantsAlong(m, land, O, { WEST, EAST, SPINE }, { "berryBush", "glowcapPatch", "berryBush", "honeyTree", "berryBush", "glowcapPatch" }, 6, 12.5, r, taken, function(x, z)
		return Common.dist(RIVER, x, z) > 19 and math.abs(z) < 134
	end)

	-- hidden rune in a hollow behind the western rocks
	Common.rune(m, "forest", at(O.X + RUNE_AT[1], 0, O.Z + RUNE_AT[2], -120), rgb(120, 255, 130))
	for k = 0, 1 do N.crystals(m, O.X + RUNE_AT[1] - 8 + k * 8, 0, O.Z + RUNE_AT[2] + 9 - k * 2, r, { h = 5, colors = { rgb(120, 240, 130), rgb(170, 255, 170) }, n = 3 }) end

	-- lamps on the trails; woods, stones and mushrooms in groves with clearings between them
	-- places for objects first: the dressing grows round them
	Common.scatter(land, O, 150, 26, 9, B.rng(111), function(x, z, y) return y == 0 and z > 70 and z < 140 and Common.dist(RIVER, x, z) > 15 end, function(x, y, z) Common.eventSpot(m, "forest", x, y + 3, z) end, table.clone(taken))
	Common.areaSpots(m, land, O, 112, taken, function(x, z) return trail(x, z) > 4 and Common.dist(RIVER, x, z) > 18 end)
	local d = model(m, "Dressing")
	for k, q in { { -14, 104 }, { 13, 76 }, { -20, 6 }, { 14, -70 }, { -104, 84 }, { 112, 86 }, { -128, -40 }, { 126, -34 } } do
		if land.y(O.X + q[1], O.Z + q[2]) == 0 then P.put(d, "UmbralLantern", O.X + q[1], 0, O.Z + q[2], r.i(0, 7) * 45, 1, { light = if k % 2 == 1 then { JADE, 20, 1.2 } else nil }) end
	end
	local function dry(x, z, y) return y >= 0 and trail(x, z) > 12 and not (math.abs(x) < 30 and z > -40) end -- the view of the head stays open
	local function grove(x, z, y) return dry(x, z, y) and B.noise(x, z, 46, 21) > -0.05 end
	local function put(name, n, gap, low, high, ok) Common.scatter(land, O, 205, n, gap, r, ok or grove, function(x, y, z) P.put(d, name, x, y, z, r.i(0, 11) * 30, r.f(low, high)) end, taken) end
	put("RuinTreeA", 18, 19, 1.2, 2.1)
	put("RuinTreeB", 13, 16, 1, 1.8)
	put("RuinRoots", 5, 18, 0.9, 1.3)
	put("RuinMushroom", 9, 13, 0.9, 2.4)
	put("RuinPillar", 5, 14, 0.9, 1.3, dry)
	put("RuinPillarBroken", 6, 12, 0.9, 1.4, dry)
	put("RuinRock", 11, 11, 0.8, 1.7, dry)
	Common.scatter(land, O, 200, 4, 30, r, dry, function(x, y, z) M.monolith(d, at(x, y, z, r.yaw()), r.f(16, 24), { stone = ROCK[2], stoneD = ROCK[1], glow = rgb(120, 255, 200), lean = r.pick({ -15, 0, 15 }) }) end, taken)
	Common.scatter(land, O, 200, 9, 8, r, grove, function(x, y, z, k) N.bush(d, x, y, z, r, { color = r.pick({ rgb(48, 122, 104), rgb(66, 146, 116) }), flower = k % 3 == 0 and C.violet[3] or nil }) end, taken)
	Common.scatter(land, O, 200, 9, 5, r, dry, function(x, y, z) N.tuft(d, x, y, z, r, rgb(110, 200, 150)) end, taken)
	Common.scatter(land, O, 200, 6, 5, r, dry, function(x, y, z) N.bloom(d, x, y, z, r) end, taken)
	-- beyond the edge: trees and arches the size of mountains, half lost in the mist
	local far = { cap = GRASS2, rock = ROCK, deep = { rgb(72, 80, 104), rgb(60, 66, 92) } }
	for _, q in { { "RuinTreeA", -150, -34, -300, 6, 20 }, { "RuinArch", 96, -20, -310, 7, -14 }, { "RuinTreeB", 300, -26, -120, 6, 60 }, { "RuinHead", -310, -30, -60, 4.4, -80 }, { "RuinTreeA", 280, -40, 130, 5, 10 } } do X.horizon(m, q[1], O.X + q[2], q[3], O.Z + q[4], q[5], q[6] + 180, r, far) end

	-- events stay in the first area, which is open to everyone
	return land
end
