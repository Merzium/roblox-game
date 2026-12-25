-- Player island: cottage terrace, World Tree ring, twelve nests on two garden lanes, crop patch, wooden bridge. Front (-Z) faces the lobby.
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local T = require("../lib/terrain")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local DECO = { deco = true, pat = "U" }
local TERRACE = 3

local function height(x, z)
	local n = B.noise(x, z, 14, 21) * 4
	local ax, az = math.abs(x), math.abs(z)
	if ax < 10 and z < -45 then return if z > -55 then 0 else nil end
	if ax > 53 + n or az > 53 + n * 0.8 or ax + az > 88 + n then return nil end
	if z > 27 and x < 0 and x > -47 then return TERRACE end
	return 0
end

local function cottage(m)
	local h = model(m, "Cottage")
	local cf = at(-22, TERRACE, 33) -- front wall line, building goes to +Z
	local wall, wood, stone = rgb(222, 160, 116), C.woodD, C.stone
	part(h, "Footing", 27, 1.4, 17, cf * CFrame.new(0, 0.6, 7), C.stoneD, { pat = "U" })
	part(h, "Porch", 13, 1.2, 4.6, cf * CFrame.new(-4, 0.5, -3.4), C.stone, { pat = "S" })
	part(h, "PorchStep", 7, 0.6, 1.6, cf * CFrame.new(-4, 0.25, -6.2), C.stoneD, { pat = "S" })
	part(h, "Body", 24, 9, 14, cf * CFrame.new(0, 5.8, 7), wall, { pat = "S" })
	part(h, "Wing", 9, 8, 6, cf * CFrame.new(6.8, 5.2, -1.6), rgb(236, 178, 132), { pat = "S" })
	part(h, "WingFoot", 10.4, 1.3, 7, cf * CFrame.new(6.8, 0.62, -1.7), C.stoneD, { pat = "U" })
	for _, x in { -12, 12 } do for _, z in { 0, 14 } do part(h, "Timber", 1.3, 9.2, 1.3, cf * CFrame.new(x, 5.8, z), wood, { pat = "W" }) end end
	for _, x in { 2.4, 11.2 } do part(h, "Timber", 1, 8.1, 1, cf * CFrame.new(x, 5.2, -4.6), wood, DECO) end
	part(h, "Band", 24.6, 0.8, 14.6, cf * CFrame.new(0, 10, 7), wood, DECO)
	part(h, "WingBand", 9.6, 0.8, 6.6, cf * CFrame.new(6.8, 8.9, -1.7), wood, DECO)
	-- door
	part(h, "DoorFrame", 5.4, 7.6, 0.8, cf * CFrame.new(-5, 4.8, -0.2), wood, DECO)
	part(h, "Door", 4, 6.8, 0.6, cf * CFrame.new(-5, 4.5, -0.55), rgb(92, 160, 90), DECO)
	part(h, "DoorPanel", 2.8, 2.3, 0.3, cf * CFrame.new(-5, 3, -0.9), rgb(74, 138, 76), DECO)
	part(h, "DoorLight", 1.8, 1.5, 0.3, cf * CFrame.new(-5, 6.4, -0.85), C.warm, { neon = true, deco = true })
	part(h, "Knob", 0.4, 0.4, 0.4, cf * CFrame.new(-3.6, 4.4, -1), C.gold, DECO)
	-- windows: pane, sill, head, cross
	local function window(c, w, hh)
		part(h, "Pane", w, hh, 0.4, c, C.warm, { neon = true, deco = true })
		part(h, "Sill", w + 1.2, 0.6, 1.1, c * CFrame.new(0, -hh / 2, -0.2), wood, DECO)
		part(h, "Head", w + 1, 0.6, 0.9, c * CFrame.new(0, hh / 2, -0.15), wood, DECO)
		part(h, "Bar", 0.4, hh, 0.6, c, wood, DECO)
	end
	window(cf * CFrame.new(6.8, 5.6, -4.7), 4.4, 3.8)
	window(cf * CFrame.new(-10, 5.8, -0.1), 2.6, 3.2)
	window(cf * CFrame.new(-12.1, 6, 7) * CFrame.Angles(0, math.rad(90), 0), 4, 3.6)
	window(cf * CFrame.new(12.1, 6, 7) * CFrame.Angles(0, math.rad(-90), 0), 4, 3.6)
	-- porch roof on two posts, main stepped roof, wing roof
	for _, x in { -9.6, 1 } do part(h, "PorchPost", 0.9, 7, 0.9, cf * CFrame.new(x, 4.4, -5), wood, DECO) end
	local r1, r2 = rgb(150, 98, 116), rgb(168, 112, 128)
	part(h, "PorchRoof", 13.4, 0.9, 6.6, cf * CFrame.new(-4.2, 8.4, -2.8), r2, { pat = "S" })
	part(h, "PorchRoof", 11.4, 0.9, 4.6, cf * CFrame.new(-4.2, 9.2, -2), r1, { pat = "S" })
	for k = 1, 5 do
		part(h, "Roof", 28 - k * 0.5, 1.5, 18.6 * (1 - (k - 1) / 5.5), cf * CFrame.new(0, 9.9 + k * 1.4, 7), if k % 2 == 0 then r1 else r2, { pat = "S" })
	end
	for k = 1, 3 do part(h, "WingRoof", 11.6 * (1 - (k - 1) / 3.6), 1.3, 9, cf * CFrame.new(6.8, 8.7 + k * 1.2, -1.8 + k * 0.02), if k % 2 == 0 then r2 else r1, { pat = "S" }) end
	part(h, "Ridge", 26.4, 0.9, 1.8, cf * CFrame.new(0, 17.9, 7), wood, DECO)
	part(h, "Chimney", 3, 9, 3, cf * CFrame.new(-8, 17, 10.4), stone, { pat = "U" })
	part(h, "ChimneyCap", 3.8, 0.9, 3.8, cf * CFrame.new(-8, 21.6, 10.4), C.stoneD, DECO)
	part(h, "Moss", 5, 0.6, 4, cf * CFrame.new(5, 14.9, 4.6), C.leaf[2], DECO)
	part(h, "FlowerBox", 5, 1, 1.2, cf * CFrame.new(6.8, 2.9, -5.6), C.wood2, DECO)
	part(h, "FlowerBox", 4.4, 0.9, 1, cf * CFrame.new(6.8, 3.6, -5.6), C.pink[1], DECO)
end

return function(parent)
	local r = B.rng(77)
	local m = model(parent, "IslandTemplate", "Model", "Atomic")
	m.PrimaryPart = B.ghost(m, "Origin", 1, 1, 1, CFrame.new())
	local land = T.land(m, {
		center = Vector3.new(0, 0, 0), half = 60, cell = 5, seed = 3, height = height, coarse = 38, slope = 22, depth = 44, body = 9, chunk = 2.4, hang = 0.8,
		cap = function(x, z) return if x < 0 and z > 27 then C.grass3 else C.grass end,
		dirt = { rgb(178, 118, 104), rgb(160, 102, 96) }, rock = { rgb(150, 118, 134), rgb(134, 104, 126), rgb(166, 132, 142) },
		noEdge = function(x, z, hi) return (math.abs(x) < 9 and z < -50) or (hi == TERRACE and z < 32 and math.abs(x + 26) < 6) end,
	})
	local y0 = function(x, z) return land.y(x, z) or 0 end
	local walk = model(m, "Paths")
	local opt = { colors = { C.path, C.path2 }, seg = 22, cheek = C.stoneD }
	T.path(walk, "Main", { { 0, -54 }, { 0, -13 } }, 11, y0, r, opt)
	T.path(walk, "Lanes", { { -33, 20 }, { -33, -31 }, { 33, -31 }, { 33, 20 }, { -33, 20 } }, 8.4, y0, r, opt)
	T.path(walk, "ToHouse", { { -26, 20 }, { -26, 31 } }, 7, y0, r, { colors = opt.colors, seg = 22, overhang = 0.2 })
	N.oct(walk, "TreeRing", at(0, 0.1, 4), 29, 0.66, C.path2, { pat = "S", shadow = false })
	N.oct(walk, "TreeBed", at(0, 0.3, 4), 17, 1, C.dirt2, { pat = "U" })
	cottage(m)

	-- nests and slots: two lanes, each nest looks at its lane
	local nests, slots = model(m, "Nests", "Folder"), model(m, "Slots", "Folder")
	local i = 0
	for _, z in { -20, -5, 10 } do
		for _, q in { { -24, 1 }, { 24, -1 }, { -42, -1 }, { 42, 1 } } do
			i += 1
			local cf = at(q[1], 0, z, 90 * q[2])
			local nest = model(nests, "Nest" .. i)
			nest.PrimaryPart = part(nest, "Rim", 8.6, 1.3, 6, cf * CFrame.new(0, 0.65, 0), C.wood, { pat = "W" })
			part(nest, "Rim", 6, 1.26, 8.6, cf * CFrame.new(0, 0.64, 0), C.wood2, { pat = "W" })
			part(nest, "Straw", 6.4, 0.5, 6.4, cf * at(0, 1.22, 0, 45), rgb(255, 214, 120), { pat = "S" })
			part(nest, "Tag", 2.6, 0.9, 0.4, cf * CFrame.new(0, 0.8, -4.4), C.gold, DECO)
			B.ghost(slots, "Slot" .. i, 4, 0.2, 4, cf * CFrame.new(0, 1.47, 0)) -- centre = straw top: creatures stand here
		end
	end

	-- anchors and functional pieces (kept simple on purpose)
	B.ghost(m, "TreeSpot", 1, 1, 1, at(0, 0.8, 4))
	part(m, "SpawnPad", 7, 0.5, 7, at(0, 0.4, -40, 180), C.crystal[2], { pat = "S", touch = true })
	part(m, "SpawnTrim", 8.2, 0.44, 8.2, at(0, 0.3, -40), C.curb, { pat = "W" })
	part(m, "CollectPad", 7, 0.6, 7, at(0, 0.62, -19), C.gold, { pat = "S", touch = true })
	part(m, "CollectTrim", 8.4, 0.6, 8.4, at(0, 0.4, -19), C.goldD, { pat = "W" })
	part(m, "CollectGlow", 9.2, 0.3, 9.2, at(0, 0.36, -19), C.warm, { neon = true, deco = true })
	S.sign(m, at(8.4, 3.4, -14.6, 30), 5, 1.8, "sign_collect", { frame = C.woodD, color = C.goldD })
	part(m, "CollectPost", 0.8, 3.4, 0.8, at(8.2, 1.7, -14.2, 30), C.woodD, { pat = "W" })
	local ub = part(m, "UpgradeBoard", 9, 5.4, 0.8, at(16, 5.2, 25, 15), rgb(66, 108, 176), { pat = "N", tag = "Stand", attr = { Panel = "upgrades" } })
	B.text(ub, "sign_upgrades")
	part(m, "BoardFrame", 10.2, 6.6, 0.7, at(16, 5.2, 25, 15) * CFrame.new(0, 0, 0.3), C.woodD, { pat = "W", deco = true })
	for _, s in { -1, 1 } do part(m, "BoardPost", 1, 8.6, 1, at(16, 4.3, 25, 15) * CFrame.new(s * 4.8, 0, 0.5), C.wood2, { pat = "W" }) end
	part(m, "BoardRoof", 11.6, 0.8, 3, at(16, 8.9, 25, 15) * CFrame.new(0, 0, 0.2), rgb(168, 112, 128), DECO)
	local kb = part(m, "KudosBox", 3, 2.6, 2.4, at(-11, 3.6, -46, 0), rgb(255, 120, 160), { pat = "S" })
	B.text(kb, "sign_kudos")
	part(m, "KudosPost", 1, 2.6, 1, at(-11, 1.3, -46), C.wood2, { pat = "W" })
	part(m, "KudosLid", 3.5, 0.8, 2.9, at(-11, 5.2, -46), C.white, DECO)

	-- gate arch with the owner's name, bridge half, trigger
	S.bridge(m, Vector3.new(0, 0.3, -52), Vector3.new(0, 0.3, -80), r, { width = 12, plank = 5.6, bays = 2 })
	for _, s in { -1, 1 } do
		part(m, "GatePost", 2, 12, 2, at(s * 8.4, 6, -52), C.wood2, { pat = "W" })
		part(m, "GateFoot", 3.4, 2, 3.4, at(s * 8.4, 1, -52), C.stoneD, { pat = "U" })
		local lamp = part(m, "GateLamp", 1.5, 1.7, 1.5, at(s * 8.4, 12.8, -52), C.warm, { neon = true, deco = true })
		if s == 1 then B.light(lamp, C.warm, 18, 1) end
	end
	part(m, "GateBeam", 21, 1.2, 1.4, at(0, 10.8, -52), C.wood, { pat = "W" })
	local sign = part(m, "NameSign", 15, 3.2, 0.7, at(0, 13, -52.2), C.wood, { deco = true, pat = "N" })
	B.text(sign, nil)
	part(m, "NameFrame", 16.4, 4.4, 0.8, at(0, 13, -51.8), C.woodD, DECO)
	B.ghost(m, "Gate", 14, 12, 4, at(0, 6, -56), { touch = true })

	-- crop patch behind the right lane
	local g = model(m, "Garden")
	part(g, "Soil", 22, 0.9, 16, at(31, 0.2, 36), C.dirt2, { pat = "U" })
	for k = 0, 2 do
		part(g, "Row", 20, 0.6, 2.6, at(31, 0.72, 31 + k * 5), C.dirt, { pat = "S", deco = true })
		for q = 0, 2 do
			local x, z = 24.4 + q * 6.6, 31 + k * 5
			part(g, "Crop", 3.6, 1.9, 2.4, at(x, 1.8, z, (q + k) % 3 * 15), C.leaf[(k + q) % 2 * 3 + 1], { deco = true, pat = "U" })
			part(g, "Fruit", 1.4, 1.4, 1.4, at(x + 0.4, 2.7, z - 0.5, 30), ({ rgb(255, 160, 40), C.red, rgb(255, 214, 80) })[k + 1], { deco = true, pat = "S" })
		end
	end
	local fo = { gap = 22 }
	S.fence(g, { 18.5, 45.6 }, { 43.5, 45.6 }, 0, r, fo)
	S.fence(g, { 43.5, 27 }, { 43.5, 45.6 }, 0, r, fo)
	S.fence(g, { 18.5, 45.6 }, { 18.5, 32 }, 0, r, fo)
	S.fence(m, { -50.6, 22 }, { -50.6, -26 }, 0, r, { gap = 24 })
	S.fence(m, { 50.6, 22 }, { 50.6, -26 }, 0, r, { gap = 24 })
	S.fence(m, { 12, -49.6 }, { 32, -49.6 }, 0, r, { gap = 22 })
	S.fence(m, { -14, -49.6 }, { -32, -49.6 }, 0, r, { gap = 22 })

	local d = model(m, "Dressing")
	N.tree(d, -41, TERRACE, 34, r, { h = 21 })
	N.crystals(d, 47, 0, 32, r, { h = 8, n = 2 })
	N.rock(d, -29, 0, -42, r, { s = 3.3 })
	N.bush(d, 38, 0, -41, r, { flower = C.gold })
	S.lantern(d, at(14, 0, -25), { h = 8, light = false })
	S.lantern(d, at(-14, 0, 14), { h = 8, light = true })

	local decor = model(m, "Decor", "Folder")
	for k, q in { { -15, -40, 180 }, { 15, -40, 180 }, { 9, 38, 0 }, { -15, 24, 0 }, { 44, -39, 180 }, { -44, -39, 180 } } do
		B.ghost(decor, "Decor" .. k, 1, 1, 1, at(q[1], 0, q[2], 0))
	end
	local sh = model(m, "Shield")
	part(sh, "Dome", 150, 150, 150, at(0, 6, 0), rgb(110, 210, 255), { kind = "Ball", field = true, deco = true, t = 0.55, shadow = false })
	return m
end
