-- The supernatural set: halos, colossi, monoliths, braziers, chains, horned gates, temples, eclipses.
-- Everything stands on the ground at `cf` and faces -Z. No crosses and no real-world symbols, from any side.
local B = require("./brick")
local N = require("./nature")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local DECO = { deco = true, pat = "W" }
local STUD = { deco = true, pat = "S" }
local GLOW = { deco = true, neon = true }
local M = {}

local function spin(deg) return CFrame.Angles(0, 0, math.rad(deg)) end
local function tip(deg) return CFrame.Angles(math.rad(deg), 0, 0) end

-- Upright ring of n blocks round cf (its centre), in the plane that faces -Z. o: w (thickness), d (depth), gaps {[k]=true}, spikes
function M.ring(parent, name, cf, R, n, color, o)
	o = o or {}
	local w, d = o.w or R * 0.2, o.d or R * 0.24
	local len = 2 * (R + w / 2) * math.tan(math.pi / n) + 0.04
	for k = 0, n - 1 do
		if not (o.gaps and o.gaps[k]) then
			part(parent, name, len, w, d + (k % 2) * 0.06, cf * spin(k * 360 / n) * CFrame.new(0, R, 0), if o.color2 and k % 2 == 1 then o.color2 else color, o.opts or DECO)
		end
	end
end

-- A halo that turns: broken glowing ring lying flat (tilt in degrees). Returns its model.
function M.halo(parent, cf, R, n, color, o)
	o = o or {}
	local m = model(parent, "Halo")
	m.PrimaryPart = B.ghost(m, "Pivot", 0.4, 0.4, 0.4, cf)
	M.ring(m, "Arc", cf * tip(90 + (o.tilt or 0)), R, n, color, { w = o.w or R * 0.09, d = o.d or R * 0.06, gaps = o.gaps, color2 = o.color2, opts = o.opts or GLOW })
	B.anim(m, "Spin", o.speed or 0.25, 1)
	return m
end

-- Sun swallowed by a disc: black globe, glowing corona, uneven flares. cf = centre.
function M.eclipse(parent, cf, R, o)
	o = o or {}
	local m = model(parent, o.name or "Eclipse", "Model", o.streaming)
	m.PrimaryPart = part(m, "Dark", R * 2, R * 2, R * 2, cf, o.dark or rgb(14, 10, 24), { kind = "Ball", deco = true, pat = "N", shadow = false })
	M.ring(m, "Corona", cf * CFrame.new(0, 0, R * 0.1), R * 1.06, o.n or 16, o.color or C.gold, { w = R * 0.13, d = R * 0.16, color2 = o.color2, opts = GLOW })
	for k = 0, 8 do
		local h = R * (0.3 + (k * 5 % 4) * 0.13)
		part(m, "Flare", R * 0.16, h, R * 0.1, cf * spin(k * 40 + 11) * CFrame.new(0, R * 1.2 + h / 2, R * 0.12), o.color or C.gold, GLOW)
	end
	return m
end

-- Hooded giant with no face: one glowing slit, a broken halo behind, hands closed round a light. h = height.
function M.colossus(parent, cf, h, o)
	o = o or {}
	local m = model(parent, "Colossus")
	local k = h / 20
	local robe, robe2, trim, glow = o.stone or C.stone, o.stoneD or C.stoneD, o.trim or C.gold, o.glow or C.cyan
	local function p(name, x, y, z, sx, sy, sz, color, opts, turn) return part(m, name, sx * k, sy * k, sz * k, cf * CFrame.new(x * k, y * k, z * k) * (turn or CFrame.identity), color, opts) end
	m.PrimaryPart = p("Plinth", 0, 0.6, 0, 11, 1.2, 9, robe2, { pat = "U" })
	p("Plinth", 0, 1.5, 0, 9.4, 0.8, 7.6, robe, { pat = "S" })
	p("Robe", 0, 4, 0.3, 7.8, 4.4, 5.8, robe, { pat = "S" })
	p("Robe", 0, 7.8, 0.3, 6.6, 3.6, 5, robe, { pat = "S" })
	p("Robe", 0, 10.6, 0.3, 7.4, 2.6, 4.8, robe, { pat = "S", deco = true })
	for s = -1, 1, 2 do
		p("Fold", s * 2.3, 4.8, -2.7, 1.1, 6, 0.8, robe2, DECO)
		p("Shoulder", s * 3.6, 11.4, 0.3, 2.8, 2.4, 4, robe2, DECO, spin(-s * 15))
		p("Arm", s * 3.7, 9, -1.3, 1.9, 4.2, 2, robe, STUD, tip(30))
		p("Hand", s * 1.7, 7.8, -3.4, 2.6, 1.2, 1.3, robe2, DECO, spin(s * 15))
	end
	p("Sash", 0, 5, -3.1, 1.6, 5.2, 0.6, trim, STUD)
	local light = p("Ember", 0, 8.4, -3.7, 1.7, 1.7, 1.7, glow, GLOW, CFrame.Angles(0, math.rad(45), 0) * tip(45))
	p("Hood", 0, 14.2, 0.5, 4.6, 5, 4.6, robe2, STUD)
	p("HoodBrow", 0, 16.4, -0.9, 4.9, 1.2, 3.4, robe, DECO, tip(-15))
	N.pyramid(m, "HoodTip", cf * CFrame.new(0, 16.6 * k, 0.6 * k), 4.6 * k, 3.4 * k, robe2, DECO)
	p("Void", 0, 14, -1.75, 3.3, 3.9, 0.5, rgb(16, 12, 26), DECO)
	p("Slit", 0, 14.2, -2.05, 0.5, 2.3, 0.3, glow, GLOW)
	M.ring(m, "HaloArc", cf * CFrame.new(0, 14.6 * k, 3.4 * k), 5.6 * k, 12, trim, { w = 0.8 * k, d = 0.6 * k, gaps = { [5] = true, [6] = true, [7] = true, [2] = o.broken, [9] = o.broken } })
	if o.light ~= false then B.light(light, glow, h * 1.1, 1.4) end
	return m
end

-- Leaning obelisk that floats over its socket, with a lit seam. h = height.
function M.monolith(parent, cf, h, o)
	o = o or {}
	local m = model(parent, "Monolith")
	local w, st, glow = h * 0.2, o.stone or C.slate, o.glow or C.cyan
	part(m, "Socket", w * 2.2, h * 0.07, w * 1.9, cf * CFrame.new(0, h * 0.035, 0), o.stoneD or C.stoneD, { pat = "U" })
	part(m, "SocketGlow", w * 1.3, 0.3, w * 1.1, cf * CFrame.new(0, h * 0.07 + 0.1, 0), glow, GLOW)
	local f = model(m, "Shard")
	local c = cf * CFrame.new(0, h * 0.16, 0) * spin(o.lean or 0)
	f.PrimaryPart = part(f, "Body", w, h * 0.6, w * 0.7, c * CFrame.new(0, h * 0.4, 0), st, { pat = "S", deco = true })
	part(f, "Body", w * 0.72, h * 0.16, w * 0.52, c * CFrame.new(0, h * 0.05, 0), o.stoneD or C.stoneD, DECO)
	for s = 0, 1 do part(f, "Point", w * 0.7, h * 0.18, w / 2, c * CFrame.new(0, h * 0.79 - 0.02, 0) * CFrame.Angles(0, math.rad(90 + 180 * s), 0) * CFrame.new(0, 0, -w / 4), st, { kind = "Wedge", deco = true }) end
	for s = -1, 1, 2 do
		part(f, "Seam", w * 0.12, h * 0.44, 0.3, c * CFrame.new(0, h * 0.4, s * (w * 0.35 + 0.06)), glow, GLOW)
		part(f, "Rune", w * 0.34, w * 0.34, 0.34, c * CFrame.new(0, h * 0.5, s * (w * 0.35 + 0.1)) * spin(45), glow, GLOW)
	end
	B.anim(f, "Bob", 0.35, h * 0.02)
	return m
end

-- Bowl of coloured fire on a stepped foot. h = height of the bowl.
function M.brazier(parent, cf, h, color, o)
	o = o or {}
	local m = model(parent, "Brazier")
	local st, sd = o.stone or C.slate, o.stoneD or C.ink
	m.PrimaryPart = part(m, "Foot", h * 0.6, h * 0.16, h * 0.6, cf * CFrame.new(0, h * 0.08, 0), sd, { pat = "U" })
	part(m, "Leg", h * 0.26, h * 0.7, h * 0.26, cf * CFrame.new(0, h * 0.5, 0), st, { pat = "W" })
	N.oct(m, "Bowl", cf * CFrame.new(0, h * 0.92, 0), h * 0.74, h * 0.2, sd, DECO)
	part(m, "Rim", h * 0.6, h * 0.08, h * 0.6, cf * CFrame.new(0, h * 1.03, 0), o.trim or C.gold, DECO)
	local fire = part(m, "Fire", h * 0.34, h * 0.42, h * 0.34, cf * at(0, h * 1.22, 0, 45), color, { neon = true, deco = true, anim = { "Pulse", 2, 0.15 } })
	part(m, "FireTip", h * 0.18, h * 0.34, h * 0.18, cf * at(h * 0.03, h * 1.5, 0, 15), color, GLOW)
	if o.light ~= false then B.light(fire, color, 20, 1.3) end
	return m
end

-- Hanging chain from a to b (Vector3) that sags. Links alternate their turn.
function M.chain(parent, a, b, n, sag, w, color)
	local m = model(parent, "Chain")
	local function p(t) return a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * sag, 0) end
	for k = 1, n do
		local u, v = p((k - 1) / n), p(k / n)
		part(m, "Link", w * (if k % 2 == 0 then 1 else 0.5), w * (if k % 2 == 0 then 0.5 else 1), (v - u).Magnitude + w * 0.5, CFrame.lookAt(u:Lerp(v, 0.5), v), color or C.ink, DECO)
	end
	return m
end

-- One curved horn from cf, growing up and bending towards +X * side.
function M.horn(parent, cf, len, w, side, color, tipColor)
	local c = cf
	for k = 1, 4 do
		local l, ww = len * (0.34 - k * 0.035), w * (1.12 - k * 0.22)
		part(parent, "Horn", ww, l + ww * 0.5, ww, c * CFrame.new(0, l / 2, 0), if k == 4 then tipColor or color else color, STUD)
		c = c * CFrame.new(0, l, 0) * spin(-side * 24)
	end
end

-- Gate of the abyss: two leaning piers, horns, a burning keystone and chains. w = inner width, h = height of the opening.
function M.hellgate(parent, cf, w, h, o)
	o = o or {}
	local m = model(parent, "Hellgate")
	local st, sd, glow = o.stone or C.slate, o.stoneD or C.ink, o.glow or rgb(255, 120, 40)
	for s = -1, 1, 2 do
		local x = s * (w / 2 + h * 0.13)
		part(m, "PierFoot", h * 0.4, h * 0.16, h * 0.4, cf * CFrame.new(x, h * 0.08, 0), sd, { pat = "U" })
		part(m, "Pier", h * 0.26, h, h * 0.28, cf * CFrame.new(x, h * 0.5, 0), st, { pat = "S" })
		part(m, "PierBand", h * 0.32, h * 0.07, h * 0.34, cf * CFrame.new(x, h * 0.62, 0), sd, DECO)
		part(m, "Crack", h * 0.05, h * 0.4, 0.3, cf * CFrame.new(x, h * 0.34, -h * 0.14 - 0.1) * spin(s * 10), glow, GLOW)
		part(m, "Crack", h * 0.045, h * 0.2, 0.3, cf * CFrame.new(x + s * h * 0.02, h * 0.8, -h * 0.14 - 0.1) * spin(-s * 20), glow, GLOW)
		M.horn(m, cf * CFrame.new(x, h * 1.06, 0) * spin(-s * 25), h * 0.72, h * 0.17, -s, C.cream, rgb(220, 190, 160))
	end
	part(m, "Lintel", w + h * 0.62, h * 0.18, h * 0.32, cf * CFrame.new(0, h * 1.05, 0), sd, { pat = "U" })
	part(m, "LintelCap", w + h * 0.3, h * 0.1, h * 0.24, cf * CFrame.new(0, h * 1.18, 0), st, DECO)
	local key = part(m, "Keystone", h * 0.2, h * 0.2, h * 0.38, cf * CFrame.new(0, h * 1.05, 0) * spin(45), glow, GLOW)
	if o.light ~= false then B.light(key, glow, h * 1.4, 1.5) end
	if o.chains ~= false then
		local a, b = (cf * CFrame.new(-w / 2, h * 0.9, 0)).Position, (cf * CFrame.new(w / 2, h * 0.9, 0)).Position
		M.chain(m, a, b, 7, h * 0.06, h * 0.05, C.ink)
	end
	return m
end

-- Pointed ruin arch; o.broken drops one shoulder on the ground.
function M.arch(parent, cf, w, h, o)
	o = o or {}
	local m = model(parent, "Arch")
	local st, sd = o.stone or C.stone, o.stoneD or C.stoneD
	local t = o.t or h * 0.2
	for s = -1, 1, 2 do
		local x = s * (w / 2 + t / 2)
		part(m, "Foot", t * 1.4, t * 0.6, t * 1.4, cf * CFrame.new(x, t * 0.3, 0), sd, { pat = "U" })
		part(m, "Pier", t, h * 0.7, t, cf * CFrame.new(x, h * 0.35, 0), st, { pat = "S" })
		part(m, "Capital", t * 1.3, t * 0.4, t * 1.3, cf * CFrame.new(x, h * 0.7, 0), sd, DECO)
		if not (o.broken and s == 1) then
			local run, rise = w / 2 + t * 0.6, h * 0.36
			local L = math.sqrt(run * run + rise * rise)
			part(m, "Rib", L, t * 0.8, t * (if s > 0 then 0.9 else 0.86), cf * CFrame.new(s * run / 2, h * 0.7 + rise / 2, 0) * spin(-s * math.deg(math.atan2(rise, run))), st, { pat = "S", deco = true })
		else
			part(m, "Fallen", w * 0.36, t * 0.8, t * 0.9, cf * CFrame.new(x + t * 1.6, t * 0.4, -t * 1.5) * CFrame.Angles(0, math.rad(30), 0), st, { pat = "S" })
		end
	end
	part(m, "Keystone", t, t * 1.3, t, cf * CFrame.new(0, h * 1.07, 0), sd, DECO)
	if o.glow then part(m, "KeyRune", t * 0.5, t * 0.5, t * 1.1, cf * CFrame.new(0, h * 1.09, 0) * spin(45), o.glow, GLOW) end
	return m
end

-- Round temple open to the sky: columns with gold capitals and a ring on top. Players walk through it.
function M.rotunda(parent, cf, R, h, n, o)
	o = o or {}
	local m = model(parent, "Rotunda")
	local st, sd, trim = o.stone or C.stone, o.stoneD or C.stoneD, o.trim or C.gold
	for k = 0, n - 1 do
		local c = cf * CFrame.Angles(0, math.rad((k + 0.5) * 360 / n), 0) * CFrame.new(0, 0, -R)
		local broken = o.broken and k % 3 == 1
		local hh = if broken then h * 0.5 else h
		part(m, "Foot", h * 0.2, h * 0.08, h * 0.2, c * CFrame.new(0, h * 0.04, 0), sd, { pat = "U" })
		part(m, "Column", h * 0.12, hh, h * 0.12, c * CFrame.new(0, hh / 2, 0), st, { pat = "S" })
		if not broken then
			part(m, "Capital", h * 0.19, h * 0.07, h * 0.19, c * CFrame.new(0, h * 0.98, 0), trim, STUD)
			part(m, "Ring", 2 * R * math.tan(math.pi / n) * 1.04, h * 0.1, h * (0.15 + (k % 2) * 0.004), c * CFrame.new(0, h * 1.06, 0), st, { pat = "S", deco = true })
		end
	end
	return m
end

-- Feathers of stone or light fanned from cf towards +X * side.
function M.wing(parent, cf, len, n, side, color, color2, o)
	for k = 1, n do
		local l = len * (1 - math.abs(k - 2) * 0.13)
		part(parent, "Feather", len * 0.15, l, len * 0.05 + (k % 2) * 0.05, cf * spin(-side * (18 + (k - 1) * 82 / n)) * CFrame.new(0, l / 2, k * 0.12), if k % 2 == 0 then color2 or color else color, o or STUD)
	end
end

-- Broken moon: a stepped globe with a bite taken out and the pieces drifting beside it. cf = centre.
function M.shatteredMoon(parent, cf, R, color, crack)
	local m = model(parent, "ShatteredMoon")
	local far = { deco = true, pat = "S", shadow = false }
	m.PrimaryPart = part(m, "Moon", R * 2, R * 2, R * 2, cf, color, { kind = "Ball", deco = true, pat = "N", shadow = false })
	for k = 0, 6 do
		local a = k * 51 + 20
		local s = R * (0.2 + (k * 3 % 4) * 0.1)
		part(m, "Shard", s, s * 0.8, s * 0.7, cf * CFrame.new(R * (1.15 + (k % 3) * 0.32), 0, 0) * CFrame.Angles(math.rad(a), math.rad(a * 2), math.rad(a)) + Vector3.new(0, math.sin(a) * R * 0.9, math.cos(a) * R * 0.3), color, far)
	end
	for k = 0, 4 do part(m, "Crack", R * 0.07, R * 0.75, R * 0.12, cf * CFrame.new(R * (0.55 - k * 0.12), R * (0.75 - k * 0.36), -R * (0.55 + (k % 3) * 0.17)) * spin(if k % 2 == 0 then 35 else -30), crack, GLOW) end
	return m
end

return M
