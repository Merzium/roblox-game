-- Eclipse Colosseum: sunken tiers, rune pillars, and a captive eclipse on its throne behind the boss floor.
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local M = require("../lib/mythic")
local T = require("../lib/terrain")
local P = require("../lib/props")
local Common = require("./common")
local roblox = require("@lune/roblox")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local DECO = { deco = true, pat = "U" }
local O = Vector3.new(0, 60, 1100)

local TURF, TURF2 = rgb(108, 62, 92), rgb(92, 50, 84)
local FLOOR = { rgb(92, 80, 112), rgb(76, 66, 98), rgb(110, 96, 128) }
local ROCK = { rgb(80, 58, 92), rgb(66, 46, 80), rgb(96, 70, 106) }
local PINK, GLOW = rgb(255, 178, 82), rgb(255, 70, 88)

local function height(x, z)
	local d = math.sqrt(x * x + z * z)
	if d > 146 + B.noise(x, z, 34, 71) * 12 then return nil end
	if math.abs(x) < 17 and z > 0 then return 0 end -- entrance avenue
	if d < 84 then return 0 end
	if math.abs(x) < 40 and z < 0 then return 0 end -- eclipse court
	if d < 103 then return 2.4 elseif d < 124 then return 4.8 end
	return if B.noise(x, z, 44, 5) > 0 then 14 else 8
end

local function throne(m, r)
	local g = model(m, "EclipseThrone", "Model", "Persistent")
	local base = at(O.X, O.Y, O.Z - 104)
	N.oct(g, "Throne", base * CFrame.new(0, 1.5, 0), 58, 3, FLOOR[2], { pat = "U" })
	N.oct(g, "Throne", base * CFrame.new(0, 4.4, 0), 46, 3, FLOOR[1], { pat = "U" })
	N.oct(g, "Throne", base * CFrame.new(0, 7.2, 0), 35, 3, FLOOR[3], { pat = "S" })
	for k = 0, 7 do
		part(g, "ThroneGlow", 17, 0.5, 0.5, base * CFrame.Angles(0, math.rad(k * 45), 0) * CFrame.new(0, 6.3, -21.4), PINK, { neon = true, deco = true })
	end
	T.stairs(g, at(O.X, O.Y, O.Z - 70.5), 14, 8.9, FLOOR[3], { color2 = FLOOR[1], cheek = FLOOR[2], run = 2.1 })
	P.place(g, "EclipseThrone", base * CFrame.new(0, 8.7, -2) * CFrame.Angles(0, math.pi, 0), 1.5, { streaming = "Persistent", light = { rgb(255, 92, 146), 40, 1.8 } })
	-- the captive: a black sun in three turning rings over the seat, held by chains
	local heart = base * CFrame.new(0, 54, -12)
	M.eclipse(g, heart * CFrame.Angles(0, math.pi, 0), 15, { name = "Captive", n = 20, color = PINK, color2 = rgb(255, 226, 160) })
	M.halo(g, heart, 26, 20, FLOOR[3], { tilt = 20, w = 3, d = 3, gaps = { [4] = true, [5] = true, [13] = true }, color2 = FLOOR[2], opts = { deco = true, pat = "S" }, speed = 0.1 })
	M.halo(g, heart, 21, 18, GLOW, { tilt = -24, w = 1, d = 1.2, gaps = { [2] = true, [9] = true }, speed = -0.22 })
	for _, s in { -1, 1 } do
		local p = base * CFrame.new(s * 33, 0, 4)
		part(g, "Pylon", 8, 30, 8, p * CFrame.new(0, 15, 0), FLOOR[2], { pat = "U" })
		part(g, "PylonFoot", 11, 4, 11, p * CFrame.new(0, 2, 0), FLOOR[1], { pat = "U" })
		part(g, "PylonBand", 9.2, 2, 9.2, p * CFrame.new(0, 23, 0), C.gold, DECO)
		M.horn(g, p * CFrame.new(0, 30, 0) * CFrame.Angles(0, 0, math.rad(s * 20)), 22, 6, -s, FLOOR[3], PINK)
		S.mark(g, p * CFrame.new(0, 14, 4.1) * CFrame.Angles(0, math.pi, 0), 5, "gems", GLOW)
		for q = 0, 1 do M.chain(g, (p * CFrame.new(-s * 4, 26 - q * 14, 0)).Position, (heart * CFrame.new(s * 13, 3 - q * 10, 0)).Position, 6, 2, 1.8, C.ink) end
	end
	local core = B.ghost(g, "Light", 1, 1, 1, base * CFrame.new(0, 26, 20))
	B.light(core, PINK, 60, 2.2)
end

return function(map)
	local r = B.rng(404)
	local m = model(map, "Arena")
	local land = T.land(m, {
		center = O, half = 161, cell = 14, seed = 41, height = height, coarse = 46, slope = 24, depth = 88, body = 12, chunk = 1.9, lip = function(h) return if h > 0 and h < 7 then FLOOR[3] else rgb(140, 78, 104) end,
		rock = ROCK, deep = { rgb(58, 42, 76), rgb(46, 34, 64), rgb(72, 52, 90) }, dirt = { rgb(120, 66, 88), rgb(100, 56, 80) },
		cap = function(x, z, h) return if h > 0 and h < 7 then FLOOR[2] elseif B.noise(x, z, 40, 2) > 0.2 then TURF2 else TURF end,
		keep = function(x, z) return math.abs(x) < 42 end,
	})
	-- boss floor: rings of pavers with glowing seams
	local f = model(m, "BossFloor")
	N.oct(f, "Heart", at(O.X, O.Y - 0.2, O.Z), 26, 1.3, FLOOR[3], { pat = "S", shadow = false })
	local bands = { { 12, 30, 12 }, { 30, 47, 16 }, { 47, 63, 16 } }
	for q, b in bands do
		local n = b[3]
		for k = 0, n - 1 do
			part(f, "Paver", 2 * b[2] * math.tan(math.pi / n) + 0.1, 1, b[2] - b[1] - 0.3, at(O.X, O.Y, O.Z, (k + (q % 2) * 0.5) * 360 / n) * CFrame.new(0, -0.24 + (k % 2) * 0.05 + q * 0.012, -(b[1] + b[2]) / 2), FLOOR[(k + q) % 3 + 1], { pat = "S", shadow = false })
		end
		for k = 0, 15 do
			local rad = b[2] + 0.1
			part(f, "Seam", 2 * rad * math.tan(math.pi / 16) * 0.86, 0.3, 0.6, at(O.X, O.Y + 0.32, O.Z, k * 22.5) * CFrame.new(0, 0, -rad), if q == 2 then PINK else GLOW, { neon = true, deco = true })
		end
	end
	for k = 0, 3 do part(f, "Star", 2.4, 0.3, 20, at(O.X, O.Y + 0.5 + k * 0.01, O.Z, k * 45), PINK, { neon = true, deco = true }) end
	B.ghost(m, "BossSpot", 1, 1, 1, at(O.X, O.Y + 0.5, O.Z), { tag = "BossSpot" })
	T.path(m, "Avenue", { { O.X, O.Z + 118 }, { O.X, O.Z + 62 } }, 18, function() return O.Y end, r, { colors = FLOOR, seg = 10 })
	throne(m, r)
	S.portal(m, at(O.X, O.Y, O.Z + 118, 0), { to = "lobby", r = 5.6, style = "eclipse", color = C.purple, color2 = C.gold, signKey = "sign_to_lobby", stone = FLOOR[3], stoneD = ROCK[2] })
	S.sign(m, at(O.X - 36, O.Y + 9, O.Z + 72, 200), 15, 3.4, "sign_biome_arena", { frame = C.gold, color = C.ink })
	for _, s in { -1, 1 } do part(m, "SignPost", 1.2, 9, 1.2, at(O.X - 36.3, O.Y + 4.6, O.Z + 72.8, 20) * CFrame.new(s * 6, 0, 0), C.ink, { pat = "W" }) end

	-- rune pillars and great braziers by turns round the floor
	for k = 0, 7 do
		local a = math.rad(22.5 + k * 45)
		local x, z = O.X + math.sin(a) * 73, O.Z + math.cos(a) * 73
		if k % 2 == 0 then S.runePillar(m, B.face(x, O.Y, z, O.X, O.Z), 30, { glow = GLOW, light = true }) else P.place(m, "AbyssBrazier", B.face(x, O.Y, z, O.X, O.Z), 1.9, { light = { PINK, 26, 1.4 } }) end
	end
	-- braziers on the tiers, crystals and pink trees above
	for k = 0, 7 do
		local a = math.rad(60 + k * 34)
		local x, z = O.X + math.sin(a) * 113, O.Z + math.cos(a) * 113
		local y = land.y(x, z)
		if y and y > O.Y + 1 then
			P.put(m, "AbyssBrazier", x, y, z, k * 45, 1, { light = if k % 2 == 0 then { PINK, 22, 1.3 } else nil })
		end
	end
	local d = model(m, "Dressing")
	local taken = { { O.X, O.Z + 118, 40 }, { O.X, O.Z - 104, 70 } }
	local function high(x, z, y) return y >= 8 end
	Common.scatter(land, O, 150, 9, 18, r, high, function(x, y, z, k) P.put(d, "AbyssTree", x, y, z, k * 50, r.f(1.2, 1.8)) end, taken)
	Common.scatter(land, O, 150, 7, 15, r, high, function(x, y, z, k) N.crystals(d, x, y, z, r, { h = r.f(10, 18), colors = { rgb(200, 44, 74), rgb(240, 96, 90), rgb(150, 28, 66) }, n = 3, glow = if k < 3 then GLOW else nil }) end, taken)
	Common.scatter(land, O, 150, 7, 10, r, high, function(x, y, z) P.put(d, "AbyssRock", x, y, z, r.i(0, 7) * 45, r.f(0.8, 1.5)) end, taken)
	Common.scatter(land, O, 150, 8, 6, r, high, function(x, y, z) N.tuft(d, x, y, z, r, rgb(220, 90, 100)) end, taken)
	-- something to do while waiting: glowcaps on the lowest tier
	for k = 0, 7 do
		local a = math.rad(50 + k * 260 / 7 - (if k > 3 then 0 else 0))
		local x, z = O.X + math.sin(a) * 91, O.Z + math.cos(a) * 91
		local y = land.y(x, z)
		if y and y - O.Y <= 5 and math.abs(x) > 44 then Common.plant(m, "glowcapPatch", x, y, z, r) end
	end
	-- floating debris and islets
	for k = 0, 4 do
		local a = math.rad(k * 72 + 20)
		local rad = 170 + (k % 3) * 24
		local i = N.islet(m, "FloatingIslet", O.X + math.sin(a) * rad, O.Y + 34 + (k * 37 % 60), O.Z + math.cos(a) * rad, 16 + (k % 3) * 7, r, { cap = TURF, rock = ROCK, deep = { rgb(58, 42, 76), rgb(46, 34, 64) } }, function(im, cf)
			if k % 2 == 0 then N.crystal(im, cf * CFrame.new(1, 0, 0), 2.6, 9, rgb(200, 44, 74), { deco = true, pat = "N" }) end
		end)
		B.anim(i, "Bob", 0.25 + (k % 3) * 0.06, 2.5)
	end
	for q, rad in { 20, 38, 55 } do
		for k = 0, 9 do
			local a = k * 0.628 + q
			Common.eventSpot(m, "arena", O.X + math.sin(a) * rad, O.Y + 3, O.Z + math.cos(a) * rad)
		end
	end
	return land
end
