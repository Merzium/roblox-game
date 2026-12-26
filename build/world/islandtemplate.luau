-- Player plot. Starts small: cottage, Money Tree and six pedestals. Upgrades add the rest: four floating lands (Lands/LandN),
-- defences (Fences, Alarms) and two pedestals of honour. IslandService shows the pieces. Front (-Z) faces the lobby.
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local T = require("../lib/terrain")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local DECO = { deco = true, pat = "U" }
local TERRACE = 3

local PINK, LEAFY = rgb(255, 150, 206), rgb(112, 200, 84)

local function height(x, z)
	local n = B.noise(x, z, 14, 21) * 4
	local ax, az = math.abs(x), math.abs(z)
	if ax < 10 and z < -45 then return if z > -55 then 0 else nil end
	if az < 8 then return if ax < 40 then 0 else nil end -- straight edges where the bridges to the lands start
	if ax < 8 and z > 0 then return if z < 50 then 0 else nil end
	if ax > 40 + n * 0.6 or az > 50 + n * 0.5 or ax + az > 78 + n then return nil end
	if z > 27 and x < 0 and x > -38 then return TERRACE end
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

-- A pedestal and the invisible slot on top of it. Nest1..22 come with land, 23 and 24 with rebirths.
local function pedestal(m, i, cf, honour)
	local nest = model(m.Nests, "Nest" .. i)
	local stone, stone2 = if honour then rgb(255, 214, 96) else C.stone, if honour then C.goldD else C.stoneD
	nest.PrimaryPart = part(nest, "Base", 8.4, 0.7, 8.4, cf * CFrame.new(0, 0.35, 0), stone2, { pat = "U" })
	part(nest, "Step", 6.9, 1.1, 6.9, cf * CFrame.new(0, 0.55, 0), stone, { pat = "S" })
	part(nest, "Top", 5.8, 1.42, 5.8, cf * CFrame.new(0, 0.71, 0), if honour then rgb(214, 160, 255) else C.cream, { pat = "S" })
	part(nest, "Tag", 2.8, 0.9, 0.4, cf * CFrame.new(0, 0.62, -3.6), if honour then C.purple else C.gold, DECO)
	if honour then
		for k = 0, 3 do part(nest, "Gem", 0.9, 1.6, 0.9, cf * at(0, 1.2, 0, k * 90 + 45) * CFrame.new(0, 0, -5.2) * CFrame.Angles(0, math.rad(45), 0), C.purple, { neon = true, deco = true }) end
	end
	B.ghost(m.Slots, "Slot" .. i, 4, 0.2, 4, cf * CFrame.new(0, 1.47, 0)) -- objects stand here
end

-- One of the lands: its own floating ground, the bridge that joins it, a path and four pedestals. Returns model, land.y
local function extra(m, r, i, x, z, hx, hz, o)
	local g = model(m.Lands, "Land" .. i)
	local land = T.land(g, {
		center = Vector3.new(x, 0, z), halfX = hx, halfZ = hz, cell = 5, seed = 10 + i, coarse = 30, slope = 14, depth = 30, body = 7, chunk = 2.4, hang = 0.7,
		height = function(lx, lz)
			local n = B.noise(lx, lz, 13, 30 + i) * 5
			local ax, az = math.abs(lx), math.abs(lz)
			if o.straight(lx, lz) then return 0 end
			if ax + az > hx + hz - 9 + n then return nil end
			return if o.water and o.water(lx, lz) then -2 else 0
		end,
		cap = o.cap, dirt = o.dirt or { rgb(178, 118, 104), rgb(160, 102, 96) }, rock = o.rock or { rgb(150, 118, 134), rgb(134, 104, 126), rgb(166, 132, 142) },
		noEdge = function(lx, lz) return o.straight(lx, lz) end,
	})
	S.bridge(g, o.from, o.to, r, { width = 9, plank = 4.4, bays = 1, wood = o.wood, wood2 = o.wood2 })
	T.path(g, "Path", o.path, 7.4, function() return 0 end, r, { colors = o.paving or { C.path, C.path2 }, seg = 24 })
	for k, q in o.slots do pedestal(m, 2 + i * 4 + k, at(q[1], 0, q[2], q[3])) end
	return g, land
end

local function orchard(m, r)
	local g = extra(m, r, 1, -75, 0, 25, 30, {
		cap = function() return C.grass3 end, straight = function(lx, lz) return lx > 10 and math.abs(lz) < 8 end,
		from = Vector3.new(-38.5, 0.3, 0), to = Vector3.new(-51.5, 0.3, 0), path = { { -51, 0 }, { -92, 0 } },
		slots = { { -61, -10.5, 180 }, { -61, 10.5, 0 }, { -78, -10.5, 180 }, { -78, 10.5, 0 } },
	})
	for k, q in { { -69, -23, C.red }, { -88, -19, rgb(255, 176, 48) }, { -70, 23, rgb(255, 214, 80) }, { -89, 18, C.red } } do
		local t = N.tree(g, q[1], 0, q[2], r, { h = 17 + k % 2 * 2, leaf = C.leaf[k], leaf2 = C.leaf[k % 4 + 1] })
		for f = 0, 3 do part(t, "Fruit", 1.5, 1.5, 1.5, at(q[1], 9.6 + f % 2 * 2.4, q[2], f * 90 + 30) * CFrame.new(0, 0, -5.6), q[3], { deco = true, pat = "S" }) end
	end
	S.crate(g, at(-54.5, 0, -21, 15), 3, C.wood, C.red)
	S.crate(g, at(-57.5, 0, -24, 0), 3, C.wood, rgb(255, 176, 48))
	S.barrel(g, at(-55, 0, 20), 1)
	-- scarecrow at the end of the path
	local c = at(-94, 0, 0, -90)
	part(g, "Pole", 0.8, 8, 0.8, c * CFrame.new(0, 4, 0), C.woodD, { pat = "W" })
	part(g, "Arms", 7, 0.7, 0.7, c * CFrame.new(0, 5.6, 0), C.wood2, DECO)
	part(g, "Shirt", 3.4, 3, 1.6, c * CFrame.new(0, 4.6, 0), rgb(74, 128, 214), DECO)
	part(g, "Head", 2.4, 2.2, 2.2, c * CFrame.new(0, 7.4, 0), rgb(255, 226, 150), DECO)
	part(g, "Brim", 4, 0.4, 4, c * CFrame.new(0, 8.6, 0), C.goldD, DECO)
	part(g, "Hat", 2.2, 1.5, 2.2, c * CFrame.new(0, 9.4, 0), C.gold, DECO)
end

local function pond(m, r)
	local g, land = extra(m, r, 2, 80, 0, 30, 30, {
		cap = function() return rgb(122, 206, 110) end, straight = function(lx, lz) return lx < -14 and math.abs(lz) < 8 end,
		water = function(lx, lz) return lx > 7 and lx < 24 and math.abs(lz) < 18 end,
		from = Vector3.new(38.5, 0.3, 0), to = Vector3.new(51.5, 0.3, 0), path = { { 51, 0 }, { 84, 0 } },
		slots = { { 61, -10.5, 180 }, { 61, 10.5, 0 }, { 78, -10.5, 180 }, { 78, 10.5, 0 } },
	})
	land.fill(g, -2, "Water", -0.5, 1.4, C.water, { pat = "N", t = 0.2, deco = true })
	-- tiered fountain in the water, reached by a small dock
	local f = at(97, -2, 0)
	N.oct(g, "Basin", f * CFrame.new(0, 1.6, 0), 9, 3.2, C.stone, { pat = "U" })
	N.oct(g, "Pool", f * CFrame.new(0, 3.3, 0), 7.4, 0.4, C.cyan, { deco = true, pat = "N", shadow = false })
	part(g, "Stem", 1.8, 5, 1.8, f * CFrame.new(0, 5.4, 0), C.stoneD, { pat = "S" })
	N.oct(g, "Bowl", f * CFrame.new(0, 7.6, 0), 5, 0.9, C.stone, DECO)
	part(g, "Jet", 1, 4, 1, f * CFrame.new(0, 9.8, 0), C.foam, { deco = true, pat = "N", t = 0.2, anim = { "Pulse", 1.4, 0.2 } })
	for k = 0, 3 do part(g, "Fall", 1.1, 4, 0.4, f * CFrame.Angles(0, math.rad(k * 90), 0) * CFrame.new(0, 5.4, -2.4), rgb(170, 236, 255), { deco = true, pat = "N", t = 0.25, shadow = false }) end
	part(g, "Dock", 6, 0.6, 6, at(88, 0.1, 0), C.plank, { pat = "S" })
	for k, q in { { 92, 12 }, { 99, -11 }, { 93, -14 }, { 101, 9 } } do
		part(g, "LilyPad", 3, 0.25, 3, at(q[1], -0.32, q[2], k * 30), rgb(70, 172, 92), DECO)
		if k % 2 == 0 then N.bloom(g, q[1], -0.2, q[2], r, C.pink[k % 3 + 1]) end
	end
	N.tree(g, 65, 0, -24, r, { h = 19, leaf = rgb(96, 190, 120), leaf2 = rgb(126, 210, 130) })
	N.tree(g, 66, 0, 24, r, { h = 16, leaf = rgb(96, 190, 120) })
	N.rock(g, 80, 0, 24, r, { s = 3 })
	N.bush(g, 79, 0, -24, r, { flower = C.white })
	S.lantern(g, at(54.5, 0, 20), { h = 8 })
end

local function garden(m, r)
	local glow = { C.crystal[1], C.violet[1], PINK }
	local g = extra(m, r, 3, -20, 85, 30, 25, {
		cap = function() return rgb(166, 178, 224) end, rock = { rgb(132, 116, 176), rgb(116, 100, 160), rgb(150, 132, 192) },
		straight = function(lx, lz) return (math.abs(lx - 20) < 8 and lz < 0) or (lx > 10 and math.abs(lz) < 8) end,
		wood = rgb(176, 150, 214), wood2 = rgb(150, 122, 194), paving = { rgb(214, 204, 240), rgb(200, 188, 232) },
		from = Vector3.new(0, 0.3, 48.5), to = Vector3.new(0, 0.3, 61.5), path = { { 0, 61 }, { 0, 85 }, { -42, 85 } },
		slots = { { -14, 74.5, 180 }, { -14, 95.5, 0 }, { -31, 74.5, 180 }, { -31, 95.5, 0 } },
	})
	N.crystals(g, -44, 0, 85, r, { h = 15, n = 4, glow = C.purple })
	for k, q in { { -41, 70 }, { -42, 99 }, { -2, 100 }, { -22, 105 } } do N.crystals(g, q[1], 0, q[2], r, { h = 6 + k, n = 2, glow = glow[k % 3 + 1] }) end
	for k, q in { { -22.5, 67 }, { -36, 66 }, { -22.5, 101 }, { 5, 93 }, { -8, 66 }, { 6, 70 } } do
		N.bloom(g, q[1], 0, q[2], r, glow[k % 3 + 1])
		if k % 2 == 0 then N.bush(g, q[1] - 2.4, 0, q[2] + 1.6, r, { flower = glow[(k + 1) % 3 + 1] }) end
	end
	-- arch over the entrance
	for _, s in { -1, 1 } do
		N.oct(g, "ArchFoot", at(s * 6, 0.8, 64), 3.2, 1.6, C.stoneD, { pat = "U" })
		part(g, "ArchPost", 1.6, 10, 1.6, at(s * 6, 6, 64), C.stone, { pat = "S" })
		part(g, "ArchGem", 1.4, 2.4, 1.4, at(s * 6, 12.2, 64, 45), glow[2], { neon = true, deco = true })
	end
	part(g, "ArchBeam", 14, 1.4, 1.8, at(0, 11, 64), C.stoneD, DECO)
	part(g, "ArchLeaves", 11, 1.2, 2.6, at(0, 12.1, 64), PINK, { deco = true, pat = "S" })
end

local function castle(m, r)
	local wall, wall2, roof = rgb(196, 188, 226), rgb(150, 142, 192), rgb(74, 108, 214)
	local g = extra(m, r, 4, 50, 85, 30, 30, {
		cap = function() return C.grass end, straight = function(lx, lz) return lx < -14 and math.abs(lz) < 8 end,
		from = Vector3.new(8.5, 0.3, 85), to = Vector3.new(21.5, 0.3, 85), wood = C.stone, wood2 = wall, paving = { C.pave[1], C.pave[2] },
		path = { { 21, 85 }, { 58, 85 } }, slots = { { 31, 74.5, 180 }, { 31, 95.5, 0 }, { 48, 74.5, 180 }, { 48, 95.5, 0 } },
	})
	local c = at(66, 0, 85, 90) -- front looks at the courtyard (-X)
	part(g, "Plinth", 32, 1.6, 15, c * CFrame.new(0, 0.6, 0), wall2, { pat = "U" })
	part(g, "Keep", 17, 20, 12, c * CFrame.new(0, 11, 0.6), wall, { pat = "S" })
	part(g, "KeepBand", 18, 1.2, 13, c * CFrame.new(0, 13, 0.6), wall2, DECO)
	part(g, "KeepTop", 18.4, 1.6, 13.4, c * CFrame.new(0, 21.4, 0.6), wall2, { pat = "S" })
	for k = -1, 1 do part(g, "Merlon", 3, 2, 2, c * CFrame.new(k * 6.6, 23, -5), wall, DECO) end
	part(g, "GateFrame", 8, 9.6, 1.4, c * CFrame.new(0, 6, -5.8), wall2, DECO)
	part(g, "GateDoor", 5.8, 8, 1, c * CFrame.new(0, 5.2, -6.3), C.woodD, { deco = true, pat = "W" })
	part(g, "GateGem", 1.6, 1.6, 0.6, c * CFrame.new(0, 11.8, -6.4) * CFrame.Angles(0, 0, math.rad(45)), C.gold, { neon = true, deco = true })
	part(g, "Stair", 9, 0.9, 3, c * CFrame.new(0, 0.42, -8.8), C.stone, { pat = "S" })
	for _, s in { -1, 1 } do
		part(g, "Tower", 8, 27, 8, c * CFrame.new(s * 12.4, 13.6, -0.6), wall, { pat = "S" })
		part(g, "TowerBand", 9, 1.2, 9, c * CFrame.new(s * 12.4, 17, -0.6), wall2, DECO)
		part(g, "TowerTop", 10, 2, 10, c * CFrame.new(s * 12.4, 28, -0.6), wall2, { pat = "S" })
		N.pyramid(g, "Spire", c * CFrame.new(s * 12.4, 29, -0.6), 11, 13, roof, DECO)
		part(g, "Flag", 0.3, 2, 3.4, c * CFrame.new(s * 12.4, 43.4, -2), C.red, { deco = true, pat = "S", anim = { "Sway", 1, 2 } })
		part(g, "FlagPole", 0.5, 5, 0.5, c * CFrame.new(s * 12.4, 43, -0.4), C.goldD, DECO)
		S.window(g, c * CFrame.new(s * 12.4, 21.5, -4.6), 2.4, 4, { frame = wall2 })
		S.window(g, c * CFrame.new(s * 12.4, 9, -4.6), 2.4, 3.6, { frame = wall2 })
		S.banner(g, c * CFrame.new(s * 7.4, 0, -13), if s < 0 then C.blue else C.purple, { h = 12 })
		N.tree(g, 38 + s, 0, 85 + s * 22, r, { h = 15, leaf = LEAFY })
	end
end

-- What the defence upgrades build: palisade, then gate towers, then crystal pylons with light beams.
local function defences(m, r)
	local f1, f2, f3 = model(m.Fences, "Fence1"), model(m.Fences, "Fence2"), model(m.Fences, "Fence3")
	local function palisade(x, z, yaw, n)
		for k = 0, n - 1 do
			local c = at(x, 0, z, yaw) * CFrame.new(k * 3.3 - (n - 1) * 1.65, 0, 0)
			local h = 6.4 + (k * 7 % 3) * 0.5
			part(f1, "Log", 3, h, 1.9, c * CFrame.new(0, h / 2, 0), if k % 2 == 0 then C.wood else C.wood2, { pat = "W" })
			part(f1, "Tip", 1.9, 1.5, 3, c * CFrame.new(0, h + 0.75, 0) * CFrame.Angles(0, math.rad(90), 0), C.plank, { kind = "Wedge", deco = true })
		end
		part(f1, "Rail", n * 3.3 + 0.2, 0.8, 0.6, at(x, 0, z, yaw) * CFrame.new(0, 4.4, -1.1), C.woodD, DECO)
	end
	for _, s in { -1, 1 } do
		palisade(s * 23.5, -49, 0, 3)
		palisade(s * 38, -17.5, 90, 4)
		palisade(s * 38, 15.5, 90, 3)
		local c = at(s * 14.6, 0, -50.4)
		part(f2, "Tower", 6.4, 15, 6, c * CFrame.new(0, 7.5, 0), C.stone, { pat = "S" })
		part(f2, "TowerFoot", 7.6, 2, 7, c * CFrame.new(0, 1, 0), C.stoneD, { pat = "U" })
		part(f2, "TowerTop", 7.8, 1.6, 7.4, c * CFrame.new(0, 15.6, 0), C.stoneD, { pat = "S" })
		for _, q in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do part(f2, "Merlon", 2.2, 1.9, 2.2, c * CFrame.new(q[1] * 2.7, 17.3, q[2] * 2.5), C.stone, DECO) end
		part(f2, "Slit", 0.9, 3.4, 0.3, c * CFrame.new(0, 9.6, -3.1), C.ink, DECO)
		part(f2, "Shield", 2.8, 3.2, 0.4, c * CFrame.new(0, 5.4, -3.2), C.blue, DECO)
		part(f2, "Brazier", 2, 1.7, 2, c * CFrame.new(0, 17.2, 0), rgb(255, 140, 50), { neon = true, deco = true, anim = { "Pulse", 2, 0.15 } })
		for _, z in { -29.5, 23 } do
			local p = at(s * 38, 0, z)
			N.oct(f3, "PylonFoot", p * CFrame.new(0, 0.9, 0), 4, 1.8, C.slate, { pat = "U" })
			part(f3, "Pylon", 1.8, 9, 1.8, p * CFrame.new(0, 6, 0), C.ink, { pat = "W" })
			part(f3, "PylonGem", 2.2, 3.4, 2.2, p * at(0, 12, 0, 45), C.cyan, { neon = true, deco = true, anim = { "Pulse", 1.6, 0.12 } })
		end
		for _, y in { 9.4, 11.8 } do part(f3, "Beam", 0.4, 0.4, 52, at(s * 38, y, -3.2), C.cyan, { neon = true, deco = true, t = 0.25 }) end
	end

	local a1, a2, a3 = model(m.Alarms, "Alarm1"), model(m.Alarms, "Alarm2"), model(m.Alarms, "Alarm3")
	local b = at(32.5, 0, -35.5, 30)
	part(a1, "Post", 1.1, 9, 1.1, b * CFrame.new(0, 4.5, 0), C.wood2, { pat = "W" })
	part(a1, "Foot", 3, 1, 3, b * CFrame.new(0, 0.5, 0), C.stoneD, { pat = "U" })
	part(a1, "Arm", 4, 0.8, 0.8, b * CFrame.new(-1.6, 8.4, 0), C.woodD, DECO)
	part(a1, "Bell", 2.6, 2.4, 2.6, b * CFrame.new(-2.6, 6.4, 0), C.gold, { deco = true, pat = "S" })
	part(a1, "BellRim", 3.2, 0.6, 3.2, b * CFrame.new(-2.6, 5.1, 0), C.goldD, DECO)
	part(a1, "Clapper", 0.8, 0.8, 0.8, b * CFrame.new(-2.6, 4.6, 0), C.ink, DECO)
	local w = at(-32.5, 0, -35.5, 45)
	for _, q in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do part(a2, "Leg", 0.9, 12, 0.9, w * CFrame.new(q[1] * 2.2, 6, q[2] * 2.2), C.wood2, { pat = "W" }) end
	part(a2, "Floor", 6.4, 0.8, 6.4, w * CFrame.new(0, 11, 0), C.plank, { pat = "S" })
	part(a2, "Parapet", 6.6, 1.8, 0.6, w * CFrame.new(0, 12.4, -3), C.wood, DECO)
	part(a2, "Parapet", 0.6, 1.8, 6.6, w * CFrame.new(3, 12.4, 0), C.wood, DECO)
	part(a2, "Roof", 7.6, 1, 7.6, w * CFrame.new(0, 16.4, 0), C.red, { pat = "S" })
	part(a2, "Roof", 5, 1, 5, w * CFrame.new(0, 17.3, 0), rgb(255, 120, 110), DECO)
	for _, s in { -1, 1 } do part(a2, "Pillar", 0.7, 5, 0.7, w * CFrame.new(s * 2.7, 13.8, -s * 2.7), C.woodD, DECO) end
	part(a2, "Lamp", 1.8, 1.8, 1.8, w * CFrame.new(0, 13.4, 0), C.warm, { neon = true, deco = true })
	part(a3, "SirenBase", 3.4, 0.8, 2.6, at(0, 15.6, -51.9), C.ink, DECO)
	local siren = part(a3, "Siren", 2, 2.2, 1.4, at(0, 17, -51.9), rgb(255, 60, 70), { neon = true, deco = true, anim = { "Spin", 2.4, 1 } })
	B.light(siren, rgb(255, 70, 80), 22, 1.4)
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
	T.path(walk, "Lanes", { { -21.5, 21 }, { -21.5, -31 }, { 21.5, -31 }, { 21.5, 21 }, { -21.5, 21 } }, 7.4, y0, r, opt)
	T.path(walk, "ToHouse", { { -26, 20 }, { -26, 31 } }, 7, y0, r, { colors = opt.colors, seg = 22, overhang = 0.2 })
	N.oct(walk, "TreeRing", at(0, 0.1, 4), 29, 0.66, C.path2, { pat = "S", shadow = false })
	N.oct(walk, "TreeBed", at(0, 0.3, 4), 17, 1, C.dirt2, { pat = "U" })
	cottage(m)

	for _, name in { "Nests", "Slots", "Lands", "Fences", "Alarms" } do model(m, name, "Folder") end
	local i = 0
	for _, z in { -23.5, -9.5, 10.5 } do
		for _, x in { -31, 31 } do
			i += 1
			pedestal(m, i, at(x, 0, z, if x < 0 then -90 else 90))
		end
	end
	orchard(m, r)
	pond(m, r)
	garden(m, r)
	castle(m, r)
	for k, x in { -14, 14 } do pedestal(m, 22 + k, at(x, 0, -41, 0), true) end
	defences(m, r)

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
	local kb = part(m, "KudosBox", 3, 2.6, 2.4, at(-23, 3.6, -45, 0), rgb(255, 120, 160), { pat = "S" })
	B.text(kb, "sign_kudos")
	part(m, "KudosPost", 1, 2.6, 1, at(-23, 1.3, -45), C.wood2, { pat = "W" })
	part(m, "KudosLid", 3.5, 0.8, 2.9, at(-23, 5.2, -45), C.white, DECO)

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

	S.fence(m, { 28, 47 }, { 36, 38 }, 0, r, { gap = 12 })
	S.fence(m, { 9, 48.6 }, { 28, 48.6 }, 0, r, { gap = 20 })

	local d = model(m, "Dressing")
	N.rock(d, 25, 0, 44, r, { s = 3 })
	N.bush(d, 9, 0, 30, r, { flower = C.gold })
	S.lantern(d, at(10, 0, -26), { h = 8, light = false })
	S.lantern(d, at(-14.5, 0, 15), { h = 8, light = true })

	local decor = model(m, "Decor", "Folder")
	for k, q in { { -24, -38.5, 180 }, { 24, -38.5, 180 }, { 14, 39, 0 }, { -13, 26, 0 }, { 33, 24, 0 }, { 33, 33, 0 } } do
		B.ghost(decor, "Decor" .. k, 1, 1, 1, at(q[1], 0, q[2], 0))
	end
	local sh = model(m, "Shield")
	part(sh, "Dome", 236, 236, 236, at(0, 6, 25), rgb(110, 210, 255), { kind = "Ball", field = true, deco = true, t = 0.55, shadow = false })
	return m
end
