-- The Void: a ring of islets in the dark joined by stone bridges round the altar, two watching towers and falls of starlight.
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
local O = Vector3.new(900, 180, -1000)

local TEAL, TEAL2 = rgb(78, 66, 132), rgb(96, 82, 156)
local STONE, STONE2, STONE3 = rgb(116, 108, 158), rgb(70, 62, 110), rgb(146, 138, 188)
local ROCK = { rgb(64, 54, 104), rgb(52, 44, 90), rgb(78, 66, 120) }
local GLOW, GLOW2 = rgb(120, 210, 255), rgb(232, 226, 255)
-- satellites: angle, distance, radius
local ISLES = { { 0, 132, 38 }, { 62, 138, 34 }, { 122, 134, 36 }, { 180, 142, 32 }, { 238, 134, 36 }, { 298, 138, 34 } }

local function pos(q) return math.sin(math.rad(q[1])) * q[2], math.cos(math.rad(q[1])) * q[2] end

local function height(x, z)
	local d = math.sqrt(x * x + z * z)
	if d < 72 + B.noise(x, z, 22, 81) * 6 then
		if z < -40 and math.abs(x) < 40 then return if z < -52 then 26 else 12 end -- the falls behind the altar
		return 0
	end
	for k, q in ISLES do
		local sx, sz = pos(q)
		local e = math.sqrt((x - sx) ^ 2 + (z - sz) ^ 2)
		if e < q[3] + B.noise(x, z, 16, 90 + k) * 6 then
			if k == 1 then return 0 end
			-- outer half of each isle rises
			if d > q[2] + 14 and e > 12 then return if k % 2 == 0 then 10 else 5 end
			return 0
		end
	end
	return nil
end

return function(map)
	local r = B.rng(505)
	local m = model(map, "Secret")
	local land = T.land(m, {
		center = O, half = 189, cell = 14, seed = 53, height = height, coarse = 40, slope = 30, depth = 84, body = 9, chunk = 1.6, lip = rgb(130, 108, 210), rock = ROCK, deep = { rgb(44, 36, 80), rgb(34, 28, 66), rgb(56, 46, 96) }, dirt = { rgb(86, 70, 136), rgb(72, 58, 120) },
		cap = function(x, z) return if B.noise(x, z, 34, 6) > 0.2 then TEAL2 else TEAL end,
	})
	-- processional floor and altar
	local fl = model(m, "Court")
	for k = 0, 15 do
		part(fl, "Paver", 2 * 40 * math.tan(math.pi / 16) + 0.1, 1, 12.6, at(O.X, O.Y, O.Z, k * 22.5) * CFrame.new(0, -0.2 + (k % 2) * 0.05, -33.6), ({ STONE, STONE3, STONE2 })[k % 3 + 1], { pat = "S", shadow = false })
		if k % 2 == 0 then part(fl, "RuneSeam", 9, 0.3, 0.7, at(O.X, O.Y + 0.4, O.Z, k * 22.5) * CFrame.new(0, 0, -26.8), GLOW, { neon = true, deco = true }) end
	end
	local al = model(m, "Altar", "Model", "Atomic")
	local ac = at(O.X, O.Y, O.Z - 14, 180)
	for k, w in { 30, 23, 16 } do N.oct(al, "Tier", ac * CFrame.new(0, k * 1.2 - 0.7, 0), w, 1.3, ({ STONE2, STONE, STONE3 })[k], { pat = "S" }) end
	part(al, "Block", 7, 3, 4.6, ac * CFrame.new(0, 4.9, 0), STONE2, { pat = "U" })
	part(al, "Slab", 9, 0.9, 6, ac * CFrame.new(0, 6.8, 0), STONE3, { pat = "S" })
	for s = -1, 1 do part(al, "Offering", 1.6, 0.5, 1.6, ac * at(s * 2.8, 7.4, 0, 45), GLOW, { neon = true, deco = true }) end
	local star = model(al, "AltarStar")
	star.PrimaryPart = B.ghost(star, "Pivot", 0.4, 0.4, 0.4, ac * CFrame.new(0, 14, 0))
	for k = 0, 2 do part(star, "Ray", 1.8, 9 - k * 0.02, 1.8, ac * CFrame.new(0, 14, 0) * CFrame.Angles(0, 0, math.rad(k * 60)), rgb(255, 170, 246), { deco = true, pat = "N" }) end
	part(star, "Core", 3, 3, 2.4, ac * CFrame.new(0, 14, 0) * CFrame.Angles(0, 0, math.rad(45)), rgb(255, 244, 180), { neon = true, deco = true })
	B.anim(star, "Spin", 0.5, 1)
	B.light(star:FindFirstChild("Core"), rgb(255, 200, 250), 34, 2)
	al.PrimaryPart = B.ghost(al, "Stand_rebirth", 12, 6, 6, ac * CFrame.new(0, 6, -5), { tag = "Stand", attr = { Panel = "rebirth" } })
	S.sign(al, ac * CFrame.new(0, 4.9, -2.7), 6.4, 1.8, "sign_altar", { frame = STONE2, color = C.ink })
	local beam = model(m, "SkyBeam", "Model", "Persistent")
	beam.PrimaryPart = part(beam, "Beam", 5, 200, 5, at(O.X, O.Y + 122, O.Z - 14, 45), GLOW2, { neon = true, deco = true, t = 0.5, anim = { "Pulse", 0.5, 0.15 } })
	part(beam, "Beam", 13, 198, 13, at(O.X, O.Y + 122, O.Z - 14), GLOW, { neon = true, deco = true, t = 0.88 })

	for _, s in { -1, 1 } do P.put(m, "UmbralStatue", O.X + s * 22, O.Y, O.Z - 14, 180, 1.2) end

	-- falls, broken gate towers
	local gate = model(m, "RuinedGate")
	for _, s in { -1, 1 } do
		N.waterfall(gate, at(O.X + s * 11, O.Y + 26.4, O.Z - 47.4, 180), 10, 15, r, { color = rgb(150, 120, 255), streaks = 4 })
		N.waterfall(gate, at(O.X + s * 11, O.Y + 12.4, O.Z - 36.4, 180), 9, 12.6, r, { color = rgb(150, 120, 255), streaks = 3 })
		local c = at(O.X + s * 40, O.Y, O.Z - 30, 180 - s * 15)
		part(gate, "TowerFoot", 17, 5, 17, c * CFrame.new(0, 2.5, 0), STONE2, { pat = "U" })
		part(gate, "Tower", 13, 34, 13, c * CFrame.new(0, 19, 0), STONE, { pat = "U" })
		part(gate, "TowerBand", 14.4, 2, 14.4, c * CFrame.new(0, 24, 0), STONE2, DECO)
		part(gate, "TowerCap", 16, 3, 16, c * CFrame.new(0, 37, 0), STONE3, { pat = "U" })
		part(gate, "TowerBreak", 9, 7, 9, c * CFrame.new(s * 1.6, 42, 0), STONE, { kind = "Wedge" })
		part(gate, "RunePanel", 6, 15, 0.6, c * CFrame.new(0, 15, -6.6), C.ink, DECO)
		S.mark(gate, c * CFrame.new(0, 17.6, -6.9), 4.4, "eye", GLOW)
		S.mark(gate, c * CFrame.new(0, 11.2, -6.9), 3.4, "gems", GLOW)
		part(gate, "Ivy", 5, 9, 0.8, c * CFrame.new(-s * 3.6, 30, -6.7), TEAL, { deco = true, pat = "S" })
		part(gate, "Ivy", 3, 14, 0.7, c * CFrame.new(-s * 5, 27, -6.7), TEAL2, { deco = true, pat = "S" })
	end
	part(gate, "Pool", 38, 0.6, 9, at(O.X, O.Y + 0.35, O.Z - 34.6), rgb(150, 120, 255), { deco = true, pat = "N", t = 0.15 })
	N.pyramid(gate, "Summit", at(O.X, O.Y + 26, O.Z - 62, 15), 20, 22, STONE3, { pat = "R" })
	N.crystal(gate, at(O.X, O.Y + 26, O.Z - 53, 45), 5, 20, GLOW2, { neon = true, deco = true })
	M.eclipse(gate, at(O.X, O.Y + 62, O.Z - 66, 180), 15, { n = 18, color = GLOW2, color2 = C.purple })

	-- bridges and isles
	local taken = { { O.X, O.Z - 14, 40 } }
	for k, q in ISLES do
		local x, z = pos(q)
		local dir = Vector3.new(x, 0, z).Unit
		local a, b = 66, q[2] - q[3] + 7
		if k == 4 then continue end -- the far isle hangs behind the falls, reached from its neighbours
		S.bridge(m, O + dir * a + Vector3.new(0, 0.35, 0), O + dir * b + Vector3.new(0, 0.35, 0), r, { width = 11, rise = 2.4, plank = 6.5, bays = 2, wood = STONE3, wood2 = STONE, post = STONE2, caps = GLOW, name = "StoneBridge" })
	end
	for _, pair in { { 3, 4 }, { 4, 5 } } do
		local ax, az = pos(ISLES[pair[1]])
		local bx, bz = pos(ISLES[pair[2]])
		local A, Z = O + Vector3.new(ax, 0.35, az), O + Vector3.new(bx, 0.35, bz)
		local dir = (Z - A).Unit
		S.bridge(m, A + dir * (ISLES[pair[1]][3] - 8), Z - dir * (ISLES[pair[2]][3] - 8), r, { width = 11, rise = 3, plank = 8, bays = 3, wood = STONE3, wood2 = STONE, post = STONE2, name = "StoneBridge" })
	end
	S.portal(m, at(O.X, O.Y, O.Z + 150, 0), { to = "lobby", r = 5.6, style = "void", color = C.purple, color2 = GLOW2, signKey = "sign_to_lobby", stone = STONE3, stoneD = STONE2 })
	S.sign(m, at(O.X - 19, O.Y + 7, O.Z + 116, 205), 15, 3.4, "sign_biome_secret", { frame = C.gold, color = C.ink })
	for _, s in { -1, 1 } do part(m, "SignPost", 1.2, 9, 1.2, at(O.X - 19.3, O.Y + 4.5, O.Z + 116.7, 25) * CFrame.new(s * 6, 0, 0), C.ink, { pat = "W" }) end
	table.insert(taken, { O.X, O.Z + 130, 44 })

	-- star crystals: a ring round the court, then a handful on every isle
	for k = 0, 8 do
		local a = math.rad(k * 40 + 20)
		local x, z = O.X + math.sin(a) * 54, O.Z + math.cos(a) * 54
		if land.y(x, z) == O.Y and z > O.Z - 24 and math.abs(x - O.X) > 9 then Common.plant(m, "starCrystal", x, O.Y, z, r) table.insert(taken, { x, z, 10 }) end
	end
	for k, q in ISLES do
		if k > 1 then
			local x, z = pos(q)
			for n = 0, 1 do
				local a = math.rad(q[1] + 36 + n * 144)
				local px, pz = O.X + x + math.sin(a) * 15, O.Z + z + math.cos(a) * 15
				if land.y(px, pz) and land.flat(px, pz, 3) then Common.plant(m, "starCrystal", px, land.y(px, pz), pz, r) table.insert(taken, { px, pz, 10 }) end
			end
		end
	end
	Common.dropSpots(m, land, O, 175, 18, 12, r, "secret", function(x, z) return x < 130 or z > -80 end, taken)
	local d = model(m, "Dressing")
	for k = 1, #ISLES do -- keep bridge heads clear
		local x, z = pos(ISLES[k])
		for u = 1, 9 do table.insert(taken, { O.X + x * u / 9, O.Z + z * u / 9, 13 }) end
	end
	local any = function() return true end
	Common.scatter(land, O, 175, 11, 17, r, any, function(x, y, z) P.put(d, "UmbralTree", x, y, z, r.i(0, 11) * 30, r.f(1, 1.6)) end, taken)
	Common.scatter(land, O, 175, 6, 16, r, any, function(x, y, z) S.column(d, at(x, y, z, r.yaw()), r.f(10, 16), 3, STONE3, STONE2, r.pick({ 0.4, 0.7, 1 })) end, taken)
	Common.scatter(land, O, 175, 5, 15, r, any, function(x, y, z) M.monolith(d, at(x, y, z, r.yaw()), r.f(13, 21), { stone = ROCK[3], stoneD = ROCK[2], glow = GLOW2, lean = r.pick({ -15, 15 }) }) end, taken)
	Common.scatter(land, O, 175, 6, 12, r, any, function(x, y, z, k) N.crystals(d, x, y, z, r, { h = r.f(7, 13), n = 3, glow = if k < 3 then GLOW else nil }) end, taken)
	Common.scatter(land, O, 175, 7, 8, r, any, function(x, y, z) N.rock(d, x, y, z, r, { tones = ROCK, moss = TEAL2 }) end, taken)
	Common.scatter(land, O, 175, 8, 5, r, any, function(x, y, z) N.tuft(d, x, y, z, r, rgb(170, 140, 255)) end, taken)
	for k = 0, 5 do
		local a = math.rad(k * 60 + 33)
		local i = N.islet(m, "FloatingIslet", O.X + math.sin(a) * 205, O.Y + 20 + (k * 29 % 50), O.Z + math.cos(a) * 205, 15 + (k % 3) * 6, r, { cap = TEAL, rock = ROCK, deep = { rgb(44, 36, 80), rgb(34, 28, 66) } })
		B.anim(i, "Bob", 0.22 + (k % 3) * 0.05, 2.5)
	end
	return land
end
