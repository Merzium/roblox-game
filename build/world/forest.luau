-- Whispering Ruins: a drowned kingdom under jade trees. Fallen colossus, pointed arches, floating monoliths, the sealed gate under the north cliff.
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
local O = Vector3.new(0, 0, -1100)

local GRASS, GRASS2, GRASS3, BANK = rgb(66, 138, 108), rgb(54, 120, 102), rgb(84, 158, 116), rgb(158, 150, 140)
local ROCK = { rgb(104, 122, 128), rgb(86, 104, 116), rgb(126, 142, 142) }
local WEST = Common.curve({ { 0, 118 }, { -62, 104 }, { -118, 60 }, { -138, -8 }, { -110, -72 }, { -52, -92 }, { 0, -86 } }, false, 2)
local EAST = Common.curve({ { 0, 118 }, { 66, 108 }, { 122, 66 }, { 140, 4 }, { 116, -62 }, { 60, -88 }, { 0, -86 } }, false, 2)
local SPINE = Common.curve({ { 0, 160 }, { 0, 118 }, { -8, 60 }, { 0, 0 }, { 6, -44 }, { 0, -86 }, { 0, -128 } }, false, 3)
local RIVER = Common.curve({ { -96, -170 }, { -88, -128 }, { -64, -52 }, { -40, 22 }, { 34, 40 }, { 88, 34 }, { 150, 74 }, { 226, 104 } }, false, 8)
local RUNE_AT = { -166, 112 } -- behind the west hill, reached by an unmarked gap in the rocks
local SECRET = { { -124, 50 }, { -160, 66 }, { -176, 100 }, RUNE_AT }

local function trail(x, z) return math.min(Common.dist(WEST, x, z), Common.dist(EAST, x, z), Common.dist(SPINE, x, z)) end

local function height(x, z)
	local d = math.sqrt(x * x + z * z)
	if d > 204 + B.noise(x, z, 46, 31) * 16 then return nil end
	local river = Common.dist(RIVER, x, z)
	local t = trail(x, z)
	if z > -136 and river < 9 then return -5 end
	if t < 10 or Common.dist(SECRET, x, z) < 9 then return 0 end
	if z > -136 and river < 16 and B.noise(x, z, 30, 40) > 0.1 then return -2 end
	if z < -122 then -- cave cliff, stepped, with the river notch on its west shoulder
		if math.abs(x) < 15 and z > -142 then return 0 end
		local n = B.noise(x, z, 26, 8) * 8
		if river < 9 and z < -136 then return 25 end
		if math.abs(x) < 46 + n and z < -140 then return 38 end
		if math.abs(x) < 92 + n and z < -132 then return 28 end
		if z < -128 + n * 0.4 then return 14 end
	end
	local rim = d - (166 + B.noise(x, z, 60, 5) * 14)
	if rim > 14 then return 16 elseif rim > 0 then return 8 end
	local hill = B.noise(x, z, 60, 13)
	if t > 17 and river > 22 then
		if hill > 0.52 then return 10 elseif hill > 0.28 then return 5 end
	end
	return 0
end

return function(map)
	local r = B.rng(101)
	local m = model(map, "Forest")
	local land = T.land(m, {
		center = O, half = 231, cell = 14, keep = function(x, z) return Common.dist(RIVER, x, z) < 16 end, seed = 17, height = height, coarse = 57, slope = 24, depth = 92, body = 14, chunk = 2.1, lip = rgb(48, 108, 92), rock = ROCK, deep = { rgb(72, 80, 104), rgb(60, 66, 92), rgb(84, 92, 114) },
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
				N.rock(water, q[1] + r.f(-7, 7), -5, q[2] + r.f(-7, 7), r, { s = r.f(5, 7), tones = ROCK, moss = GRASS3 })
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
		S.runePillar(cave, at(O.X + s * 20, 0, O.Z - 128), 19, { stone = ROCK[2], stoneD = ROCK[1], glow = C.cyan, light = s == 1 })
		N.crystals(cave, O.X + s * 31, y0(O.X + s * 31, O.Z - 122), O.Z - 122, r, { h = 12, colors = C.violet, glow = C.purple })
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

	-- central clearing: the head and hand of a colossus that sat down and never got up
	local cl = model(m, "Clearing")
	for k, q in { { 26, -20, 19, rgb(40, 110, 120) }, { -24, -14, 13, rgb(92, 70, 160) } } do
		N.mushroom(cl, O.X + q[1], y0(O.X + q[1], O.Z + q[2]), O.Z + q[2], r, { h = q[3], cap = q[4] })
	end
	local hd = at(O.X - 31, 0, O.Z - 36, -150)
	local mask = model(cl, "FallenHead")
	local tilt = hd * CFrame.new(0, 6, 0) * CFrame.Angles(math.rad(-15), 0, math.rad(15))
	mask.PrimaryPart = part(mask, "Head", 15, 15, 13, tilt, ROCK[3], { pat = "U" })
	part(mask, "Brow", 16.4, 3.2, 14, tilt * CFrame.new(0, 4.4, -0.6), ROCK[2], { pat = "U" })
	part(mask, "Nose", 3, 6, 2, tilt * CFrame.new(0, 0.4, -7.2), ROCK[2], DECO)
	part(mask, "Lips", 7, 1.3, 1.2, tilt * CFrame.new(0, -4.4, -6.8), ROCK[1], DECO)
	for _, s in { -1, 1 } do
		part(mask, "Eye", 3.6, 1.1, 0.7, tilt * CFrame.new(s * 4.2, 1.6, -6.5), rgb(150, 255, 214), { neon = true, deco = true })
		part(mask, "Tear", 0.8, 7, 0.6, tilt * CFrame.new(s * 4.2, -2.6, -6.6), rgb(150, 255, 214), { neon = true, deco = true, t = 0.35 })
	end
	part(mask, "Crack", 0.9, 8, 0.6, tilt * CFrame.new(5.6, 3.6, -6.8) * CFrame.Angles(0, 0, math.rad(30)), C.ink, DECO)
	part(mask, "Moss", 11, 1.4, 10, tilt * CFrame.new(-1.4, 7.8, 1), GRASS3, { deco = true, pat = "S" })
	N.oct(mask, "Mound", hd * CFrame.new(0, 0.5, 0), 21, 1.2, GRASS2, { pat = "S" })
	for k = 0, 3 do part(cl, "Finger", 2.6, 9 - math.abs(k - 1.4) * 1.6, 2.6, at(O.X + 22 + k * 3.4, 3.4, O.Z + 13, 0, -15, (k - 1.5) * -6), if k % 2 == 0 then ROCK[3] else ROCK[1], { pat = "S" }) end
	N.oct(cl, "Palm", at(O.X + 27, 0.8, O.Z + 14), 15, 1.8, ROCK[2], { pat = "U" })

	-- arches the trails still pass under, and stones that forgot to fall
	local ru = model(m, "Ruins")
	for _, q in { { 0, 92, 0, 15, 17, false }, { -130, 26, 78, 15, 16, true }, { 134, 34, -72, 15, 16, true }, { 3, -64, 0, 15, 16, false } } do
		M.arch(ru, at(O.X + q[1], 0, O.Z + q[2], q[3]), q[4], q[5], { stone = ROCK[3], stoneD = ROCK[2], glow = rgb(150, 255, 214), broken = q[6] })
	end
	for _, s in { -1, 1 } do M.colossus(ru, at(O.X + s * 30, y0(O.X + s * 30, O.Z - 108), O.Z - 108, 180 + s * 14), 24, { stone = ROCK[3], stoneD = ROCK[2], glow = rgb(150, 255, 214), broken = s < 0, light = s > 0 }) end

	-- gather nodes along both loops
	local taken = { { O.X, O.Z, 40 }, { O.X, O.Z + 150, 44 }, { O.X - 30, O.Z + 134, 26 }, { O.X, O.Z - 120, 60 }, { O.X + RUNE_AT[1], O.Z + RUNE_AT[2], 26 }, { O.X + 26, O.Z - 20, 20 }, { O.X - 24, O.Z - 14, 18 }, { O.X - 31, O.Z - 36, 26 }, { O.X + 27, O.Z + 14, 18 }, { O.X - 30, O.Z - 108, 18 }, { O.X + 30, O.Z - 108, 18 }, { O.X, O.Z + 92, 30 }, { O.X - 130, O.Z + 26, 32 }, { O.X + 134, O.Z + 34, 32 } }
	Common.plantsAlong(m, land, O, { WEST, EAST, SPINE }, { "berryBush", "glowcapPatch", "berryBush", "honeyTree", "berryBush", "glowcapPatch" }, 10, 12.5, r, taken, function(x, z)
		return Common.dist(RIVER, x, z) > 19 and math.abs(z) < 134
	end)

	-- hidden rune in a hollow behind the western rocks
	Common.rune(m, "forest", at(O.X + RUNE_AT[1], 0, O.Z + RUNE_AT[2], -120), rgb(120, 255, 130))
	for k = 0, 1 do N.crystals(m, O.X + RUNE_AT[1] - 8 + k * 8, 0, O.Z + RUNE_AT[2] + 9 - k * 2, r, { h = 5, colors = { rgb(120, 240, 130), rgb(170, 255, 170) }, n = 3 }) end

	-- lamps, crystals, woods
	local d = model(m, "Dressing")
	for k, q in { { -14, 100 }, { 14, 74 }, { -14, 20 }, { 16, -70 }, { -104, 84 }, { 112, 90 }, { -128, -40 }, { 126, -34 } } do
		if land.y(O.X + q[1], O.Z + q[2]) == 0 then S.lantern(d, at(O.X + q[1], 0, O.Z + q[2]), { h = 9, light = k % 2 == 1, glow = rgb(120, 255, 200), stone = ROCK[2] }) end
	end
	local function dry(x, z, y) return y >= 0 and trail(x, z) > 11 end
	Common.scatter(land, O, 200, 6, 26, r, dry, function(x, y, z, k) N.mushroom(d, x, y, z, r, { h = r.f(9, 22), cap = ({ rgb(40, 110, 120), rgb(92, 70, 160), rgb(180, 66, 96), rgb(54, 84, 150) })[k % 4 + 1] }) end, taken)
	Common.scatter(land, O, 200, 4, 22, r, dry, function(x, y, z, k) N.crystals(d, x, y, z, r, { h = r.f(8, 17), colors = if k % 3 == 0 then C.crystal else C.violet, glow = if k <= 3 then C.purple else nil }) end, taken)
	Common.scatter(land, O, 200, 7, 24, r, dry, function(x, y, z, k) M.monolith(d, at(x, y, z, r.yaw()), r.f(14, 24), { stone = ROCK[2], stoneD = ROCK[1], glow = rgb(120, 255, 200), lean = r.pick({ -15, 0, 15 }) }) end, taken)
	Common.scatter(land, O, 200, 8, 13, r, dry, function(x, y, z) S.column(d, at(x, y, z, r.yaw()), r.f(9, 15), 3, ROCK[3], ROCK[2], r.pick({ 0.3, 0.6, 1 })) end, taken)
	Common.scatter(land, O, 205, 12, 18, r, function(x, z, y) return dry(x, z, y) and (y > 0 or trail(x, z) > 15) end, function(x, y, z) N.pine(d, x, y, z, r, { h = r.f(26, 46), tiers = r.i(2, 3) }) end, taken)
	Common.scatter(land, O, 205, 13, 18, r, dry, function(x, y, z) N.tree(d, x, y, z, r, { h = r.f(20, 28), leaf = r.pick({ rgb(62, 170, 128), rgb(90, 190, 140), rgb(46, 144, 124) }), glow = rgb(150, 255, 214) }) end, taken)
	Common.scatter(land, O, 200, 9, 10, r, function(x, z, y) return y ~= -5 and trail(x, z) > 11 end, function(x, y, z) N.rock(d, x, y, z, r, { tones = ROCK, moss = GRASS3, s = r.f(4, 9) }) end, taken)
	Common.scatter(land, O, 200, 12, 8, r, dry, function(x, y, z, k) N.bush(d, x, y, z, r, { color = r.pick({ rgb(48, 122, 104), rgb(66, 146, 116) }), flower = k % 3 == 0 and C.violet[3] or nil }) end, taken)
	Common.scatter(land, O, 200, 7, 5, r, dry, function(x, y, z) N.tuft(d, x, y, z, r, rgb(110, 200, 150)) end, taken)
	Common.scatter(land, O, 200, 5, 5, r, dry, function(x, y, z) N.bloom(d, x, y, z, r) end, taken)

	-- events stay in the first area, which is open to everyone
	Common.scatter(land, O, 150, 26, 9, B.rng(111), function(x, z, y) return y == 0 and z > 70 and z < 140 and Common.dist(RIVER, x, z) > 15 end, function(x, y, z) Common.eventSpot(m, "forest", x, y + 3, z) end, table.clone(taken))
	Common.areaSpots(m, land, O, 112, taken, function(x, z) return trail(x, z) > 4 and Common.dist(RIVER, x, z) > 18 end)
	return land
end
