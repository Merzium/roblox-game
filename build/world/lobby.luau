-- The Threshold: a plaza round the Eclipse Well and the floating title, shop row, Worlds terrace, trade circle, eight bridges to the player islands.
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local M = require("../lib/mythic")
local T = require("../lib/terrain")
local P = require("../lib/props")
local Common = require("./common")
local X = require("./explore")
local title = require("../lib/title")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, face, C, rgb = B.part, B.model, B.at, B.face, B.C, B.rgb
local DECO = { deco = true, pat = "U" }

local ORIGIN = Vector3.new(0, 0, 0)
local TERRACE = 5
local LAMP = rgb(255, 196, 107)
local MEET = 250 -- the player island's own bridge starts at this distance from the centre

local function polar(a, r) return math.sin(math.rad(a)) * r, math.cos(math.rad(a)) * r end
local function roadDist(x, z)
	local best = 999
	for k = 0, 7 do
		local sx, sz = polar(22.5 + k * 45, 1)
		if x * sx + z * sz > 0 then best = math.min(best, math.abs(x * sz - z * sx)) end
	end
	return best
end

local function height(x, z)
	local r = math.sqrt(x * x + z * z)
	local road = roadDist(x, z)
	local edge = 146 + B.noise(x, z, 34, 3) * 9
	if road < 11 then edge = 149 end
	if z > 100 and math.abs(x) < 56 then edge = 156 end
	if r > edge then return nil end
	if road < 10 then return 0 end
	if z < -88 and math.abs(x) < 46 then -- Worlds terrace and the cliff behind it
		if z < -130 then
			local n = B.noise(x, z, 20, 9) * 3
			if math.abs(x) < 6 and z > -138 then return TERRACE end -- a hollow behind the great fall
			if math.abs(x) < 15 then return 27 end
			return if math.abs(x) + n < 30 then 21 else 14
		end
		return TERRACE
	end
	if z > 100 and math.abs(x) < 48 then -- south hill hiding the secret portal
		if z > 137 then return 0 end
		local n = B.noise(x, z, 22, 5) * 5
		return if r > 120 + n and math.abs(x) < 32 then 11 elseif r > 110 + n then 5.5 else 0
	end
	local n = B.noise(x, z, 26, 11) * 7
	if r > 134 + n and road > 18 then return 12 end
	if r > 118 + n then return 5.5 end
	return 0
end

local function plaza(m, r)
	local p = model(m, "Plaza")
	local bands = { { 13, 21, 16 }, { 21, 29, 16 }, { 29, 37, 24 }, { 37, 45, 24 } }
	for q, b in bands do
		local n = b[3]
		for k = 0, n - 1 do
			local w = 2 * b[2] * math.tan(math.pi / n) + 0.1
			local cf = at(0, 0, 0, (k + (q % 2) * 0.5) * 360 / n)
			local col = if q == 4 and k % 3 == 0 then C.curb else C.pave[(k * 2 + q) % 3 + 1]
			part(p, "Paver", w, 1, b[2] - b[1] - 0.12, cf * CFrame.new(0, -0.2 + (k % 2) * 0.05 + q * 0.012, -(b[1] + b[2]) / 2), col, { pat = "S", shadow = false })
		end
	end
	for k = 0, 15 do -- planters and lanterns between the exits
		local a = 11.25 + k * 22.5
		local x, z = polar(a, 47.5)
		local cf = face(x, 0, z, 0, 0)
		if k % 2 == 0 then P.place(p, "UmbralLantern", cf, 1.1, { light = if k % 4 == 0 then { LAMP, 20, 1.2 } else nil }) else
			local pl = model(p, "Planter")
			part(pl, "Box", 6, 1.8, 3.4, cf * CFrame.new(0, 0.9, 0), C.curb, { pat = "W" })
			part(pl, "Rim", 6.6, 0.5, 4, cf * CFrame.new(0, 1.9, 0), C.stone, { pat = "S" })
			part(pl, "Hedge", 5.4, 1.6, 2.8, cf * CFrame.new(0, 2.7, 0), C.leaf[k % 4 + 1], DECO)
			for q = -1, 1, 2 do N.flower(pl, cf * CFrame.new(q * 1.4, 3.5, q * 0.3), r.pick({ C.pink[1], C.gold, C.white }), 1) end
		end
	end
end

local function fountain(m, r)
	local f = model(m, "Fountain")
	for k = 0, 7 do
		local cf = at(0, 0, 0, k * 45)
		part(f, "Basin", 10.9, 2.6, 1.8, cf * CFrame.new(0, 1.3 + (k % 2) * 0.02, -12.2), C.stone, { pat = "U" })
		part(f, "Rim", 11.7, 0.6, 2.8, cf * CFrame.new(0, 2.8 + (k % 2) * 0.03, -12.3), C.curb, { pat = "S" })
		part(f, "GlowStrip", 9.4, 0.4, 0.3, cf * CFrame.new(0, 1.5, -13.12), C.cyan, { neon = true, deco = true })
		if k % 2 == 0 then
			part(f, "Jet", 0.9, 7, 0.9, cf * CFrame.new(0, 4.6, -6.4) * CFrame.Angles(math.rad(-30), 0, 0), C.gold, { deco = true, neon = true, t = 0.15, anim = { "Pulse", 1.4, 0.2 } })
			part(f, "JetFoot", 2, 0.9, 2, cf * at(0, 2, -9, 15), C.stoneD, DECO)
		else
			N.crystal(f, cf * CFrame.new(0, 1, -9.4) * CFrame.Angles(math.rad(15), math.rad(45), 0), 1.3, 4.4, C.crystal[k % 3 + 1], { deco = true, pat = "N" })
		end
	end
	part(f, "Water", 22.6, 1.6, 22.6, at(0, 0.9, 0), rgb(70, 60, 150), { pat = "N", t = 0.15, deco = true })
	part(f, "Bed", 21, 0.6, 21, at(0, 0.4, 0, 45), rgb(40, 30, 84), DECO)
	N.oct(f, "Pedestal", at(0, 1.6, 0), 10, 2.6, C.stoneD, { pat = "U" })
	N.oct(f, "Pedestal", at(0, 3.4, 0), 7, 1.4, C.stone, { pat = "S" })
	M.eclipse(f, at(0, 11, 0), 4.6, { name = "EclipseHeart", streaming = "Persistent", n = 14, color = C.gold, color2 = rgb(255, 236, 180) })
	M.halo(f, at(0, 11, 0), 9.4, 14, C.stone, { tilt = 18, w = 1.3, d = 1.6, gaps = { [3] = true, [8] = true }, color2 = C.stoneD, opts = { deco = true, pat = "S" }, speed = 0.2 })
	M.halo(f, at(0, 11, 0), 7.4, 12, C.cyan, { tilt = -14, w = 0.5, d = 0.6, gaps = { [2] = true, [6] = true, [7] = true }, speed = -0.35 })
	B.light(part(f, "WellLight", 3, 0.6, 3, at(0, 4.4, 0, 45), C.warm, { neon = true, deco = true }), C.warm, 40, 1.6)
	-- light pouring up through the title
	local beam = model(m, "SkyBeam", "Model", "Persistent")
	beam.PrimaryPart = part(beam, "Beam", 3, 190, 3, at(0, 150, 0, 45), rgb(255, 232, 178), { neon = true, deco = true, t = 0.45, anim = { "Pulse", 0.6, 0.15 } })
	part(beam, "Beam", 8, 188, 8, at(0, 150, 0), C.gold, { neon = true, deco = true, t = 0.88 })
end

local function roads(m, r)
	local p = model(m, "Roads")
	for k = 0, 7 do
		local a = 22.5 + k * 45
		local x0, z0 = polar(a, 43)
		local x1, z1 = polar(a, 148)
		T.path(p, "Road" .. k + 1, { { x0, z0 }, { x1, z1 } }, 12.5, function() return 0 end, r, { colors = C.pave, seg = 12, edge = { C.curb, C.stone } })
	end
	for _, q in { { 270, 86, 15 }, { 90, 84, 15 }, { 315, 78, 13 }, { 45, 80, 13 }, { 135, 78, 13 }, { 225, 78, 13 }, { 180, 82, 17 }, { 0, 70, 17 } } do
		local x0, z0 = polar(q[1], 43)
		local x1, z1 = polar(q[1], q[2])
		T.path(p, "Avenue", { { x0, z0 }, { x1, z1 } }, q[3], function() return 0.02 end, r, { colors = { C.path, C.path2 }, seg = 8, edge = { C.curb } })
	end
end

local function bridges(m, r)
	local g = model(m, "Bridges")
	local hue = { C.red, C.gold, rgb(62, 213, 152), C.cyan, C.blue, C.purple, C.cream, rgb(255, 140, 60) }
	for k = 0, 7 do
		local a = 22.5 + k * 45
		local x0, z0 = polar(a, 146.5)
		local x1, z1 = polar(a, MEET)
		local b = model(g, "BridgeTo" .. k + 1)
		S.bridge(b, Vector3.new(x0, 0.3, z0), Vector3.new(x1, 0.3, z1), r, { width = 12, rise = 0, plank = 8, bays = 6, name = "Deck" })
		local hx, hz = polar(a, 144)
		local head = face(hx, 0, hz, 0, 0)
		for _, s in { -1, 1 } do
			local gate = model(b, "GatePost")
			local c = head * CFrame.new(s * 8.4, 0, 0)
			part(gate, "Foot", 3.4, 2, 3.4, c * CFrame.new(0, 1, 0), C.stoneD, { pat = "U" })
			part(gate, "Post", 1.8, 11, 1.8, c * CFrame.new(0, 6.5, 0), C.wood2, { pat = "W" })
			part(gate, "Cap", 2.8, 0.8, 2.8, c * CFrame.new(0, 12.2, 0), C.woodD, DECO)
			part(gate, "Flag", 0.3, 5, 2.8, c * CFrame.new(-s * 1.1, 8.6, -0.2), hue[k + 1], { deco = true, pat = "S", anim = { "Sway", 0.9, 2 } })
			part(gate, "Lamp", 1.4, 1.5, 1.4, c * CFrame.new(0, 13.3, 0), C.warm, { neon = true, deco = true })
		end
		part(b, "GateBeam", 20, 1.3, 1.4, head * CFrame.new(0, 11, 0), C.wood, { pat = "W" })
		part(b, "GateBeam", 14, 1, 1.2, head * CFrame.new(0, 12.2, 0), C.wood2, { pat = "W", deco = true })
		-- a stepping islet carries the middle of the bridge
		local ix, iz = polar(a, 198)
		N.islet(b, "MidIslet", ix, -1.35, iz, 25, r, { yaw = a + 15 }, function(im, cf)
			for _, s in { -1, 1 } do part(im, "Pier", 2.6, 1.6, 9, face(ix, 0, iz, 0, 0) * CFrame.new(s * 4.4, -0.96, 0), C.stoneD, { pat = "U", deco = true }) end
			local sx, sz = polar(a + (if k % 2 == 0 then 2.9 else -2.9), 198)
			if k % 3 == 0 then N.crystals(im, sx, -1.35, sz, r, { h = 7 }) else P.put(im, "UmbralTree", sx, -1.35, sz, k * 45, 0.8) end
		end)
	end
end

local function shops(m, r)
	local g = model(m, "Shops")
	local gold = { G = C.gold, D = C.goldD }
	-- zones: the cartographer, with a slow orrery on the roof
	local x, z = polar(270, 90)
	local cf = face(x, 0, z, 0, 0)
	local sh = S.shop(g, "ZoneShop", cf, { w = 27, signKey = "sign_shop", subKey = "sign_shop_sub", panel_id = "map", icon = { rows = S.icons.eye, colors = { G = C.cyan, D = C.ink }, px = 0.8 }, wall = rgb(92, 132, 146), roof = rgb(34, 78, 96), roof2 = rgb(48, 98, 112), stripe1 = rgb(44, 150, 160), goods = { C.cyan, C.red, C.gold, C.violet[1], C.cream } })
	local orr = cf * CFrame.new(-8.6, 26, 8.4)
	part(sh, "OrreryMast", 0.8, 9, 0.8, cf * CFrame.new(-8.6, 20.5, 8.4), C.gold, DECO)
	part(sh, "OrreryWorld", 4.4, 4.4, 4.4, orr, rgb(58, 150, 160), { kind = "Ball", deco = true, pat = "N" })
	M.halo(sh, orr, 4.2, 10, C.gold, { tilt = 24, w = 0.5, d = 0.7 })
	for k = 0, 2 do S.crate(g, cf * at(-16.5 - (k % 2) * 0.4, 0, -4 + k * 4, k * 15), 3, C.wood, ({ C.red, C.cyan, C.gold })[k + 1]) end
	S.barrel(g, cf * CFrame.new(16.4, 0, -3.6), 1.1)
	S.barrel(g, cf * CFrame.new(17.4, 0, 0.2), 0.9, C.plank)

	-- rebirth: a shrine to the ash, beside a giant hourglass
	x, z = polar(315, 88)
	cf = face(x, 0, z, 0, 0)
	S.shop(g, "RebirthStall", cf, { w = 24, h = 10.5, signKey = "sign_rebirth", subKey = "sign_rebirth_sub", panel_id = "rebirth", icon = { rows = S.icons.flame, colors = { G = C.red, D = C.gold }, px = 0.75 }, wall = rgb(150, 92, 104), roof = rgb(120, 30, 58), roof2 = rgb(150, 44, 66), stripe1 = C.red, stripe2 = rgb(74, 24, 50), goods = { rgb(255, 150, 60), C.red, C.cream, C.gold }, inside = rgb(196, 80, 74) })
	local hour = model(g, "Hourglass")
	local hc = cf * at(-19, 0, -4, 30)
	N.oct(hour, "Foot", hc * CFrame.new(0, 0.6, 0), 7, 1.2, C.stoneD, { pat = "U" })
	N.oct(hour, "Lid", hc * CFrame.new(0, 12.4, 0), 7, 1.2, C.stoneD, { pat = "U" })
	N.pyramid(hour, "Glass", hc * CFrame.new(0, 1.2, 0), 5, 5.8, rgb(190, 226, 240), { deco = true, pat = "N", t = 0.35 })
	N.pyramid(hour, "Glass", hc * CFrame.new(0, 11.8, 0) * CFrame.Angles(math.pi, 0, 0), 5, 5.8, rgb(190, 226, 240), { deco = true, pat = "N", t = 0.35 })
	N.pyramid(hour, "Ash", hc * CFrame.new(0, 1.22, 0), 3.6, 2.6, rgb(255, 150, 60), { deco = true, neon = true })
	part(hour, "Fall", 0.4, 5, 0.4, hc * CFrame.new(0, 5.6, 0), rgb(255, 180, 90), { deco = true, neon = true })
	for k = 0, 3 do part(hour, "Post", 0.8, 11, 0.8, hc * at(0, 6.5, 0, k * 90 + 45) * CFrame.new(0, 0, -3), C.gold, DECO) end

	-- boutique: the mask maker's tower
	x, z = polar(225, 88)
	cf = face(x, 0, z, 0, 0)
	local plum = rgb(84, 42, 110)
	local bo = S.shop(g, "Boutique", cf, { w = 23, h = 13, signKey = "sign_cosmetics", subKey = "sign_cosmetics_sub", panel_id = "cosmetics", icon = { rows = S.icons.mask, colors = { G = C.cream, D = C.red }, px = 0.8 }, wall = rgb(146, 108, 180), roof = plum, roof2 = rgb(104, 56, 134), stripe1 = C.violet[1], stripe2 = plum, frame = C.ink, counter = rgb(120, 74, 150), panel = plum })
	local tower = model(bo, "Tower")
	part(tower, "Shaft", 9, 27, 9, cf * CFrame.new(-13, 13.5, 11), rgb(130, 94, 164), { pat = "S" })
	part(tower, "Band", 10, 1.2, 10, cf * CFrame.new(-13, 14, 11), C.gold, DECO)
	part(tower, "Band", 10.4, 1.4, 10.4, cf * CFrame.new(-13, 26.6, 11), C.gold, DECO)
	N.pyramid(tower, "Spire", cf * CFrame.new(-13, 27.2, 11), 12, 16, plum, DECO)
	M.halo(tower, cf * CFrame.new(-13, 38, 11), 5, 12, C.violet[3], { tilt = 14, gaps = { [4] = true } })
	S.window(tower, cf * CFrame.new(-13, 19.5, 6.5), 3.4, 5, { frame = C.ink, pane = C.violet[3] })
	S.window(tower, cf * CFrame.new(-17.5, 19.5, 11) * CFrame.Angles(0, math.rad(90), 0), 3.4, 5, { frame = C.ink, pane = C.violet[3] })

	-- workshop: a forge that burns with something older than coal
	x, z = polar(135, 88)
	cf = face(x, 0, z, 0, 0)
	local wo = S.shop(g, "Workshop", cf, { w = 25, signKey = "sign_upgrades", subKey = "sign_upgrades_sub", panel_id = "upgrades", icon = { rows = S.icons.hammer, colors = { G = C.cream, D = C.gold }, px = 0.8 }, wall = rgb(120, 104, 130), roof = rgb(120, 62, 44), roof2 = rgb(148, 80, 52), stripe1 = rgb(255, 150, 60), stripe2 = rgb(84, 40, 44), inside = rgb(230, 120, 60), goods = { C.stone, C.gold, C.cyan, C.red } })
	part(wo, "Forge", 7, 20, 7, cf * CFrame.new(15.4, 10, 9), C.slate, { pat = "U" })
	part(wo, "Forge", 5, 6, 5, cf * CFrame.new(15.4, 22.6, 9), C.stoneD, { pat = "U" })
	part(wo, "Forge", 6, 1, 6, cf * CFrame.new(15.4, 25.8, 9), C.gold, DECO)
	part(wo, "ForgeFire", 3, 3.4, 3, cf * at(15.4, 27.8, 9, 45), rgb(255, 140, 50), { neon = true, deco = true, anim = { "Pulse", 2, 0.15 } })
	part(wo, "Hearth", 3.8, 3.4, 0.6, cf * CFrame.new(15.4, 3, 5.4), rgb(255, 140, 50), { neon = true, deco = true })
	part(wo, "HearthArch", 5.4, 1, 1, cf * CFrame.new(15.4, 5.2, 5.2), C.gold, DECO)
	local an = model(g, "Anvil")
	local ac = cf * at(17.4, 0, -4, 15)
	part(an, "Stump", 3, 2, 3, ac * CFrame.new(0, 1, 0), C.wood, { pat = "W" })
	part(an, "Waist", 1.6, 1, 1.4, ac * CFrame.new(0, 2.4, 0), C.slate, DECO)
	part(an, "Face", 4, 1.2, 1.8, ac * CFrame.new(0, 3.4, 0), C.ink, DECO)
	part(an, "Horn", 1.2, 0.9, 1.6, ac * CFrame.new(2.5, 3.4, 0) * CFrame.Angles(0, math.rad(-90), 0), C.ink, { deco = true, kind = "Wedge" })

	-- rankings kiosk and quest board share the east side
	cf = face(88, 0, -13, 20, 0)
	local ra = model(g, "Rankings", "Model", "Atomic")
	part(ra, "Plinth", 24, 1, 15, cf * CFrame.new(0, 0.5, 3), C.stoneD, { pat = "U" })
	part(ra, "Plinth", 21, 1, 12, cf * CFrame.new(0, 1.4, 3.6), C.stone, { pat = "S" })
	part(ra, "Step", 9, 1, 2.6, cf * CFrame.new(0, 0.44, -5.2), C.stone, { pat = "S" })
	part(ra, "Back", 18, 12, 1.4, cf * CFrame.new(0, 7.9, 8), rgb(96, 84, 128), { pat = "S" })
	part(ra, "Lit", 15.6, 8, 0.4, cf * CFrame.new(0, 7, 7.2), rgb(255, 196, 104), { neon = true, deco = true })
	for q = -1, 1 do
		part(ra, "Board", 4.6, 7, 0.5, cf * CFrame.new(q * 5.2, 7, 6.8), C.woodD, DECO)
		for row = 0, 3 do part(ra, "Row", 3.4, 0.7, 0.3, cf * CFrame.new(q * 5.2, 9 - row * 1.3, 6.5), if row == 0 then C.gold else C.cream, { deco = true, pat = "N", neon = row == 0 }) end
	end
	for _, s in { -1, 1 } do
		for _, zz in { -1, 8 } do part(ra, "Post", 1.8, 13, 1.8, cf * CFrame.new(s * 9.6, 8.4, zz), C.woodD, { pat = "W" }) end
		part(ra, "Beam", 1.5, 1.2, 10, cf * CFrame.new(s * 9.6, 14.2, 3.5), C.wood2, DECO)
		S.banner(g, cf * CFrame.new(s * 15, 0, -2), if s < 0 then C.red else C.blue, { h = 16 })
	end
	S.roof(ra, cf * CFrame.new(0, 14.9, 3.5), 21, 11, 4, C.slate, C.stoneD, { ridge = C.gold })
	S.sign(ra, cf * CFrame.new(0, 16.6, -3.4), 15, 4, "sign_boards", { frame = C.gold, color = C.ink })
	S.pixels(ra, "Icon", cf * CFrame.new(0, 24, -3.4), S.icons.trophy, 0.85, 0.9, gold)
	for q, p in { { 0, 2.6, C.gold }, { 4, 1.7, rgb(214, 220, 236) }, { -4, 1.1, rgb(222, 140, 90) } } do
		part(ra, "Podium", 3.8, p[2], 3.4, cf * CFrame.new(p[1], 1.9 + p[2] / 2, 3.4 + q * 0.02), C.stoneD, { pat = "S" })
		part(ra, "PodiumTop", 3.9, 0.4, 3.5, cf * CFrame.new(p[1], 2 + p[2], 3.4), p[3], { pat = "S" })
	end
	ra.PrimaryPart = B.ghost(ra, "Stand_boards", 18, 6, 6, cf * CFrame.new(0, 4.6, -1.6), { tag = "Stand", attr = { Panel = "boards" } })

	cf = face(84, 0, 18, 10, 6)
	local qu = model(g, "Quests", "Model", "Atomic")
	part(qu, "Plinth", 15, 0.8, 7, cf * CFrame.new(0, 0.4, 0), C.stone, { pat = "S" })
	for _, s in { -1, 1 } do part(qu, "Post", 1.5, 12, 1.5, cf * CFrame.new(s * 6.4, 6.4, 0.6), C.wood2, { pat = "W" }) end
	part(qu, "Board", 13, 7, 0.9, cf * CFrame.new(0, 6, 0.6), C.wood, { pat = "S" })
	for _, s in { -1, 1 } do part(qu, "Trim", 13.4, 0.8, 1.3, cf * CFrame.new(0, 6 + s * 3.5, 0.6), C.woodD, DECO) end
	for k, q in { { -4, 7, -15, 2.6, 3.2 }, { -0.8, 6.6, 0, 2.8, 3.6 }, { 2.4, 7.2, 15, 2.4, 2.8 }, { 4.6, 5, 0, 2.2, 2.6 }, { -3.6, 4, 15, 2.2, 1.8 } } do
		part(qu, "Note", q[4], q[5], 0.2, cf * CFrame.new(q[1], q[2], 0.06 - k * 0.03) * CFrame.Angles(0, 0, math.rad(q[3])), if k % 2 == 0 then C.cream else C.white, { deco = true, pat = "N" })
		part(qu, "Pin", 0.4, 0.4, 0.3, cf * CFrame.new(q[1], q[2] + q[5] / 2 - 0.4, -0.16), C.red, { deco = true })
	end
	S.roof(qu, cf * CFrame.new(0, 12.2, 0.6), 14, 4, 2, rgb(38, 96, 92), rgb(52, 118, 108), { ridge = C.gold })
	S.sign(qu, cf * CFrame.new(0, 12.2, -2.6), 10, 2.6, "sign_quests", { frame = C.gold, color = rgb(24, 66, 66) })
	S.pixels(qu, "Icon", cf * CFrame.new(0, 18, -1.6), S.icons.scroll, 0.62, 0.8, { G = C.cream, D = C.goldD })
	P.place(g, "UmbralLantern", cf * CFrame.new(9.6, 0, -1), 0.95, { light = { LAMP, 18, 1.1 } })
	qu.PrimaryPart = B.ghost(qu, "Stand_quests", 12, 6, 5, cf * CFrame.new(0, 3.8, -2.8), { tag = "Stand", attr = { Panel = "quests" } })
end

local function trade(m, r)
	local x, z = polar(45, 92)
	local cf = face(x, 0, z, 0, 0)
	local g = model(m, "TradeCircle", "Model", "Atomic")
	N.oct(g, "Floor", cf * CFrame.new(0, 0.3, 0), 38, 0.8, C.stoneD, { pat = "S" })
	N.oct(g, "Floor", cf * CFrame.new(0, 0.9, 0), 28, 0.8, C.stone, { pat = "S" })
	for k = 0, 7 do
		part(g, "Ring", 7.6, 0.3, 0.7, cf * CFrame.Angles(0, math.rad(k * 45), 0) * CFrame.new(0, 1.35, -9.2), C.cyan, { neon = true, deco = true })
		part(g, "Ring", 13.6, 0.3, 0.8, cf * CFrame.Angles(0, math.rad(k * 45), 0) * CFrame.new(0, 0.75, -16.4), C.gold, { neon = true, deco = true })
	end
	for _, s in { -1, 1 } do
		local p = model(g, if s < 0 then "PedestalA" else "PedestalB")
		local c = cf * CFrame.new(s * 10.6, 1.2, 1)
		N.oct(p, "Base", c * CFrame.new(0, 0.7, 0), 7, 1.4, C.stoneD, { pat = "U" })
		N.oct(p, "Glow", c * CFrame.new(0, 1.7, 0), 6.3, 0.5, C.cyan, { neon = true, deco = true })
		N.oct(p, "Top", c * CFrame.new(0, 2.4, 0), 6.6, 1, C.stone, { pat = "S" })
		S.sign(p, c * CFrame.new(0, 1.1, -4), 4.6, 1.3, if s > 0 then "sign_trade_you" else "sign_trade_them", { frame = C.ink, color = C.slate })
		local l = cf * CFrame.new(s * 11, 1, 12)
		local pil = model(g, "TradePillar")
		part(pil, "Foot", 4, 2, 4, l * CFrame.new(0, 1, 0), C.stoneD, { pat = "U" })
		part(pil, "Shaft", 2.6, 11, 2.6, l * CFrame.new(0, 7, 0), C.stone, { pat = "S" })
		part(pil, "Cap", 4.4, 1.2, 4.4, l * CFrame.new(0, 13, 0), C.stoneD, DECO)
		local gl = part(pil, "Lamp", 2.4, 2.8, 2.4, l * CFrame.new(0, 15, 0), if s < 0 then C.warm else C.violet[3], { neon = true, deco = true })
		part(pil, "Hood", 4, 0.8, 4, l * CFrame.new(0, 16.8, 0), C.stoneD, DECO)
		B.light(gl, gl.Color, 20, 1.2)
	end
	-- the two chasing arrows
	local ar = model(g, "Arrows")
	local up = { "........B...", "........BB..", "..BBBBBBBBB.", ".BBBBBBBBBBB", "BBB.....BBB.", "BB......BB..", "BB......B..." }
	S.pixels(ar, "Blue", cf * CFrame.new(0, 12.6, 3), up, 0.95, 0.9, { B = rgb(84, 206, 255) })
	S.pixels(ar, "Gold", cf * CFrame.new(0, 6.6, 3) * CFrame.Angles(0, 0, math.rad(180)), up, 0.95, 0.9, { B = C.gold })
	S.sign(g, cf * CFrame.new(0, 18.6, 4), 15, 3.4, "sign_trade", { frame = C.gold, color = rgb(84, 42, 110) })
	for _, s in { -1, 1 } do part(g, "SignPost", 1.2, 19, 1.2, cf * CFrame.new(s * 6.4, 10, 5.2), C.woodD, { pat = "W" }) end
	g.PrimaryPart = B.ghost(g, "Stand_trade", 12, 6, 12, cf * CFrame.new(0, 4.3, -2), { tag = "Stand", attr = { Panel = "trade" } })
	for k, q in { { -21, 6, 21 }, { 21, 7, 23 }, { -15, 19, 19 }, { 15, 20, 22 } } do
		local p = cf * CFrame.new(q[1], 0, q[2])
		P.put(m, "UmbralTree", p.Position.X, 0, p.Position.Z, k * 75, q[3] / 18)
	end
end

local function worlds(m, r)
	local g = model(m, "Worlds")
	-- grand stair with side planters
	T.stairs(g, at(0, 0, -78.8), 22, TERRACE + 0.3, C.pave[1], { color2 = C.pave[2], cheek = C.stoneD, run = 1.9 })
	for _, s in { -1, 1 } do
		local w = model(g, "RetainingWall")
		part(w, "Wall", 21, TERRACE + 1.6, 2.4, at(s * 23.6, (TERRACE + 1.6) / 2, -88.6), C.stone, { pat = "U" })
		part(w, "Coping", 21.6, 0.7, 3.2, at(s * 23.6, TERRACE + 1.8, -88.6), C.stoneD, { pat = "S" })
		for k = 0, 2 do part(w, "Inset", 3.6, 2.4, 0.5, at(s * (16.4 + k * 6.8), 2.8, -87.3), C.pave[1], DECO) end
		S.banner(g, face(s * 23.5, TERRACE, -93, s * 23.5, 0), C.purple, { h = 13 })
		P.put(g, "UmbralStatue", s * 40, TERRACE, -99, 180 + s * 20, 2, { streaming = "Persistent" })
	end
	-- the landmark: the gate of the Threshold at the head of the stair
	P.put(g, "UmbralGate", 0, TERRACE + 0.3, -95.6, 180, 1.6, { streaming = "Persistent", light = { LAMP, 50, 1.8 } })
	S.sign(g, at(0, 27.6, -91.6, 180), 13, 3.8, "sign_worlds", { frame = C.gold, color = C.ink })
	-- terrace floor
	local fl = model(g, "Floor")
	for k = 0, 8 do
		for q = 0, 2 do
			local w = 7.4
			part(fl, "Tile", w - 0.1 - (k + q) % 2 * 0.2, 0.6, 9, at((k - 4) * w, TERRACE + 0.02 + ((k + q) % 2) * 0.05, -96 - q * 9.1), C.pave[(k * 2 + q) % 3 + 1], { pat = "S", shadow = false })
		end
	end
	local gate = {
		{ to = "forest", style = "ruin", x = -29, z = -112, yaw = 180 - 15, color = rgb(50, 190, 150), color2 = rgb(200, 255, 214), key = "sign_to_forest", stone = rgb(134, 150, 140), stoneD = rgb(78, 104, 98) },
		{ to = "desert", style = "infernal", x = -10.6, z = -118, yaw = 180, color = rgb(255, 92, 40), color2 = rgb(255, 214, 120), key = "sign_to_desert", stone = rgb(104, 66, 76), stoneD = rgb(62, 38, 52) },
		{ to = "frost", style = "celestial", x = 10.6, z = -118, yaw = 180, color = rgb(110, 190, 255), color2 = rgb(255, 244, 206), key = "sign_to_frost", stone = rgb(226, 222, 240), stoneD = rgb(150, 150, 194) },
		{ to = "arena", style = "eclipse", x = 29, z = -112, yaw = 180 + 15, color = rgb(160, 24, 60), color2 = rgb(255, 178, 92), key = "sign_to_arena", stone = C.slate, stoneD = C.ink },
	}
	for _, p in gate do
		S.portal(g, at(p.x, TERRACE, p.z, p.yaw), { to = p.to, style = p.style, r = 4.9, color = p.color, color2 = p.color2, signKey = p.key, stone = p.stone, stoneD = p.stoneD, signColor = p.stoneD })
	end
	-- waterfalls down the back cliff into a pool behind the portals
	N.waterfall(g, at(0, 27.4, -128.6, 180), 13, 22, r, { streaks = 6 })
	part(g, "HollowRoof", 12.6, 11, 9, at(0, 21.52, -134), rgb(96, 84, 128), { pat = "R" })
	B.light(part(g, "HollowGlow", 6, 0.6, 0.6, at(0, 13, -137.6), C.cyan, { neon = true, deco = true }), C.cyan, 22, 1.6)
	N.waterfall(g, at(-22, 21.4, -128.8, 180), 5, 16, r)
	N.waterfall(g, at(22, 21.4, -128.8, 180), 5, 16, r)
	part(g, "Pool", 62, 0.5, 4.6, at(0, TERRACE + 0.3, -127), C.water, { pat = "N", t = 0.15, deco = true })
	part(g, "PoolEdge", 64, 1.3, 1.4, at(0, TERRACE + 0.5, -124.4), C.stone, { pat = "U" })
end

return function(map)
	local r = B.rng(11)
	local m = model(map, "Lobby")
	local land = T.land(m, {
		center = ORIGIN, half = 162, cell = 6, seed = 5, height = height, cap = function(x, z) return if B.noise(x, z, 52, 7) > 0.25 then C.grass3 else C.grass end, coarse = 38, slope = 19, depth = 78, body = 13,
		noEdge = function(x, z, hi, lo)
			if lo and z < -86 and z > -93 and math.abs(x) < 34 then return true end -- retaining wall instead of rock
			return hi == 0 and not lo and roadDist(x, z) < 9 and x * x + z * z > 140 ^ 2
		end,
	})
	plaza(m, r)
	fountain(m, r)
	title(m, at(0, 38, 0, 180), r)
	roads(m, r)
	bridges(m, r)
	shops(m, r)
	trade(m, r)
	worlds(m, r)

	local sp = roblox.Instance.new("SpawnLocation")
	for k, x in { -9, 0, 9 } do
		local s = if k == 1 then sp else roblox.Instance.new("SpawnLocation")
		s.Name = "Spawn" .. k
		s.Size = Vector3.new(7, 0.5, 7)
		s.CFrame = at(x, 0.42 + k * 0.004, 60)
		s.Anchored, s.Neutral, s.Duration = true, true, 0
		s.Color = C.crystal[2]
		s.Material = roblox.Enum.Material.Plastic
		s.TopSurface = roblox.Enum.SurfaceType.Studs
		s.Parent = m
		part(m, "SpawnTrim", 8, 0.42, 8, at(x, 0.3, 60), C.curb, { pat = "W", shadow = false })
	end

	-- secret portal, on a ledge behind the south hill
	local sec = model(m, "SecretLedge")
	S.portal(sec, at(0, 0, 141.5, 180), { to = "secret", style = "void", r = 4.4, color = rgb(92, 60, 220), color2 = rgb(214, 246, 255), signKey = "sign_to_secret", stone = rgb(74, 64, 112), stoneD = rgb(40, 32, 66) })
	for _, s in { -1, 1 } do
		P.put(sec, "UmbralTree", s * 37, 0, 141, s * 60, 1.4)
		N.bush(sec, s * 30, 0, 151, r, { s = 5 })
		N.bush(sec, s * 43, 0, 148, r, { s = 5.4 })
		N.crystals(sec, s * 12.5, 0, 144, r, { h = 6, colors = { C.violet[1], C.crystal[2] } })
	end

	---------------------------------------------------------------- exploring
	local ex = model(m, "Explore")
	local rock = { cap = C.grass3, rock = { rgb(112, 98, 140), rgb(96, 84, 126) } }
	local found = {}
	local function ground(x, z) return assert(land.y(x, z), `no ground at {x}, {z}`) end
	local function chest(x, z, yaw, y) X.chest(ex, x, y or ground(x, z), z, yaw) table.insert(found, { x, z, 12 }) end
	X.fragment(ex, "lobby1", 0, TERRACE, -134) -- behind the great fall
	-- under a bridge: steps down from its islet to a rock nobody sees from above
	local bx, bz = polar(67.5, 198)
	local side = face(bx, 0, bz, 0, 0)
	local s1, s2 = (side * CFrame.new(17, 0, 0)).Position, (side * CFrame.new(13, 0, -13)).Position
	X.drift(ex, s1.X, -5.6, s1.Z, 6.5, rock)
	X.fragment(ex, "lobby2", s2.X, X.drift(ex, s2.X, -10, s2.Z, 8, rock), s2.Z)
	-- from the cliff over two rocks to the lintel of the gate
	X.drifts(ex, { { -15, 31, -119, 8 }, { -17, 36, -107, 7 } }, rock)
	X.fragment(ex, "lobby3", -5.6, TERRACE + 0.3 + 18.5 * 1.6, -95.6)
	-- south hill: two jumps up; the lookout sees the plaza on one side and the hidden door on the other
	P.put(ex, "UmbralTree", -20, ground(-20, 127), 127, 40, 1.3)
	X.fragment(ex, "lobby4", -14, ground(-14, 127), 127)
	table.insert(found, { -20, 127, 14 })
	X.vista(ex, "vista_lobby_hill", 6, ground(6, 127), 127, { stone = C.stoneD, lamp = "UmbralLantern", glow = LAMP })
	X.fragment(ex, "lobby5", -24, ground(-24, 146), 146) -- behind the hill
	X.vista(ex, "vista_lobby_cliff", 0, ground(0, -141), -140.5, { stone = C.stoneD, lamp = "UmbralLantern", glow = LAMP })
	chest(18, 33, 160, 0.35) -- in plain sight of whoever arrives
	chest(22, 127, 20)
	chest(24, -135, 180)
	chest(-39, -118, 160)
	for _, q in { { 270, 114 }, { 228, 113 }, { 47, 117 }, { 136, 113 }, { 316, 139 }, { 92, 141 }, { 180 + 72, 141 } } do
		local x, z = polar(q[1], q[2])
		chest(x, z, q[1])
	end

	for _, x in { -19, 0, 19 } do table.insert(found, { x, 95, 22 }) end

	-- trees and dressing
	local d = model(m, "Dressing")
	local taken = found
	for _, q in { { 0, 0, 44 }, { 270, 92, 40 }, { 315, 92, 38 }, { 225, 92, 40 }, { 135, 92, 40 }, { 45, 92, 44 }, { 98, 92, 26 }, { 78, 88, 18 }, { 0, 62, 24 } } do -- no objects inside buildings
		local x, z = polar(q[1], q[2])
		table.insert(taken, { x, z, q[3] * 1.3 })
	end
	assert(Common.dropSpots(m, land, ORIGIN, 125, 48, 13, B.rng(412), "lobby", function(_, _, y) return y == 0 end, taken) >= 40, "too few places for objects in the plaza")
	for k = 0, 7 do for q = 5, 14 do local x, z = polar(22.5 + k * 45, q * 10) table.insert(taken, { x, z, 17 }) end end
	for _, a in { 270, 90, 315, 45, 135, 225, 180, 0 } do for q = 5, 8 do local x, z = polar(a, q * 10) table.insert(taken, { x, z, 18 }) end end
	for _, q in { { 270, 96, 48 }, { 315, 95, 46 }, { 225, 95, 50 }, { 135, 95, 50 }, { 45, 92, 58 }, { 90, 90, 56 }, { 180, 104, 78 }, { 0, 62, 34 }, { 0, 146, 26 } } do
		local x, z = polar(q[1], q[2])
		table.insert(taken, { x, z, q[3] })
	end
	local function free(x, z) return x * x + z * z > 56 ^ 2 end
	local function rim(lx, lz, y) return y > 4 and free(lx, lz) and not (lz < -88 and lz > -130 and math.abs(lx) < 48) end
	Common.scatter(land, ORIGIN, 150, 24, 16, r, rim, function(x, y, z, k)
		P.put(d, "UmbralTree", x, y, z, r.i(0, 11) * 30, r.f(1.2, 2.1))
	end, taken)
	Common.scatter(land, ORIGIN, 150, 8, 20, r, function(x, z, y) return y == 0 and free(x, z) end, function(x, y, z) P.put(d, "UmbralTree", x, y, z, r.i(0, 11) * 30, r.f(0.9, 1.2)) end, taken)
	-- a small night market behind the arrival
	for k, q in { { -19, 92 }, { 0, 100 }, { 19, 92 } } do
		P.place(d, "MarketStall", face(q[1], 0, q[2], 0, 56), 1, { light = if k == 2 then { LAMP, 24, 1.3 } else nil })
	end
	Common.scatter(land, ORIGIN, 150, 9, 9, r, function(x, z) return free(x, z) end, function(x, y, z) N.rock(d, x, y, z, r, { moss = C.lip }) end, taken)
	Common.scatter(land, ORIGIN, 150, 13, 7, r, function(x, z) return free(x, z) end, function(x, y, z, k) N.bush(d, x, y, z, r, { flower = k % 2 == 0 and r.pick({ C.white, C.pink[1], C.gold }) or nil }) end, taken)
	Common.scatter(land, ORIGIN, 150, 9, 4, r, function(x, z) return free(x, z) end, function(x, y, z) N.tuft(d, x, y, z, r) end, taken)
	Common.scatter(land, ORIGIN, 150, 12, 4, r, function(x, z, y) return free(x, z) and y == 0 end, function(x, y, z) N.bloom(d, x, y, z, r) end, taken)
	for _, q in { { 6, 52 }, { -8, 53 }, { 66, 56 }, { -66, 56 }, { 111, 55 }, { -111, 55 }, { 157, 56 }, { -157, 56 } } do
		local x, z = polar(q[1] + (if q[1] > 0 then 11 else -11), q[2] + 2)
		S.bench(d, face(x, 0, z, 0, 0))
	end
	for k = 0, 7 do -- lamps along the roads
		for _, s in { -1, 1 } do
			local x, z = polar(22.5 + k * 45, 100)
			local c = face(x, 0, z, 0, 0) * CFrame.new(s * 8.4, 0, 0)
			if (s > 0) == (k % 2 == 0) and land.y(c.Position.X, c.Position.Z) == 0 then P.place(d, "UmbralLantern", c, 1, { light = if k % 2 == 0 then { LAMP, 20, 1.2 } else nil }) end
		end
	end
	-- low fences where the ground meets the sky
	for k = 0, 7 do
		for _, s in { -1, 1 } do
			local a = 22.5 + k * 45
			local x0, z0 = polar(a + s * 4.2, 144)
			local x1, z1 = polar(a + s * 9.5, 140)
			if land.y(x1, z1) == 0 then S.fence(d, { x0, z0 }, { x1, z1 }, 0, r) end
		end
	end

	for k = 0, 27 do
		local a, rad = k * 360 / 28 + 6, if k % 2 == 0 then 34 else 62
		local x, z = polar(a, rad)
		Common.eventSpot(m, "lobby", x, (land.y(x, z) or 0) + 4, z)
	end
	Common.arrival(m, 0, 0.3, 74, 0)
	return land
end
