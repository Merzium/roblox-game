-- Pieces shared by all zones: big plants, drop spots, runes, event spots, arrival markers, scatter.
local B = require("../lib/brick")
local N = require("../lib/nature")
local S = require("../lib/structures")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local World = require("./worldconfig")
local W = {}

local FRUIT = { deco = true, pat = "S" }
local GLOWFRUIT = { deco = true, neon = true }
local DECO = { deco = true, pat = "U" }

-- Big plants, scenery only. fn(m, cf, r) builds one on the ground at cf; the first part becomes the PrimaryPart.
local PLANTS = {
	berryBush = function(m, cf, r)
		local g = rgb(62, 52, 88)
		part(m, "Bush", 5.6, 3, 4.6, cf * CFrame.new(0, 1.8, 0), g, { pat = "U" })
		part(m, "Bush", 4.4, 4, 4.2, cf * at(0, 2.2, 0, 45), rgb(82, 66, 110), DECO)
		part(m, "Bush", 3, 2, 3, cf * at(2.8, 1.3, 1.6, 15), g, DECO)
		for k, q in { { -1.8, 3.3, -2 }, { 1.4, 2.4, -2.6 }, { 0, 4.4, -0.6 }, { -2.9, 2.2, 0.4 }, { 2.7, 3.2, -0.6 }, { 0.4, 3.6, 2.2 } } do
			part(m, "Berry", 1.15, 1.15, 1.15, cf * at(q[1], q[2], q[3], k * 15), rgb(255, 60, 92), GLOWFRUIT)
		end
		part(m, "Star", 1.6, 0.3, 1.6, cf * at(0, 5.1, -0.6, 45), C.gold, DECO)
	end,
	glowcapPatch = function(m, cf, r)
		part(m, "Mound", 5.4, 1, 4.6, cf * CFrame.new(0, 0.5, 0), rgb(86, 74, 116), { pat = "R" })
		for k, q in { { 0, 0, 5.4, 1 }, { -2, -1.2, 3.4, 0.72 }, { 1.9, -1, 2.8, 0.66 } } do
			local s = q[4]
			part(m, "Stem", 0.9 * s, q[3], 0.9 * s, cf * CFrame.new(q[1], q[3] / 2 + 0.8, q[2]), rgb(230, 214, 255), FRUIT)
			part(m, "Cap", 4 * s, 1.1 * s, 3 * s, cf * CFrame.new(q[1], q[3] + 0.9, q[2]), rgb(168, 92, 255), FRUIT)
			part(m, "Cap", 2.9 * s, 1.5 * s, 3.9 * s, cf * CFrame.new(q[1], q[3] + 1.02, q[2]), rgb(186, 116, 255), FRUIT)
			part(m, "Glow", 2.2 * s, 0.4, 2.2 * s, cf * CFrame.new(q[1], q[3] + 0.9 - 0.62 * s, q[2]), rgb(255, 170, 250), GLOWFRUIT)
		end
	end,
	honeyTree = function(m, cf, r)
		part(m, "Trunk", 2, 7, 2, cf * CFrame.new(0, 3.5, 0), C.trunk, { pat = "W" })
		part(m, "Leaves", 9, 4, 7, cf * CFrame.new(0, 9, 0), rgb(54, 140, 126), DECO)
		part(m, "Leaves", 7, 4.4, 9, cf * CFrame.new(0, 9.1, 0), rgb(54, 140, 126), DECO)
		part(m, "Leaves", 6, 7, 6, cf * at(0, 9.6, 0, 45), rgb(72, 164, 140), DECO)
		for k, q in { { -2.6, -2.8 }, { 2.8, -2.2 }, { -2.2, 2.8 }, { 3, 2.4 } } do
			part(m, "Melon", 1.9, 1.7, 1.9, cf * at(q[1], 5.7, q[2], k * 15), rgb(255, 196, 90), GLOWFRUIT)
			part(m, "Rind", 2, 0.5, 2, cf * at(q[1], 6.5, q[2], k * 15), C.ink, FRUIT)
		end
		part(m, "Hive", 1.5, 1.7, 1, cf * CFrame.new(0, 4, -1.4), C.gold, DECO)
	end,
	sunfruitPalm = function(m, cf, r)
		part(m, "Trunk", 1.7, 5, 1.7, cf * CFrame.new(0, 2.5, 0), rgb(70, 44, 58), { pat = "W" })
		part(m, "Trunk", 1.4, 4.4, 1.4, cf * at(0.4, 6.6, 0, 0, 0, -15), rgb(56, 34, 48), { deco = true, pat = "W" })
		for k = 0, 5 do
			part(m, "Frond", 2, 0.5, 5.6, cf * at(1, 9, 0, k * 60) * CFrame.Angles(math.rad(-15), 0, 0) * CFrame.new(0, 0, -2.7), if k % 2 == 0 then rgb(196, 54, 58) else rgb(228, 84, 56), DECO)
		end
		for k = 0, 3 do part(m, "Sunfruit", 1.5, 1.5, 1.5, cf * at(1, 7.7, 0, k * 90 + 30) * CFrame.new(0, 0, -1.5), rgb(255, 170, 50), GLOWFRUIT) end
	end,
	emberVent = function(m, cf, r)
		part(m, "Crust", 6.4, 1.6, 5, cf * CFrame.new(0, 0.8, 0), rgb(84, 52, 64), { pat = "R" })
		part(m, "Crust", 4.8, 2.2, 6.2, cf * at(0, 1.1, 0, 15), rgb(66, 40, 54), { pat = "R" })
		part(m, "Crust", 3.6, 3, 3.6, cf * at(0, 1.5, 0, 45), rgb(100, 60, 68), { pat = "R" })
		part(m, "Lava", 2.4, 0.4, 2.4, cf * at(0, 3.02, 0, 45), rgb(255, 140, 40), { neon = true, deco = true })
		for k = 0, 4 do
			local p = cf * at(0, 1.6, 0, k * 72 + 10) * CFrame.new(0, 0, -2.9)
			part(m, "Pepper", 0.9, 2, 0.9, p * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, 1.2, 0), rgb(255, 84, 36), FRUIT)
			part(m, "Stalk", 0.5, 0.7, 0.5, p * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, 2.4, 0), rgb(60, 36, 50), FRUIT)
		end
	end,
	frostplumTree = function(m, cf, r)
		part(m, "Trunk", 1.8, 6.6, 1.8, cf * CFrame.new(0, 3.3, 0), rgb(214, 206, 226), { pat = "W" })
		part(m, "Branch", 0.9, 4, 0.9, cf * CFrame.new(1.4, 5.8, 0) * CFrame.Angles(0, 0, math.rad(-45)), rgb(214, 206, 226), DECO)
		part(m, "Leaves", 8.4, 2.8, 6, cf * CFrame.new(0, 7.8, 0), rgb(240, 190, 96), DECO)
		part(m, "Leaves", 6, 3, 8.2, cf * CFrame.new(0, 7.9, 0), rgb(240, 190, 96), DECO)
		part(m, "Crown", 7, 1.5, 7, cf * at(0, 9.7, 0, 45), rgb(255, 224, 150), DECO)
		part(m, "Crown", 4.4, 1.5, 4.4, cf * at(0.2, 10.9, 0, 15), rgb(255, 224, 150), DECO)
		for k, q in { { -2.8, -2.4 }, { 2.2, -3 }, { 3.2, 1.6 }, { -1.6, 3 }, { -3.6, 0.8 }, { 0.2, -3.4 } } do
			part(m, "Plum", 1.4, 1.4, 1.4, cf * at(q[1], 5.9 + (k % 2) * 0.4, q[2], k * 15), rgb(120, 220, 255), GLOWFRUIT)
		end
	end,
	iceGeode = function(m, cf, r)
		part(m, "Shell", 6, 2.6, 4, cf * CFrame.new(0, 1.3, 1.2), rgb(98, 108, 150), { pat = "R" })
		part(m, "Shell", 5, 4.4, 2.4, cf * at(0, 2.2, 2, 15), rgb(84, 92, 134), { pat = "R" })
		part(m, "Rim", 6.6, 0.8, 5.4, cf * CFrame.new(0, 0.4, 0), C.white, { pat = "S" })
		part(m, "Core", 3.6, 2, 0.8, cf * CFrame.new(0, 2.6, -0.9), rgb(120, 230, 255), GLOWFRUIT)
		for k, q in { { 0, 5.4, 0 }, { -1.7, 3.8, 15 }, { 1.7, 3.4, -15 }, { -2.8, 2.4, 30 }, { 2.7, 2.6, -30 } } do
			part(m, "Ice", 1.1, q[2], 1.1, cf * CFrame.new(q[1], 1.6, -0.2) * CFrame.Angles(math.rad(-15), 0, math.rad(q[3])) * CFrame.Angles(0, math.rad(45), 0) * CFrame.new(0, q[2] / 2, 0), if k % 2 == 0 then rgb(196, 246, 255) else rgb(140, 224, 255), FRUIT)
		end
		part(m, "Lily", 1.6, 0.4, 1.6, cf * at(1.6, 1, -2.2, 45), C.white, FRUIT)
	end,
	starCrystal = function(m, cf, r)
		part(m, "Base", 5, 1.2, 4.2, cf * CFrame.new(0, 0.6, 0), rgb(92, 88, 134), { pat = "R" })
		part(m, "Base", 3.6, 1.8, 3.6, cf * at(0, 0.9, 0, 45), rgb(110, 104, 156), { pat = "R" })
		local s = cf * CFrame.new(0, 5.2, 0)
		for k = 0, 2 do part(m, "Star", 1.3, 5.4 - k * 0.02, 1.3, s * CFrame.Angles(0, 0, math.rad(k * 60)), if k == 0 then rgb(255, 190, 250) else rgb(255, 132, 232), FRUIT) end
		part(m, "Heart", 2, 2, 1.7, s * CFrame.Angles(0, 0, math.rad(45)), rgb(255, 236, 150), GLOWFRUIT)
		part(m, "Stem", 0.8, 2.6, 0.8, cf * CFrame.new(0, 2.6, 0), rgb(130, 206, 255), DECO)
		for k = 0, 1 do part(m, "Shard", 0.8, 2, 0.8, cf * at(0, 1.2, 0, k * 150 + 30) * CFrame.new(0, 0.6, -1.9) * CFrame.Angles(math.rad(-30), math.rad(45), 0), rgb(204, 130, 255), FRUIT) end
	end,
}

function W.plant(parent, kind, x, y, z, r)
	local folder = parent:FindFirstChild("Plants") or model(parent, "Plants", "Folder")
	local m = model(folder, kind)
	PLANTS[kind](m, at(x, y, z, r.i(-2, 2) * 15), r)
	m.PrimaryPart = m:GetChildren()[1]
	return m
end

function W.eventSpot(parent, zone, x, y, z)
	local folder = parent:FindFirstChild("EventSpots") or model(parent, "EventSpots", "Folder")
	return B.ghost(folder, "EventSpot", 1, 1, 1, at(x, y, z), { tag = "EventSpot", attr = { Zone = zone } })
end

-- n places where objects can appear: attachments of one invisible part, on walkable ground where ok(x, z, y) allows it.
function W.dropSpots(parent, land, O, half, n, gap, r, name, ok, taken)
	local host = parent:FindFirstChild("DropSpots") or B.ghost(parent, "DropSpots", 1, 1, 1, at(O.X, O.Y, O.Z))
	return W.scatter(land, O, half, n, gap, r, ok, function(x, y, z, k)
		local spot = roblox.Instance.new("Attachment")
		spot.Name = name .. "_" .. k
		spot.CFrame = CFrame.new(x - O.X, y - O.Y, z - O.Z)
		spot:AddTag("DropSpot")
		spot.Parent = host
	end, taken)
end
-- 14 of them in each of the three areas of a biome, off the trail.
function W.areaSpots(parent, land, O, seed, taken, ok)
	local r = B.rng(seed)
	for area, band in { { World.AREA_Z[1] + 6, 150 }, { World.AREA_Z[2] + 6, World.AREA_Z[1] - 6 }, { -122, World.AREA_Z[2] - 6 } } do
		W.dropSpots(parent, land, O, 160, 14, 11, r, tostring(area), function(x, z, y) return y == 0 and z > band[1] and z < band[2] and ok(x, z) end, taken)
	end
end

-- Where a traveller lands, facing look (-Z).
function W.arrival(parent, x, y, z, yaw)
	return B.ghost(parent, "Arrival", 6, 1, 6, at(x, y + 0.5, z, yaw))
end

function W.rune(parent, id, cf, color)
	local m = model(parent, "Rune", "Model", "Atomic")
	local tablet = part(m, "Tablet", 2.6, 3.6, 0.8, cf * CFrame.new(0, 3, 0), C.slate, { deco = true, pat = "S" })
	S.mark(m, cf * CFrame.new(0, 3, -0.4), 1.9, "eye", color)
	S.mark(m, cf * CFrame.new(0, 3, 0.4) * CFrame.Angles(0, math.pi, 0), 1.6, "gems", color)
	part(m, "Halo", 3.4, 0.3, 3.4, cf * at(0, 0.2, 0, 45), color, { neon = true, deco = true, t = 0.3 })
	m.PrimaryPart = tablet
	B.light(tablet, color, 12, 1.2)
	tablet.CanQuery, tablet.CanTouch = true, true
	tablet:SetAttribute("RuneId", id)
	tablet:AddTag("Rune")
	B.anim(tablet, "Bob", 0.6, 0.5)
	return m
end

-- Tries n random spots inside the land and calls fn(x, y, z) where ok(x, z, y) allows it. Spots keep `gap` studs apart.
function W.scatter(land, center, half, n, gap, r, ok, fn, taken)
	taken = taken or {}
	local made, tries = 0, 0
	while made < n and tries < n * 40 do
		tries += 1
		local lx, lz = r.f(-half, half), r.f(-half, half)
		local x, z = center.X + lx, center.Z + lz
		local y = land.y(x, z)
		if y and land.flat(x, z, math.min(gap * 0.4, 5)) and ok(lx, lz, y - center.Y) then
			local free = true
			for _, t in taken do
				local g = (gap + (t[3] or gap)) / 2
				if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < g * g then free = false break end
			end
			if free then
				made += 1
				table.insert(taken, { x, z, gap })
				fn(x, y, z, made)
			end
		end
	end
	return made
end

-- Distance from (x, z) to a polyline of {x, z}.
function W.dist(pts, x, z)
	local best = math.huge
	for k = 1, #pts - 1 do
		local a, b = pts[k], pts[k + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, (x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2)
	end
	return math.sqrt(best)
end
-- Spreads big plants on alternating sides of the given trails (local coords), about every 40 studs, on ground level with the trail.
function W.plantsAlong(parent, land, O, lines, kinds, limit, off, r, taken, ok, spacing)
	local n = 0
	for _, coarse in lines do
		local s, line = 0, {}
		for k = 1, #coarse - 1 do -- thirds of each segment, so spacing does not depend on how smooth the trail is
			local a, b = coarse[k], coarse[k + 1]
			for u = 0, 2 do table.insert(line, { a[1] + (b[1] - a[1]) * u / 3, a[2] + (b[2] - a[2]) * u / 3 }) end
		end
		for k = 2, #line - 2 do
			local a, b = line[k], line[k + 1]
			local len = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
			s += len
			if s > (spacing or 40) then
				local nx, nz = -(b[2] - a[2]) / len, (b[1] - a[1]) / len
				for _, side in if n % 2 == 0 then { 1, -1 } else { -1, 1 } do
					local x, z = a[1] + nx * side * off, a[2] + nz * side * off
					local y = land.y(O.X + a[1], O.Z + a[2])
					local free = y ~= nil and land.y(O.X + x, O.Z + z) == y and land.flat(O.X + x, O.Z + z, 3) and ok(x, z)
					for _, t in taken do if (t[1] - O.X - x) ^ 2 + (t[2] - O.Z - z) ^ 2 < (7 + t[3] / 2) ^ 2 then free = false end end
					if free and n < limit then
						n += 1
						W.plant(parent, kinds[n % #kinds + 1], O.X + x, y, O.Z + z, r)
						table.insert(taken, { O.X + x, O.Z + z, 11 })
						s = 0
						break
					end
				end
			end
		end
	end
	return n
end
-- Smooth closed or open curve through points (Catmull-Rom), q samples per span.
function W.curve(pts, closed, q)
	local out, n = {}, #pts
	local function g(i)
		if closed then return pts[(i - 1) % n + 1] end
		return pts[math.clamp(i, 1, n)]
	end
	for i = 1, if closed then n else n - 1 do
		local a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2)
		for k = 0, q - 1 do
			local t = k / q
			local function f(m)
				return 0.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - d[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + d[m]) * t ^ 3)
			end
			table.insert(out, { f(1), f(2) })
		end
	end
	table.insert(out, if closed then { out[1][1], out[1][2] } else { pts[n][1], pts[n][2] })
	return out
end
function W.shift(pts, c)
	local o = {}
	for _, p in pts do table.insert(o, { p[1] + c.X, p[2] + c.Z }) end
	return o
end

-- Way back to the lobby. The server lands travellers 14 studs in front of it, on the line to the zone centre.
function W.home(m, x, y, z, key, o)
	S.portal(m, at(x, y, z, 0), { to = "lobby", r = 5.6, color = C.purple, color2 = C.cream, signKey = "sign_to_lobby", trim = o.trim, stone = o.stone, stoneD = o.stoneD })
	S.sign(m, at(x - 26, y + 7, z - 44, 210), 15, 3.4, key, { color = o.board or C.ink, frame = C.gold })
	for _, s in { -1, 1 } do part(m, "SignPost", 1.2, 9, 1.2, at(x - 26.4, y + 4.5, z - 43.3, 30) * CFrame.new(s * 6, 0, 0), o.post or C.woodD, { pat = "W" }) end
end

-- Event spots along a polyline (local coords), every `step` samples.
function W.spotsAlong(m, zone, O, y, line, step)
	for k = 2, #line - 1, step do W.eventSpot(m, zone, O.X + line[k][1], O.Y + y, O.Z + line[k][2]) end
end

return W
