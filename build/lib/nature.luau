-- Trees, rocks, crystals, water and ground dressing. All decorative parts skip physics; trunks and big rocks keep it.
local B = require("./brick")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, C = B.part, B.model, B.at, B.C
local N = {}

-- Exact square pyramid from four corner wedges. cf = centre of the base.
function N.pyramid(parent, name, cf, w, h, color, o)
	for k = 0, 3 do
		part(parent, name, w / 2, h, w / 2, cf * CFrame.Angles(0, math.rad(90 * k), 0) * CFrame.new(-w / 4, h / 2, w / 4), color, setmetatable({ kind = "Corner" }, { __index = o or {} }))
	end
end

-- Eight-sided chunky slab: two crossed boxes, the second a hair thinner so tops never share a plane.
function N.oct(parent, name, cf, w, h, color, o)
	local s = w * 0.76
	part(parent, name, w, h, s, cf, color, o)
	part(parent, name, s, h - 0.06, w, cf, color, o)
	return part(parent, name, s * 1.02, h - 0.12, s * 1.02, cf * CFrame.Angles(0, math.rad(45), 0), color, o)
end

local DECO = { deco = true, pat = "U" }

-- One chamfered leaf mass (3 parts).
local function blob(m, cf, w, h, color, color2)
	part(m, "Leaves", w, h * 0.46, w * 0.7, cf * CFrame.new(0, -h * 0.04, 0), color, DECO)
	part(m, "Leaves", w * 0.7, h * 0.52, w, cf * CFrame.new(0, -h * 0.02, 0), color, DECO)
	part(m, "Leaves", w * 0.68, h, w * 0.68, cf * CFrame.new(0, h * 0.02, 0), color2 or color, DECO)
end
N.blob = blob

-- Threshold tree: crooked trunk, flat drifting canopies and strands of light. o: h (total height), leaf, leaf2, trunk, glow
function N.tree(parent, x, y, z, r, o)
	o = o or {}
	local h = o.h or r.f(17, 24)
	local k = h / 20
	local m = model(parent, "Tree")
	local leaf, bark = o.leaf or r.pick(C.leaf), o.trunk or C.trunk
	local l2 = o.leaf2 or leaf
	local base = at(x, y, z, r.yaw())
	m.PrimaryPart = part(m, "Trunk", 2.5 * k, 6 * k, 2.5 * k, base * CFrame.new(0, 2.9 * k, 0), bark, { pat = "W" })
	part(m, "Trunk", 1.9 * k, 6.4 * k, 1.9 * k, base * at(-0.8 * k, 8 * k, 0, 0, 0, 15), o.trunk2 or C.trunk2, { pat = "W" })
	part(m, "Trunk", 1.4 * k, 6 * k, 1.4 * k, base * at(-0.6 * k, 13.2 * k, 0, 0, 0, -15), bark, { deco = true, pat = "W" })
	part(m, "Root", 0.9 * k, 3 * k, 0.9 * k, base * at(0, 0, 0, 15) * CFrame.new(0, 0.9 * k, -1.7 * k) * CFrame.Angles(math.rad(-45), 0, 0), bark, { deco = true, pat = "W" })
	part(m, "Branch", 0.9 * k, 6 * k, 0.9 * k, base * CFrame.new(1.6 * k, 9.4 * k, 0) * CFrame.Angles(0, 0, math.rad(-60)), bark, { deco = true, pat = "W" })
	local function canopy(cx, cy, cz, w, t, color)
		part(m, "Leaves", w, t, w * 0.68, base * CFrame.new(cx * k, cy * k, cz * k), color, DECO)
		part(m, "Leaves", w * 0.7, t * 1.5, w, base * CFrame.new(cx * k, cy * k + t * 0.22, cz * k), l2, DECO)
	end
	canopy(4, 11.4, 0.4, 8.4 * k, 1.7 * k, leaf)
	canopy(-2.4, 14, -0.8, 10 * k, 1.9 * k, leaf)
	canopy(0.2, 17.4, 0.2, 7.6 * k, 1.8 * k, l2)
	for q, s in { { 5.6, 9, -2 }, { -4.8, 11.2, 2 }, { -1.2, 11.6, -3.6 } } do
		part(m, "Strand", 0.3 * k, 3 * k, 0.3 * k, base * CFrame.new(s[1] * k, s[2] * k, s[3] * k), o.glow or C.warm, { deco = true, neon = true })
	end
	return m
end

-- Faceted pine: stacked pyramids. o: h, leaf, snow
function N.pine(parent, x, y, z, r, o)
	o = o or {}
	local h = o.h or r.f(20, 32)
	local tiers = o.tiers or (if h > 36 then 4 else 3)
	local m = model(parent, "Pine")
	local yaw, leaf = r.yaw(), o.leaf or r.pick(C.pine)
	local th = h * 0.2
	m.PrimaryPart = part(m, "Trunk", h * 0.075, th + h * 0.1, h * 0.075, at(x, y + (th + h * 0.1) / 2, z, yaw), C.trunk2, { pat = "W" })
	local w, step = h * 0.56, h * 0.8 / (tiers + 0.55)
	for k = 0, tiers - 1 do
		local tw = w * (1 - k / (tiers + 0.35))
		local ty = y + th + k * step
		local cf = at(x, ty, z, yaw + (k % 2) * 45)
		N.pyramid(m, "Needles", cf, tw, step * 1.65, leaf, DECO)
		if o.snow and k == tiers - 1 then N.pyramid(m, "Snow", cf * CFrame.new(0, step * 0.6, 0), tw * 0.68, step * 1.16, o.snow, { deco = true, pat = "S", shadow = false }) end
	end
	return m
end

function N.palm(parent, x, y, z, r, o)
	o = o or {}
	local h = o.h or r.f(15, 22)
	local m = model(parent, "Palm")
	local seg = h / 5
	local cf = at(x, y - 0.2, z, o.yaw or r.i(0, 23) * 15)
	for k = 1, 5 do
		local w = 2.1 - k * 0.16
		local p = part(m, "Trunk", w, seg + 0.5, w, cf * CFrame.new(0, seg / 2, 0), if k % 2 == 0 then B.rgb(160, 104, 66) else B.rgb(178, 118, 74), { pat = "W" })
		if k == 1 then m.PrimaryPart = p end
		cf = cf * CFrame.new(0, seg, 0) * CFrame.Angles(math.rad(-5), 0, 0)
	end
	local leaf = o.leaf or r.pick({ B.rgb(88, 178, 70), B.rgb(72, 160, 66) })
	for k = 0, 5 do
		local f = cf * at(0, 0.2, 0, k * 60)
		part(m, "Frond", 2.3, 0.4, 5.4, f * CFrame.Angles(math.rad(15), 0, 0) * CFrame.new(0, 0, -2.6), leaf, DECO)
		part(m, "Frond", 1.9, 0.38, 4.6, f * CFrame.new(0, 1.2, -4.9) * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, 0, -2), leaf, DECO)
	end
	part(m, "Heart", 2, 1.2, 2, cf * CFrame.new(0, 0.1, 0), leaf, DECO)
	part(m, "Coconut", 1.1, 1.1, 1.1, cf * CFrame.new(0.9, -0.9, 0.5), C.woodD, DECO)
	return m
end

function N.cactus(parent, x, y, z, r, o)
	o = o or {}
	local h = o.h or r.f(8, 14)
	local m = model(parent, "Cactus")
	local g = o.color or r.pick({ B.rgb(92, 158, 74), B.rgb(78, 142, 70) })
	local cf, w = at(x, y, z, r.i(0, 11) * 15), h * 0.2
	m.PrimaryPart = part(m, "Stem", w, h, w, cf * CFrame.new(0, h / 2, 0), g, { pat = "U" })
	part(m, "Stem", w * 0.97, h - 0.3, w * 0.97, cf * at(0, h / 2 - 0.2, 0, 45), B.rgb(112, 178, 84), { deco = true })
	for k, s in { -1, 1 } do
		local ay, al = h * (0.34 + 0.14 * k), h * 0.36
		part(m, "Arm", w * 1.5, w * 0.72, w * 0.72, cf * CFrame.new(s * w * 0.95, ay, 0), g, DECO)
		part(m, "Arm", w * 0.74, al, w * 0.74, cf * CFrame.new(s * w * 1.55, ay + al / 2 - w * 0.36, 0), g, DECO)
	end
	part(m, "Bloom", 1.3, 0.8, 1.3, cf * at(0, h + 0.3, 0, 45), B.rgb(255, 120, 170), { deco = true, pat = "N" })
	return m
end

-- Small flat blossom (3 parts).
function N.flower(parent, cf, color, k)
	k = k or 1
	part(parent, "Petals", 1.2 * k, 0.4 * k, 1.2 * k, cf * CFrame.new(0, 0.2 * k, 0), color, { deco = true, pat = "N" }) -- two turned squares: an eight-point bloom, never a plus
	part(parent, "Petals", 1.2 * k, 0.44 * k, 1.2 * k, cf * CFrame.new(0, 0.21 * k, 0) * CFrame.Angles(0, math.rad(45), 0), color, { deco = true, pat = "N" })
	part(parent, "Center", 0.62 * k, 0.6 * k, 0.62 * k, cf * CFrame.new(0, 0.32 * k, 0), C.gold, { deco = true, pat = "N" })
end

function N.mushroom(parent, x, y, z, r, o)
	o = o or {}
	local h = o.h or r.f(10, 20)
	local k = h / 14
	local m = model(parent, "Mushroom")
	local cap, spot = o.cap or B.rgb(92, 70, 160), o.spot or C.crystal[2]
	local cf = at(x, y, z, r.yaw(), 0, o.tilt or 0)
	m.PrimaryPart = part(m, "Stem", 2.8 * k, 9 * k, 2.8 * k, cf * CFrame.new(0, 4.5 * k, 0), B.rgb(206, 200, 224), { pat = "U" })
	part(m, "Stem", 3.1 * k, 4 * k, 3.1 * k, cf * at(0, 2 * k, 0, 45), B.rgb(178, 170, 204), { deco = true })
	part(m, "Ring", 4.2 * k, 0.7 * k, 4.2 * k, cf * at(0, 6.8 * k, 0, 15), C.cream, DECO)
	N.oct(m, "Gills", cf * CFrame.new(0, 8.3 * k, 0), 9.6 * k, 0.9 * k, o.glow or C.cyan, { deco = true, neon = true })
	N.oct(m, "Cap", cf * CFrame.new(0, 9.7 * k, 0), 13 * k, 2.4 * k, cap, DECO)
	N.oct(m, "Cap", cf * CFrame.new(0, 11.5 * k, 0), 10 * k, 2.2 * k, cap, DECO)
	part(m, "Cap", 6 * k, 1.6 * k, 6 * k, cf * CFrame.new(0, 13 * k, 0), cap, DECO)
	for q, a in { 20, 100, 190, 280 } do
		part(m, "Spot", 2 * k, 1.5 * k, 0.6 * k, cf * at(0, (9.8 + (q % 2) * 1.6) * k, 0, a) * CFrame.new(0, 0, -(6.5 - (q % 2) * 1.5) * k), spot, { deco = true, pat = "S" })
	end
	part(m, "Spot", 2.4 * k, 0.6 * k, 1.8 * k, cf * CFrame.new(0.8 * k, 13.8 * k, 0.4 * k), spot, { deco = true, pat = "S" })
	return m
end

-- One faceted crystal: square shaft with a pyramid tip (5 parts), or a roof-shaped tip when small (3 parts).
function N.crystal(parent, cf, w, h, color, o, small)
	o = o or { pat = "N" }
	part(parent, "Shaft", w, h * 0.72, w, cf * CFrame.new(0, h * 0.36, 0), color, o)
	if small then
		for s = 0, 1 do part(parent, "Tip", w * 0.998, h * 0.28, w / 2, cf * CFrame.new(0, h * 0.86 - 0.02, 0) * CFrame.Angles(0, math.pi * s, 0) * CFrame.new(0, 0, -w / 4), color, setmetatable({ kind = "Wedge" }, { __index = o })) end
		return
	end
	N.pyramid(parent, "Tip", cf * CFrame.new(0, h * 0.72 - 0.02, 0), w * 0.999, h * 0.3, color, o)
end

-- Cluster of leaning crystals on a rock. o: h, colors, n, glow (Color3)
function N.crystals(parent, x, y, z, r, o)
	o = o or {}
	local h, colors, n = o.h or r.f(6, 12), o.colors or C.crystal, o.n or 4
	local m = model(parent, "Crystals")
	local yaw = r.i(0, 23) * 15
	m.PrimaryPart = part(m, "Base", h * 0.62, h * 0.16, h * 0.5, at(x, y + h * 0.08, z, yaw), o.base or C.stoneD, { pat = "R" })
	N.crystal(m, at(x, y, z, yaw + 45), h * 0.2, h, colors[1], { pat = "N", t = 0.08 })
	for k = 1, n - 1 do
		local a = k * 360 / (n - 1) + yaw
		N.crystal(m, at(x, y, z, a) * CFrame.new(0, 0, -h * 0.13) * CFrame.Angles(math.rad(-r.i(1, 2) * 15), math.rad(45), 0), h * r.f(0.12, 0.17), h * r.f(0.42, 0.72), colors[k % #colors + 1], { deco = true, pat = "N" }, true)
	end
	if o.glow then B.light(m.PrimaryPart, o.glow, h * 1.8, 1.4) end
	return m
end

function N.rock(parent, x, y, z, r, o)
	o = o or {}
	local s, tones = o.s or r.f(3, 7), o.tones or C.rock
	local m = model(parent, "Rock")
	local a = r.yaw()
	m.PrimaryPart = part(m, "Slab", s, s * 0.5, s * 0.8, at(x, y + s * 0.25, z, a), r.pick(tones), { pat = "R" })
	part(m, "Slab", s * 0.72, s * 0.8, s * 0.6, at(x + s * 0.1, y + s * 0.4, z - s * 0.06, a + 30), r.pick(tones), { pat = "R" })
	if s > 3.4 then part(m, "Slab", s * 0.5, s * 0.36, s * 0.55, at(x - s * 0.42, y + s * 0.18, z + s * 0.28, a + 60), r.pick(tones), { pat = "R", deco = true }) end
	if o.moss then part(m, "Moss", s * 0.5, 0.4, s * 0.44, at(x + s * 0.1, y + s * 0.8 + 0.1, z - s * 0.06, a + 30), o.moss, { pat = "S", deco = true }) end
	return m
end

function N.bush(parent, x, y, z, r, o)
	o = o or {}
	local s, col = o.s or r.f(3.4, 5.6), o.color or r.pick(C.shrub)
	local m = model(parent, "Bush")
	local a = r.yaw()
	m.PrimaryPart = part(m, "Leaves", s, s * 0.62, s * 0.8, at(x, y + s * 0.31, z, a), col, DECO)
	part(m, "Leaves", s * 0.74, s * 0.84, s * 0.7, at(x + s * 0.06, y + s * 0.42, z, a + 45), col, DECO)
	part(m, "Leaves", s * 0.6, s * 0.44, s * 0.6, at(x + s * 0.5, y + s * 0.22, z + s * 0.2, a + 15), o.color2 or col, DECO)
	if o.flower then N.flower(m, at(x + s * 0.06, y + s * 0.84, z, a), o.flower, 0.9) end
	return m
end

function N.tuft(parent, x, y, z, r, color)
	local m = model(parent, "Tuft")
	local a = r.yaw()
	for k = 0, 2 do
		local h = r.f(1.1, 2)
		part(m, "Blade", 0.4, h, 0.24, at(x, y, z, a + k * 120, 0, 0) * CFrame.Angles(math.rad(-15), 0, 0) * CFrame.new(0, h / 2 - 0.05, -0.15), color or C.lip, { deco = true, pat = "N" })
	end
end

-- Stemmed flower, 5 parts.
function N.bloom(parent, x, y, z, r, color)
	local m = model(parent, "Flower")
	local h = r.f(1.4, 2.2)
	local cf = at(x, y, z, r.yaw())
	part(m, "Stem", 0.24, h, 0.24, cf * CFrame.new(0, h / 2, 0), C.lip, { deco = true, pat = "N" })
	part(m, "Leaf", 0.9, 0.2, 0.4, cf * CFrame.new(0.35, h * 0.4, 0), C.lip, { deco = true, pat = "N" })
	N.flower(m, cf * CFrame.new(0, h - 0.06, 0), color or r.pick({ C.pink[1], C.gold, C.red, C.violet[3], C.cyan }), 1)
end

-- Falling water. cf = top centre of the lip, water falls down -Y, faces -Z.
-- o: streaks, foam (bool), pool
function N.waterfall(parent, cf, w, h, r, o)
	o = o or {}
	local m = model(parent, "Waterfall")
	local col = o.color or C.water
	local sheet = part(m, "Sheet", w, h, 1.2, cf * CFrame.new(0, -h / 2, 0), col, { t = 0.2, deco = true, pat = "N", shadow = false, anim = { "Flow", 1.2, 1 } })
	m.PrimaryPart = sheet
	part(m, "Lip", w * 1.02, 0.9, 3.4, cf * CFrame.new(0, 0.2, 1), C.foam, { deco = true, pat = "S", shadow = false })
	local n = o.streaks or math.max(2, math.floor(w / 3))
	for k = 1, n do
		local sw, sh = r.f(0.5, 1.3), h * r.f(0.35, 0.85)
		part(m, "Streak", sw, sh, 0.4, cf * CFrame.new((k - 0.5) * w / n - w / 2 + r.f(-0.5, 0.5), -r.f(sh / 2, h - sh / 2), -0.62), if k % 2 == 0 then C.foam else B.rgb(140, 214, 232), { deco = true, pat = "N", shadow = false })
	end
	if o.foam ~= false then
		for k = 1, math.max(3, math.floor(w / 2.6)) do
			local s = r.f(1.4, 3)
			part(m, "Foam", s, s * 0.7, s, cf * at((k - 0.5) * w / math.max(3, math.floor(w / 2.6)) - w / 2, -h + s * 0.25, -r.f(0.4, 2), r.yaw()), C.foam, { deco = true, pat = "S", shadow = false })
		end
		part(m, "Mist", w * 0.8, 2.6, 2.6, cf * CFrame.new(0, -h + 2.4, -1.8), C.foam, { t = 0.6, deco = true, pat = "N", shadow = false })
	end
	return m
end

-- Light streaks lying on a water surface.
function N.ripples(parent, x, y, z, len, yaw, r)
	part(parent, "Ripple", r.f(0.4, 0.8), 0.14, len, at(x, y + 0.03, z, yaw), B.rgb(160, 226, 240), { deco = true, pat = "N", t = 0.1, shadow = false })
end

-- Small floating island with grass, a rock keel and something on top. fn(model, cf) dresses it.
function N.islet(parent, name, x, y, z, w, r, o, fn)
	o = o or {}
	local m = model(parent, name)
	local cf = at(x, y, z, o.yaw or r.yaw())
	local rock, deep = o.rock or C.rock, o.deep or C.deep
	m.PrimaryPart = part(m, "Grass", w, 2, w * 0.8, cf * CFrame.new(0, -1, 0), o.cap or C.grass, { pat = "S" })
	part(m, "Grass", w * 0.76, 1.9, w * 1.02, cf * CFrame.new(w * 0.04, -1, 0), o.cap or C.grass, { pat = "S" })
	part(m, "Rock", w * 0.86, w * 0.36, w * 0.78, cf * at(0, -1.6 - w * 0.18, 0, 15), rock[1], { pat = "R" })
	part(m, "Rock", w * 0.66, w * 0.62, w * 0.62, cf * at(w * 0.05, -1.7 - w * 0.31, 0, 45), rock[2], { pat = "R" })
	part(m, "Rock", w * 0.4, w * 0.95, w * 0.42, cf * at(-w * 0.04, -1.7 - w * 0.47, w * 0.04, 15), deep[1], { pat = "R" })
	part(m, "Rock", w * 0.2, w * 1.2, w * 0.2, cf * at(w * 0.05, -1.7 - w * 0.6, 0, 60), deep[2], { pat = "R" })
	if fn then fn(m, cf) end
	return m
end

return N
