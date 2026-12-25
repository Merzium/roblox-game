-- Crystal Peaks: frozen lake, cold river with arched bridge, walk-in ice grotto under the great peak, snowy pines and ice spires.
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local T = require("../lib/terrain")
local Common = require("./common")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local DECO = { deco = true, pat = "U" }
local O = Vector3.new(-1100, 0, 0)

local SNOW, SNOW2, SNOW3 = rgb(240, 247, 255), rgb(222, 234, 252), rgb(250, 252, 255)
local ROCK = { rgb(124, 142, 190), rgb(106, 124, 174), rgb(144, 162, 208) }
local ICE, ICE2, SEA = rgb(150, 222, 255), rgb(190, 238, 255), rgb(46, 132, 206)
local ICES = { rgb(126, 220, 255), rgb(176, 238, 255), rgb(92, 190, 250) }
local WEST = Common.curve({ { 0, 118 }, { -64, 112 }, { -122, 70 }, { -142, 0 }, { -114, -66 }, { -56, -92 }, { 0, -92 } }, false, 2)
local EAST = Common.curve({ { 0, 118 }, { 70, 106 }, { 124, 64 }, { 140, -2 }, { 114, -66 }, { 58, -94 }, { 0, -92 } }, false, 2)
local SPINE = Common.curve({ { 0, 160 }, { 0, 118 }, { -6, 60 }, { 0, 0 }, { 8, -44 }, { 0, -92 }, { 0, -170 } }, false, 3)
local RIVER = Common.curve({ { 196, -120 }, { 150, -92 }, { 92, -34 }, { 60, 30 }, { 58, 84 }, { 74, 150 }, { 82, 230 } }, false, 6)
local LAKE = { -66, 12 }
local RUNE_AT = { 170, 104 }
local SECRET = { { 126, 58 }, { 158, 70 }, RUNE_AT }

local function trail(x, z) return math.min(Common.dist(WEST, x, z), Common.dist(EAST, x, z), Common.dist(SPINE, x, z)) end

local function height(x, z)
	local d = math.sqrt(x * x + z * z)
	if d > 204 + B.noise(x, z, 60, 61) * 14 then return nil end
	local river = Common.dist(RIVER, x, z)
	if river < 9 then return -5 end
	if trail(x, z) < 10 or Common.dist(SECRET, x, z) < 9 then return 0 end
	if math.sqrt((x - LAKE[1]) ^ 2 + ((z - LAKE[2]) * 1.15) ^ 2) < 42 + B.noise(x, z, 26, 14) * 9 then return -1.4 end
	if z < -118 and math.abs(x) < 112 then -- the great peak, hollow in the middle
		if math.abs(x) < 24 and z > -182 then return 0 end
		local e = math.abs(x) + B.noise(x, z, 30, 19) * 14 + math.max(0, -150 - z) * 0.2
		if z < -126 then return if e < 44 then 48 elseif e < 74 then 34 else 20 end
		return if math.abs(x) < 36 then 0 else 9
	end
	local rim = d - (164 + B.noise(x, z, 60, 33) * 14)
	if rim > 14 then return 20 elseif rim > 0 then return 10 end
	local hill = B.noise(x, z, 56, 52)
	if trail(x, z) > 18 and river > 20 then
		if hill > 0.55 then return 12 elseif hill > 0.28 then return 5 end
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
	N.pyramid(g, "Peak", at(ox - 24, 52, oz - 172, 30), 24, 24, SNOW2, { pat = "S" })
	N.pyramid(g, "Peak", at(ox + 26, 52, oz - 166, 45), 22, 20, SNOW2, { pat = "S" })
	-- mouth: stacked ice arch
	for _, s in { -1, 1 } do
		part(g, "MouthPier", 9, 22, 9, at(ox + s * 22, 11, oz - 131, s * 15), ROCK[2], { pat = "R" })
		part(g, "MouthIce", 5, 24, 5, at(ox + s * 16.4, 12, oz - 128.6, s * 30), ICES[1], { pat = "N" })
		part(g, "MouthIce", 5, 12, 5, at(ox + s * 13.4, 23, oz - 129, 0, 0, s * 45), ICES[2], { deco = true, pat = "N" })
		part(g, "MouthDrift", 14, 3, 9, at(ox + s * 27, 1.5, oz - 125, s * 15), SNOW3, { pat = "S" })
		N.crystals(g, ox + s * 27, 0, oz - 117, r, { h = 12, colors = ICES, base = ROCK[1], n = 4 })
	end
	part(g, "MouthBeam", 26, 6, 7, at(ox, 28.4, oz - 129.4), ICES[1], { deco = true, pat = "N" })
	part(g, "MouthSnow", 44, 4, 13, at(ox, 32.6, oz - 131), SNOW, { pat = "S" })
	for k = -4, 4 do
		local h = 3 + (k * 7 % 4) * 1.5
		N.pyramid(g, "Icicle", at(ox + k * 3.1, 25.6, oz - 128.6 + (k % 2) * 1.2, 45) * CFrame.Angles(math.rad(180), 0, 0), 2, h, ICES[k % 3 + 1], { deco = true, pat = "N" })
	end
	S.sign(g, at(ox, 33.4, oz - 123.8, 180), 20, 3.4, "sign_icecave", { frame = ROCK[2], color = rgb(58, 112, 180) })
	-- inside: glowing heart crystal and side clusters
	part(g, "Floor", 46, 0.5, 48, at(ox, 0.1, oz - 158), rgb(168, 220, 246), { pat = "S" })
	part(g, "BackGlow", 34, 20, 0.8, at(ox, 11, oz - 181), rgb(70, 170, 240), { neon = true, deco = true })
	for k = -2, 2 do N.crystal(g, at(ox + k * 7, 0, oz - 178 + math.abs(k), 45), 4.2, 20 - math.abs(k) * 4, ICES[(k + 2) % 3 + 1], { pat = "N", deco = k ~= 0 }) end
	local heart = part(g, "Heart", 3, 3, 3, at(ox, 5, oz - 170, 45), rgb(200, 250, 255), { neon = true, deco = true, anim = { "Bob", 0.7, 0.8 } })
	B.light(heart, rgb(110, 216, 255), 46, 2.2)
	N.oct(g, "HeartStand", at(ox, 1.1, oz - 170), 6, 1.6, ROCK[2], { pat = "U" })
	for _, s in { -1, 1 } do for k = 0, 2 do N.crystals(g, ox + s * 19.5, 0, oz - 144 - k * 13, r, { h = 7 + k * 2, colors = ICES, base = ROCK[1], n = 3 }) end end
end

return function(map)
	local r = B.rng(303)
	local m = model(map, "Frost")
	local land = T.land(m, {
		center = O, half = 224, cell = 14, keep = function(x, z) return Common.dist(RIVER, x, z) < 16 end, seed = 29, height = height, coarse = 57, slope = 24, depth = 92, body = 14, chunk = 2, lip = function(h) return if h < 0 then ICE2 else SNOW3 end, rock = ROCK, deep = { rgb(104, 118, 168), rgb(88, 100, 150), rgb(120, 134, 184) }, dirt = { rgb(150, 164, 206), rgb(132, 146, 192) }, capThick = 3,
		cap = function(x, z, h)
			if h == -5 then return rgb(74, 112, 168) elseif h < 0 then return if B.noise(x, z, 24, 3) > 0.1 then ICE2 else ICE end
			return if B.noise(x, z, 46, 12) > 0.35 then SNOW2 else SNOW
		end,
		noEdge = function(x, z, hi) return hi == 0 and trail(x, z) < 7 or (z < -116 and math.abs(x) < 34) end,
	})
	local function y0(x, z) return land.y(x, z) or 0 end
	local trails = model(m, "Trails")
	for name, line in { West = WEST, East = EAST, Spine = SPINE } do
		T.path(trails, name, Common.shift(line, O), 11.5, function() return 0 end, r, { colors = { rgb(196, 210, 238), rgb(182, 198, 232) }, seg = 14, edge = ROCK })
	end
	grotto(m, r)
	Common.home(m, O.X, 0, O.Z + 158, "sign_biome_frost", { stone = rgb(206, 224, 248), stoneD = ROCK[2], board = rgb(70, 120, 180) })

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
				S.bridge(m, c - dir * 23, c + dir * 23, r, { width = 13, rise = 5.5, plank = 3.8, bays = 4, name = "RiverBridge", caps = SNOW3 })
			end
		end
	end

	-- frozen lake: cracks, a hole with a fishing stool, a ring of spires
	local lk = model(m, "FrozenLake")
	local lx, lz = O.X + LAKE[1], O.Z + LAKE[2]
	for k = 0, 8 do part(lk, "Crack", 0.5, 0.2, r.f(8, 18), at(lx + r.f(-22, 22), -1.36 + k * 0.004, lz + r.f(-18, 18), r.i(0, 11) * 15), C.white, { deco = true, pat = "N", shadow = false }) end
	part(lk, "Hole", 6, 0.24, 6, at(lx + 10, -1.34, lz + 8, 15), SEA, { deco = true, pat = "N" })
	for k = 0, 3 do part(lk, "HoleRim", 7.4, 0.6, 1, at(lx + 10, -1.2 + (k % 2) * 0.02, lz + 8, 15 + k * 90) * CFrame.new(0, 0, -3.4), SNOW3, DECO) end
	part(lk, "Stool", 2, 1.6, 2, at(lx + 15.6, -0.6, lz + 10, 30), C.wood, { pat = "W" })
	part(lk, "Rod", 0.3, 0.3, 6, at(lx + 13.4, 1.4, lz + 9, 60, 15), C.woodD, DECO)
	S.crate(lk, at(lx + 17.5, -1.4, lz + 5.6, 15), 2.6, C.wood, ICES[1])
	N.crystals(lk, lx - 12, -1.4, lz - 8, r, { h = 19, colors = ICES, base = ROCK[1], n = 6, glow = rgb(110, 210, 255) })

	-- a big friendly snow Wildling
	local sm = model(m, "SnowWildling")
	local sc = at(O.X + 27, 0, O.Z + 84, -30)
	part(sm, "Body", 8, 7, 7, sc * CFrame.new(0, 3.5, 0), SNOW3, { pat = "S" })
	part(sm, "Head", 7, 5.6, 6, sc * CFrame.new(0, 9.6, 0), SNOW, { pat = "S" })
	for _, s in { -1, 1 } do
		N.pyramid(sm, "Ear", sc * CFrame.new(s * 2.2, 12.4, 0), 2.6, 4, SNOW3, DECO)
		part(sm, "Eye", 0.9, 1.3, 0.4, sc * CFrame.new(s * 1.7, 10, -3.1), C.ink, DECO)
		part(sm, "Arm", 0.7, 5, 0.7, sc * CFrame.new(s * 5.4, 5.6, 0) * CFrame.Angles(0, 0, math.rad(-s * 45)), C.woodD, DECO)
	end
	N.pyramid(sm, "Nose", sc * CFrame.new(0, 9, -3) * CFrame.Angles(math.rad(-90), 0, 0), 1.2, 2.6, rgb(255, 150, 60), DECO)
	part(sm, "Scarf", 7.6, 1.4, 6.6, sc * CFrame.new(0, 6.9, 0), C.red, DECO)
	part(sm, "Scarf", 1.6, 3.6, 0.6, sc * CFrame.new(2, 5, -3.6), C.red, DECO)

	local taken = { { O.X, O.Z, 34 }, { O.X, O.Z + 150, 46 }, { O.X, O.Z - 130, 74 }, { O.X, O.Z - 160, 60 }, { O.X + RUNE_AT[1], O.Z + RUNE_AT[2], 24 }, { lx, lz, 70 }, { O.X + 27, O.Z + 84, 18 } }
	Common.nodesAlong(m, "frost", land, O, { WEST, EAST, SPINE }, { "frostplumTree", "iceGeode", "frostplumTree" }, 26, 13, r, taken, function(x, z) return Common.dist(RIVER, x, z) > 18 and math.abs(z) < 134 end, 17)
	for _, q in { { -11, -146 }, { 11, -152 }, { -11, -163 } } do Common.node(m, "frost", "iceGeode", O.X + q[1], 0.36, O.Z + q[2], r) end
	Common.rune(m, "frost", at(O.X + RUNE_AT[1], 0, O.Z + RUNE_AT[2], 60), C.cyan)
	N.crystals(m, O.X + RUNE_AT[1] - 8, 0, O.Z + RUNE_AT[2] + 5, r, { h = 11, colors = ICES, base = ROCK[1], n = 4 })

	local d = model(m, "Dressing")
	local function dry(x, z, y) return y >= 0 and trail(x, z) > 11 and Common.dist(SECRET, x, z) > 8 and not (z < -112 and math.abs(x) < 40) end
	for k, q in { { -14, 98 }, { 14, 74 }, { -14, 22 }, { 16, -66 }, { -118, 96 }, { 108, 98 }, { -130, -44 }, { 132, -34 } } do
		if y0(O.X + q[1], O.Z + q[2]) == 0 then S.lantern(d, at(O.X + q[1], 0, O.Z + q[2]), { h = 9, light = k % 2 == 1, stone = ROCK[2], glow = rgb(255, 214, 130) }) end
	end
	Common.scatter(land, O, 205, 11, 20, r, dry, function(x, y, z) -- lone ice spires
		N.crystal(d, at(x, y, z, r.yaw()), r.f(4, 6), r.f(15, 30), r.pick(ICES), { pat = "N" })
		part(d, "SpireDrift", 9, 2, 8, at(x, y + 1, z, r.yaw()), SNOW3, { pat = "S" })
	end, taken)
	Common.scatter(land, O, 205, 6, 24, r, function(x, z, y) return y > 9 and dry(x, z, y) end, function(x, y, z) N.pyramid(d, "Peak", at(x, y, z, r.yaw()), r.f(18, 26), r.f(20, 34), SNOW, { pat = "S" }) end, taken)
	Common.scatter(land, O, 205, 25, 17, r, dry, function(x, y, z) N.pine(d, x, y, z, r, { h = r.f(22, 36), tiers = 2, leaf = r.pick({ rgb(66, 130, 146), rgb(78, 146, 156), rgb(58, 116, 138) }), snow = SNOW }) end, taken)
	Common.scatter(land, O, 205, 7, 20, r, dry, function(x, y, z) N.crystals(d, x, y, z, r, { h = r.f(8, 14), colors = ICES, base = ROCK[1], n = 3 }) end, taken)
	Common.scatter(land, O, 200, 10, 11, r, dry, function(x, y, z) N.rock(d, x, y, z, r, { tones = ROCK, moss = SNOW3, s = r.f(5, 10) }) end, taken)
	Common.scatter(land, O, 200, 11, 8, r, dry, function(x, y, z) part(d, "Drift", r.f(5, 9), r.f(0.8, 1.6), r.f(4, 7), at(x, y + 0.4, z, r.yaw()), SNOW3, { pat = "S", deco = true }) end, taken)
	Common.scatter(land, O, 200, 8, 8, r, dry, function(x, y, z) N.bush(d, x, y, z, r, { color = SNOW2, color2 = SNOW3, s = 4 }) end, taken)
	Common.eggSpots(m, land, O, 312, taken, function(x, z) return trail(x, z) > 4 and Common.dist(RIVER, x, z) > 16 end)
	return land
end
