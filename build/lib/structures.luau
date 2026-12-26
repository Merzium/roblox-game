-- Man-made pieces: lanterns, fences, bridges, signs, portals, stalls and shops. Everything is placed relative to a CFrame whose front is -Z.
local B = require("./brick")
local N = require("./nature")
local M = require("./mythic")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local S = {}
local DECO = { deco = true, pat = "W" }

function S.lantern(parent, cf, o)
	o = o or {}
	local m = model(parent, "Lantern")
	local h, metal = o.h or 9, o.metal or C.ink
	m.PrimaryPart = part(m, "Foot", 2.4, 1.6, 2.4, cf * CFrame.new(0, 0.8, 0), o.stone or C.stoneD, { pat = "W" })
	part(m, "Post", 0.8, h - 3, 0.8, cf * CFrame.new(0, (h - 3) / 2 + 1.4, 0), metal, DECO)
	part(m, "Tray", 2.2, 0.5, 2.2, cf * CFrame.new(0, h - 1.5, 0), metal, DECO)
	local g = part(m, "Flame", 1.5, 1.9, 1.5, cf * CFrame.new(0, h - 0.35, 0), o.glow or C.warm, { neon = true, deco = true })
	part(m, "Hood", 2.5, 0.6, 2.5, cf * CFrame.new(0, h + 0.85, 0), o.trim or C.gold, DECO)
	part(m, "Spike", 0.8, 2.4, 0.8, cf * at(0, h + 2, 0, 45), metal, DECO)
	if o.light ~= false then B.light(g, o.glow or C.warm, 18, 1.1) end
	return m
end

-- Ranch fence between two points {x, z} at ground y. Two rails, posts every ~7 studs.
function S.fence(parent, a, b, y, r, o)
	o = o or {}
	local m = model(parent, "Fence")
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local len = math.sqrt(dx * dx + dz * dz)
	local cf = CFrame.lookAt(Vector3.new(a[1], y, a[2]), Vector3.new(b[1], y, b[2]))
	local post, rail, h = o.post or C.wood2, o.rail or C.wood, o.h or 3.2
	local n = math.max(1, math.floor(len / (o.gap or 7) + 0.5))
	for k = 0, n do part(m, "Post", 1, h + r.f(-0.1, 0.25), 1, cf * CFrame.new(0, h / 2, -len * k / n), post, { pat = "W" }) end
	part(m, "Rail", 0.5, 0.62, len, cf * CFrame.new(0.06, h * 0.78, -len / 2), rail, { pat = "W" })
	part(m, "Rail", 0.46, 0.6, len, cf * CFrame.new(-0.05, h * 0.4, -len / 2), rail, { pat = "W" })
	return m
end

-- Arched plank bridge from a to b (Vector3 deck ends). o: width, rise, planks colours, post
function S.bridge(parent, a, b, r, o)
	o = o or {}
	local m = model(parent, o.name or "Bridge")
	local w, rise = o.width or 12, o.rise or 0
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = flat.Magnitude
	local n = math.max(4, math.floor(len / (o.plank or 3.4) + 0.5))
	local wood, wood2, post = o.wood or C.plank, o.wood2 or C.wood, o.post or C.wood2
	local function pt(t) return a:Lerp(b, t) + Vector3.new(0, math.sin(t * math.pi) * rise, 0) end
	local step = len / n
	local side = flat.Unit:Cross(Vector3.new(0, 1, 0))
	for k = 1, n do
		local p, q = pt((k - 1) / n), pt(k / n)
		local mid = p:Lerp(q, 0.5)
		local cf = CFrame.lookAt(mid, mid + (q - p))
		part(m, "Plank", w + (k % 3) * 0.3, 0.7, (q - p).Magnitude + (if k % 2 == 0 then 0.25 else -0.2), cf * CFrame.new(((k * 7) % 3 - 1) * 0.12, -0.35 - (k % 2) * 0.06, 0), if k % 2 == 0 then wood else wood2, { pat = "S" })
	end
	-- beams, posts and rails follow the arch in a few long pieces
	local bays = o.bays or math.max(2, math.floor(len / 11 + 0.5))
	local spans = if rise == 0 then 1 else bays -- a level bridge needs only one rail per side
	for k = 0, spans - 1 do
		local p, q = pt(k / spans), pt((k + 1) / spans)
		local mid = p:Lerp(q, 0.5)
		local L = (q - p).Magnitude + 0.3
		local cf = CFrame.lookAt(mid, mid + (q - p))
		for _, s in { -1, 1 } do
			part(m, "Beam", 0.9, 1, L, cf * CFrame.new(s * (w / 2 - 0.9), -1.1 - (k % 2) * 0.02, 0), post, { pat = "W", deco = true })
			part(m, "Rail", 0.6, 0.7, L, cf * CFrame.new(s * (w / 2 - 0.1), 3.1 + (k % 2) * 0.02, 0), wood, { pat = "W" })
			part(m, "Rail", 0.5, 0.55, L, cf * CFrame.new(s * (w / 2 - 0.1), 1.6 + (k % 2) * 0.02, 0), wood, { pat = "W" })
		end
	end
	for k = 0, bays do
		local p = pt(k / bays)
		for _, s in { -1, 1 } do
			part(m, "Post", 1.1, 5.2, 1.1, CFrame.lookAt(p, p + flat) * CFrame.new(s * (w / 2 - 0.1), 1.5, 0), post, { pat = "W" })
			if o.caps then part(m, "PostCap", 1.5, 0.5, 1.5, CFrame.lookAt(p, p + flat) * CFrame.new(s * (w / 2 - 0.1), 4.3, 0), o.caps, { pat = "W", deco = true }) end
		end
	end
	return m
end

-- Thin board with text on its front face, dark frame, optional gold trim. cf = centre.
function S.sign(parent, cf, w, h, key, o)
	o = o or {}
	local m = model(parent, "Sign")
	part(m, "Frame", w + 1.2, h + 1.2, 0.9, cf * CFrame.new(0, 0, 0.35), o.frame or C.woodD, DECO)
	part(m, "Frame", w + 2, h * 0.5, 0.7, cf * CFrame.new(0, 0, 0.4), o.frame or C.woodD, DECO)
	local board = part(m, "Board", w, h, 0.6, cf * CFrame.new(0, 0, -0.1), o.color or C.wood, { deco = true, pat = "N" })
	m.PrimaryPart = board
	B.text(board, key, o.text)
	return m, board
end

-- Pixel art from rows of characters, runs merged along x. cf = centre, faces -Z (seen from the front: left column = +X side).
function S.pixels(parent, name, cf, rows, px, depth, colors, o)
	local m = model(parent, name)
	local H, W = #rows, #rows[1]
	for y, row in rows do
		local x = 1
		while x <= W do
			local ch = string.sub(row, x, x)
			local x1 = x
			while x1 < W and string.sub(row, x1 + 1, x1 + 1) == ch do x1 += 1 end
			if colors[ch] then
				part(m, "Px", (x1 - x + 1) * px, px * 1.02, depth, cf * CFrame.new((W / 2 - (x + x1 - 1) / 2) * px, (H / 2 - y + 0.5) * px, (y % 2) * 0.03), colors[ch], o or { deco = true, pat = "N", neon = true })
			end
			x = x1 + 1
		end
	end
	return m
end

function S.banner(parent, cf, color, o)
	o = o or {}
	local m = model(parent, "Banner")
	local h = o.h or 15
	m.PrimaryPart = part(m, "Foot", 2.2, 1.2, 2.2, cf * CFrame.new(0, 0.6, 0), C.stoneD, { pat = "W" })
	part(m, "Pole", 0.7, h, 0.7, cf * CFrame.new(0, h / 2 + 0.5, 0), C.ink, { deco = true, pat = "W" })
	part(m, "Arm", 5, 0.5, 0.5, cf * CFrame.new(0, h - 0.6, -0.5), C.ink, DECO)
	part(m, "Cloth", 4, h * 0.48, 0.3, cf * CFrame.new(0, h * 0.74 - 0.6, -0.7), color, { deco = true, pat = "S", anim = { "Sway", 0.8, 2 } })
	part(m, "Trim", 4.2, 0.6, 0.4, cf * CFrame.new(0, h * 0.52, -0.72), C.gold, DECO)
	part(m, "Emblem", 1.6, 1.6, 0.4, cf * CFrame.new(0, h * 0.76, -0.78) * CFrame.Angles(0, 0, math.rad(45)), C.gold, DECO)
	part(m, "Finial", 1.1, 1.1, 1.1, cf * CFrame.new(0, h + 0.9, 0) * CFrame.Angles(0, math.rad(45), 0), C.gold, DECO)
	return m
end

function S.crate(parent, cf, s, color, fill)
	local m = model(parent, "Crate")
	m.PrimaryPart = part(m, "Box", s, s * 0.8, s, cf * CFrame.new(0, s * 0.4, 0), color or C.wood, { pat = "W" })
	part(m, "Band", s + 0.24, s * 0.16, s + 0.24, cf * CFrame.new(0, s * 0.16, 0), C.woodD, DECO)
	part(m, "Band", s + 0.24, s * 0.16, s + 0.24, cf * CFrame.new(0, s * 0.7, 0), C.woodD, DECO)
	if fill then
		for k = 0, 3 do part(m, "Goods", s * 0.36, s * 0.34, s * 0.36, cf * at((k % 2 - 0.5) * s * 0.42, s * 0.88 + k * 0.03, (math.floor(k / 2) - 0.5) * s * 0.42, k * 30), fill, { deco = true, pat = "S" }) end
	end
	return m
end

function S.barrel(parent, cf, k, color)
	local m = model(parent, "Barrel")
	m.PrimaryPart = part(m, "Body", 2.4 * k, 3.2 * k, 2.4 * k, cf * CFrame.new(0, 1.6 * k, 0), color or C.wood, { pat = "W" })
	part(m, "Body", 2.42 * k, 3.1 * k, 2.42 * k, cf * at(0, 1.6 * k, 0, 45), color or C.wood, DECO)
	part(m, "Hoop", 2.7 * k, 0.4 * k, 2.7 * k, cf * CFrame.new(0, 0.8 * k, 0), C.ink, DECO)
	part(m, "Hoop", 2.7 * k, 0.4 * k, 2.7 * k, cf * CFrame.new(0, 2.4 * k, 0), C.ink, DECO)
	return m
end

function S.bench(parent, cf)
	local m = model(parent, "Bench")
	m.PrimaryPart = part(m, "Seat", 7, 0.5, 2, cf * CFrame.new(0, 1.7, 0), C.plank, { pat = "W" })
	part(m, "Back", 7, 1.3, 0.4, cf * CFrame.new(0, 3, 1) * CFrame.Angles(math.rad(-15), 0, 0), C.plank, DECO)
	for _, s in { -1, 1 } do part(m, "Leg", 0.9, 1.5, 1.9, cf * CFrame.new(s * 2.8, 0.75, 0), C.stoneD, DECO) end
	return m
end

-- Striped awning: slabs pitched forward, hanging scallops. cf = top back edge centre, slopes down towards -Z.
function S.awning(parent, cf, w, d, c1, c2, n)
	local m = model(parent, "Awning")
	n = n or math.floor(w / 2.2 + 0.5)
	local sw = w / n
	for k = 1, n do
		local x = (k - 0.5) * sw - w / 2
		local col = if k % 2 == 1 then c1 else c2
		part(m, "Stripe", sw, 0.5, d, cf * CFrame.new(x, 0, 0) * CFrame.Angles(math.rad(-30), 0, 0) * CFrame.new(0, -(k % 2) * 0.05, -d / 2), col, { deco = true, pat = "S" })
		part(m, "Scallop", sw - 0.06, 1.3, 0.5, cf * CFrame.new(x, -d * 0.5 - 0.45, -d * 0.866 + 0.05), col, { deco = true, pat = "S" })
	end
	return m
end

-- Framed window with a warm lit pane, sill and lintel. cf = centre on the wall face, faces -Z.
function S.window(parent, cf, w, h, o)
	o = o or {}
	local m = model(parent, "Window")
	part(m, "Pane", w, h, 0.4, cf * CFrame.new(0, 0, -0.05), o.pane or C.warm, { deco = true, pat = "N", neon = o.lit ~= false })
	for _, s in { -1, 1 } do part(m, "Jamb", 0.6, h + 0.2, 0.7, cf * CFrame.new(s * w / 2, 0, -0.15), o.frame or C.woodD, DECO) end
	part(m, "Head", w + 1.4, 0.7, 0.9, cf * CFrame.new(0, h / 2, -0.2), o.frame or C.woodD, DECO)
	part(m, "Sill", w + 1.6, 0.6, 1.2, cf * CFrame.new(0, -h / 2, -0.3), o.frame or C.woodD, DECO)
	part(m, "Bar", 0.3, h, 0.5, cf * CFrame.new(0, 0, -0.12), o.frame or C.woodD, DECO)
	return m
end

-- Gable roof built from stepped courses. cf = centre at wall top, ridge along X. w = length (x), d = depth (z).
function S.roof(parent, cf, w, d, rows, color, color2, o)
	o = o or {}
	local m = model(parent, "Roof")
	local over, rh = o.over or 1.4, o.rowH or 1.3
	for k = 1, rows do
		local dd = (d + over * 2) * (1 - (k - 1) / (rows + 0.4))
		local ww = w + over * 2 - (k - 1) * (o.hip or 0.3)
		part(m, "Course" .. k, ww, rh, dd, cf * CFrame.new(0, (k - 0.5) * rh - 0.05 * k, 0), if k % 2 == 0 then color2 else color, { pat = "S" })
	end
	part(m, "Ridge", w + over * 2 - rows * (o.hip or 0.3) + 0.8, 0.8, 1.6, cf * CFrame.new(0, rows * rh - 0.05 * rows + 0.2, 0), o.ridge or C.woodD, DECO)
	return m
end

-- Dimensional portal: a round gate of blocks with a dark, turning heart. cf = ground centre, faces -Z (players walk in from -Z).
-- o: to, color, color2, stone, stoneD, trim, signKey, r, style (ruin | infernal | celestial | eclipse | void | threshold)
function S.portal(parent, cf, o)
	local m = model(parent, "Portal_" .. o.to, "Model", "Atomic")
	local st, sd, col, col2, trim = o.stone or C.stone, o.stoneD or C.stoneD, o.color, o.color2 or C.white, o.trim or C.gold
	local R = o.r or 5.6
	local cy = R + 1.5
	local style = o.style or "threshold"
	local heart = cf * CFrame.new(0, cy, 0)
	part(m, "Step", R * 2 + 9, 0.7, 8, cf * CFrame.new(0, 0.36, 0), sd, { pat = "S" })
	part(m, "Step", R * 2 + 6, 0.6, 5.6, cf * CFrame.new(0, 1, 0), st, { pat = "S" })
	-- the gate: 12 blocks, the lowest three inside the steps
	M.ring(m, "Gate", heart * CFrame.new(0, 0, 0.6), R + 0.5, 12, st, { w = 2.2, d = 3, color2 = sd, gaps = { [5] = true, [6] = true, [7] = true, [2] = style == "ruin" or style == "void" }, opts = { pat = "S" } })
	for _, s in { -1, 1 } do
		part(m, "Buttress", 3.4, cy * 0.8, 4.6, cf * CFrame.new(s * (R + 2), cy * 0.4 + 0.6, 0.6), sd, { pat = "U" })
		part(m, "ButtressCap", 4, 0.8, 5.2, cf * CFrame.new(s * (R + 2), cy * 0.8 + 0.9, 0.6), trim, DECO)
		part(m, "Gem", 1.3, 1.3, 0.8, cf * CFrame.new(s * (R + 2), cy * 0.46 + 0.8, -1.8) * CFrame.Angles(0, 0, math.rad(45)), col, { neon = true, deco = true })
	end
	part(m, "Back", R * 1.7, R * 1.7, 0.6, heart * CFrame.new(0, 0, 1.9), rgb(18, 13, 30), { pat = "N" })
	for k = 0, 7 do
		part(m, "Ring", R * 0.84, 0.7, 0.9, heart * CFrame.new(0, 0, -0.5) * CFrame.Angles(0, 0, math.rad(k * 45)) * CFrame.new(0, R * 0.98, 0), col2, { neon = true, deco = true })
	end
	local disc = part(m, "Disc", 0.5, R * 1.94, R * 1.94, heart * CFrame.new(0, 0, 0.4) * CFrame.Angles(0, math.rad(90), 0), col, { kind = "Cyl", neon = true, deco = true, t = 0.1 })
	B.light(disc, col, 24, 1.6)
	part(m, "Core", 0.5, R * 0.62, R * 0.62, heart * CFrame.new(0, 0, 0.05) * CFrame.Angles(0, math.rad(90), 0), rgb(18, 13, 30), { kind = "Cyl", deco = true, pat = "N" })
	local swirl = model(m, "Swirl")
	for k = 0, 8 do -- one continuous spiral, never separate arms
		local rr = R * (0.34 + k * 0.05)
		part(swirl, "Arc", rr * 0.98, 0.6, 0.3, heart * CFrame.new(0, 0, -0.06 - k * 0.02) * CFrame.Angles(0, 0, math.rad(k * 50)) * CFrame.new(0, rr, 0), col2, { neon = true, deco = true, t = 0.12 + k * 0.03 })
	end
	swirl.PrimaryPart = B.ghost(swirl, "Pivot", 0.4, 0.4, 0.4, heart)
	B.anim(swirl, "Spin", 0.6, 1)
	-- what each world does to its gate
	local top = heart * CFrame.new(0, R + 1.6, 0.6)
	if style == "infernal" then
		for _, s in { -1, 1 } do M.horn(m, heart * CFrame.new(s * (R * 0.8), R * 0.9, 0.6) * CFrame.Angles(0, 0, math.rad(-s * 48)), R * 1.5, R * 0.3, -s, C.cream, rgb(255, 140, 60)) end
		part(m, "Crest", 2.4, 2.4, 3.4, top * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(45)), col, { neon = true, deco = true })
	elseif style == "celestial" then
		for _, s in { -1, 1 } do M.wing(m, heart * CFrame.new(s * (R + 1), 1, 1.4), R * 1.7, 4, s, C.white, trim) end
		M.halo(m, top * CFrame.new(0, 3.4, 0), R * 0.55, 10, trim, { tilt = 12 })
	elseif style == "eclipse" then
		M.eclipse(m, top * CFrame.new(0, 3.2, 0), 2.5, { color = col2, n = 10 })
	elseif style == "ruin" or style == "void" then
		local a = heart * CFrame.new(0, 0, 0.6) * CFrame.Angles(0, 0, math.rad(-62))
		local f = part(m, "Drift", 3, 2.2, 2.8, a * CFrame.new(0, R + 2.6, 0) * CFrame.Angles(0, 0, math.rad(15)), st, { deco = true, pat = "S", anim = { "Bob", 0.4, 0.4 } })
		part(m, "DriftRune", 0.9, 0.9, 0.3, f.CFrame * CFrame.new(0, 0, -1.5) * CFrame.Angles(0, 0, math.rad(45)), col, { neon = true, deco = true })
		for k, s in { -1, 0.2, 0.5 } do part(m, if style == "ruin" then "Ivy" else "Splinter", 1.3, 3 + k, 0.7, heart * CFrame.new(s * R * 1.05, R * 0.5 - k * 0.5, -1.3), if style == "ruin" then C.shrub[k] else col, if style == "ruin" then { deco = true, pat = "S" } else { neon = true, deco = true }) end
	else
		for k = -2, 2 do N.pyramid(m, "Crown", heart * CFrame.new(0, 0, 0.6) * CFrame.Angles(0, 0, math.rad(-k * 21)) * CFrame.new(0, R + 1.5, 0), 1.6, if k == 0 then 4.4 else 3 - math.abs(k) * 0.4, trim, DECO) end
	end
	m.PrimaryPart = B.ghost(m, "PortalTrigger", R * 2 - 1, cy * 2 - 1, 3, cf * CFrame.new(0, cy + 0.6, -0.6), { touch = true, tag = "Portal", attr = { To = o.to } })
	if o.signKey then S.sign(m, cf * CFrame.new(0, cy * 2 + 8.4, -1.2), 11, 3, o.signKey, { frame = o.stoneD or C.ink, color = o.signColor or sd }) end
	return m
end

-- Lobby shop. cf = ground centre of the front counter line; the building extends to +Z.
-- o: w, d, h, wall, wall2, roof, roof2, stripe1, stripe2, signKey, subKey, panel, icon {rows, colors, px}, frame
function S.shop(parent, name, cf, o)
	local m = model(parent, name, "Model", "Atomic")
	local w, d, h = o.w or 24, o.d or 15, o.h or 12
	local wall, timber = o.wall or C.stone, o.frame or C.ink
	-- plinth with two steps
	part(m, "Plinth", w + 5, 1, d + 9, cf * CFrame.new(0, 0.5, d / 2 - 2), C.stoneD, { pat = "U" })
	part(m, "Plinth", w + 3, 0.5, d + 6.6, cf * CFrame.new(0, 1.2, d / 2 - 1.6), C.stone, { pat = "S" })
	part(m, "Step", 9, 0.55, 3, cf * CFrame.new(0, 0.28, -7.6), C.stone, { pat = "S" })
	local g = 1.45 -- floor level
	local walls = model(m, "Walls")
	for _, s in { -1, 1 } do part(walls, "SideWall", 1, h, d - 1, cf * CFrame.new(s * (w / 2 - 0.5), g + h / 2, d / 2), wall, { pat = "S" }) end
	part(walls, "BackWall", w - 1, h, 1, cf * CFrame.new(0, g + h / 2, d - 0.6), wall, { pat = "S" })
	part(walls, "Header", w - 1, h - 7.4, 1, cf * CFrame.new(0, g + 7.4 + (h - 7.4) / 2, 0.8), wall, { pat = "S" })
	part(walls, "Ceiling", w - 1.6, 0.6, d - 2, cf * CFrame.new(0, g + h - 0.6, d / 2), C.woodD, { deco = true })
	part(walls, "InsideGlow", w - 2.2, 6.6, 0.5, cf * CFrame.new(0, g + 3.9, d - 1.4), o.inside or B.rgb(96, 78, 140), { deco = true, pat = "S" })
	local tim = model(m, "Timber")
	for _, sx in { -1, 1 } do
		for _, z in { 0.7, d - 0.7 } do part(tim, "Post", 1.5, h + 0.2, 1.5, cf * CFrame.new(sx * (w / 2 - 0.5), g + h / 2, z), timber, { pat = "W" }) end
		part(tim, "SideBand", 1.3, 0.8, d - 1.4, cf * CFrame.new(sx * (w / 2 - 0.5), g + 7.6, d / 2), timber, DECO)
		part(tim, "SideFoot", 1.4, 1.4, d - 1.4, cf * CFrame.new(sx * (w / 2 - 0.5), g + 0.7, d / 2), C.stoneD, DECO)
		S.window(m, cf * CFrame.new(sx * (w / 2), g + 4.6, d / 2) * CFrame.Angles(0, math.rad(-90 * sx), 0), 4, 3.6, { frame = timber })
		part(tim, "InnerPost", 1, 7.4, 1, cf * CFrame.new(sx * (w / 2 - 5), g + 3.7, 0.7), timber, { pat = "W" })
	end
	part(tim, "Beam", w + 0.6, 1, 1.5, cf * CFrame.new(0, g + 7.6, 0.6), timber, { pat = "W" })
	part(tim, "TopBeam", w + 0.4, 1, 1.4, cf * CFrame.new(0, g + h - 0.3, 0.7), timber, { pat = "W" })
	-- counter with goods
	local ctr = model(m, "Counter")
	part(ctr, "Front", w - 3, 2.8, 1.8, cf * CFrame.new(0, g + 1.4, -0.4), o.counter or C.wood, { pat = "W" })
	part(ctr, "Top", w - 2, 0.5, 3, cf * CFrame.new(0, g + 3, -0.5), C.plank, { pat = "S" })
	for k = -2, 2 do part(ctr, "Panel", (w - 6) / 5.6, 1.7, 0.3, cf * CFrame.new(k * (w - 4) / 5, g + 1.4, -1.35), o.panel or C.wood2, DECO) end
	-- back shelves
	for k = 0, 1 do
		part(ctr, "Shelf", w - 5, 0.4, 1.8, cf * CFrame.new(0, g + 3.6 + k * 2.5, d - 2.4), C.woodD, DECO)
		for q = 0, 4 do
			local col = (o.goods or { C.red, C.gold, C.crystal[1], C.violet[1], C.leaf[2] })[(q + k * 2) % #(o.goods or { 1, 2, 3, 4, 5 }) + 1]
			part(ctr, "Goods", 1.4, 1.3 + (q % 2) * 0.4, 1.1, cf * at((q - 2) * (w - 8) / 4.4, g + 4.4 + k * 2.5 + (q % 2) * 0.2, d - 2.5, q * 15), col, { deco = true, pat = "S" })
		end
	end
	S.awning(m, cf * CFrame.new(0, g + 8.6, 0), w + 1.4, 5.4, o.stripe1 or C.red, o.stripe2 or C.slate, o.stripes)
	-- roof
	local eave = cf * CFrame.new(0, g + h, d / 2 - 0.3)
	local rows = o.rows or 4
	local r1, r2 = o.roof or C.slate, o.roof2 or C.stoneD
	S.roof(m, eave, w, d, rows, r1, r2, { ridge = C.gold, hip = 1.6, over = 1.8 })
	part(m, "EaveTrim", w + 4.2, 0.5, d + 4.2, eave * CFrame.new(0, -0.1, 0), C.gold, DECO)
	N.pyramid(m, "Spire", eave * CFrame.new(0, rows * 1.3, 0), 6, 11, r1, DECO)
	part(m, "SpireBand", 6.6, 0.7, 6.6, eave * CFrame.new(0, rows * 1.3 + 0.6, 0), C.gold, DECO)
	for _, s in { -1, 1 } do N.pyramid(m, "Horn", eave * CFrame.new(s * (w / 2 + 0.6), 0.2, -d / 2), 2.2, 5.4, r2, DECO) end
	-- sign with sub line and pixel icon above
	local sy = g + h + 2.6
	S.sign(m, cf * CFrame.new(0, sy, -2.4), 15, 4, o.signKey, { frame = C.gold, color = o.signColor or C.ink })
	part(m, "SignArm", 1, 1, 3, cf * CFrame.new(-6, sy - 0.8, -0.8), timber, DECO)
	part(m, "SignArm", 1, 1, 3, cf * CFrame.new(6, sy - 0.8, -0.8), timber, DECO)
	if o.subKey then S.sign(m, cf * CFrame.new(0, g + 1.45, -1.75), w * 0.5, 1.9, o.subKey, { frame = timber, color = C.slate, text = C.cream }) end
	if o.icon then
		local px = o.icon.px or 0.7
		S.pixels(m, "Icon", cf * CFrame.new(0, sy + 3 + #o.icon.rows * px / 2, -2.4), o.icon.rows, px, 0.8, o.icon.colors)
	end
	m.PrimaryPart = B.ghost(m, "Stand_" .. o.panel_id, w - 4, 6, 6, cf * CFrame.new(0, g + 3, -4.4), { tag = "Stand", attr = { Panel = o.panel_id } })
	return m
end

-- Glowing marks: an eye with a slit pupil, or separated gems. Never a stroke through another shape, so nothing can read
-- as a cross or any other real-world symbol from any side. Use this for every glyph in the world. cf = wall surface, faces -Z.
function S.mark(parent, cf, s, kind, color)
	local o = { neon = true, deco = true }
	local function gem(x, y, w) part(parent, "Glyph", w, w, 0.36, cf * CFrame.new(x * s, y * s, -0.05) * CFrame.Angles(0, 0, math.rad(45)), color, o) end
	if kind == "eye" then
		part(parent, "Glyph", s * 0.2, s * 0.46, 0.36, cf * CFrame.new(0, 0, -0.05), color, o)
		for _, q in { -1, 1 } do
			for _, v in { -1, 1 } do part(parent, "Lid", s * 0.56, s * 0.12, 0.36, cf * CFrame.new(q * s * 0.28, v * s * 0.36, -0.05) * CFrame.Angles(0, 0, math.rad(-q * v * 30)), color, o) end
		end
	elseif kind == "gems" then
		gem(0, 0.42, s * 0.42)
		gem(0, -0.3, s * 0.56)
	else
		gem(0, 0, s)
	end
end

-- Rune pillar: stepped obelisk with glowing glyph strips.
function S.runePillar(parent, cf, h, o)
	o = o or {}
	local m = model(parent, "RunePillar")
	local st, sd, glow = o.stone or C.slate, o.stoneD or C.ink, o.glow or C.purple
	local w = h * 0.24
	m.PrimaryPart = part(m, "Foot", w * 1.8, h * 0.08, w * 1.8, cf * CFrame.new(0, h * 0.04, 0), sd, { pat = "U" })
	part(m, "Foot", w * 1.45, h * 0.1, w * 1.45, cf * CFrame.new(0, h * 0.12, 0), st, { pat = "U" })
	part(m, "Shaft", w, h * 0.52, w, cf * CFrame.new(0, h * 0.42, 0), st, { pat = "S" })
	part(m, "Band", w * 1.2, h * 0.07, w * 1.2, cf * CFrame.new(0, h * 0.38, 0), sd, DECO)
	part(m, "Head", w * 1.35, h * 0.1, w * 1.35, cf * CFrame.new(0, h * 0.7, 0), sd, { pat = "U" })
	part(m, "Head", w * 1.1, h * 0.14, w * 1.1, cf * CFrame.new(0, h * 0.8, 0), st, { pat = "U" })
	part(m, "Cap", w * 1.3, h * 0.05, w * 1.3, cf * CFrame.new(0, h * 0.88, 0), sd, DECO)
	N.pyramid(m, "Tip", cf * CFrame.new(0, h * 0.9, 0), w * 0.9, h * 0.12, st, DECO)
	for k = 0, 3 do
		local f = cf * CFrame.Angles(0, math.rad(90 * k), 0)
		S.mark(m, f * CFrame.new(0, h * 0.53, -w / 2), w * 0.62, if k % 2 == 0 then "eye" else "gems", glow)
		if k == 0 then S.mark(m, f * CFrame.new(0, h * 0.24, -w / 2), w * 0.42, "gem", glow) end
	end
	if o.light ~= false then B.light(m:FindFirstChild("Glyph"), glow, h * 0.8, 1.2) end
	return m
end

-- Ruined column. broken = fraction of the full height left.
function S.column(parent, cf, h, w, c1, c2, broken)
	local m = model(parent, "Column")
	m.PrimaryPart = part(m, "Foot", w * 1.6, w * 0.6, w * 1.6, cf * CFrame.new(0, w * 0.3, 0), c2, { pat = "U" })
	local hh = h * (broken or 1)
	part(m, "Shaft", w, hh, w, cf * CFrame.new(0, hh / 2 + w * 0.5, 0), c1, { pat = "S" })
	part(m, "Shaft", w * 0.98, hh - 0.6, w * 0.98, cf * at(0, hh / 2 + w * 0.4, 0, 45), c1, DECO)
	if broken and broken < 1 then
		part(m, "Break", w * 0.98, w * 0.7, w * 0.98, cf * CFrame.new(0, hh + w * 0.84, 0), c1, { kind = "Wedge", deco = true })
	else
		part(m, "Cap", w * 1.5, w * 0.5, w * 1.5, cf * CFrame.new(0, hh + w * 0.7, 0), c2, { pat = "U" })
	end
	return m
end

-- Icons (left to right as the player sees them)
S.icons = {
	cart = { "GG.......", ".G.......", ".GGGGGGGG", ".GGGGGGGG", ".GGGGGGG.", "..GGGGGG.", "..G......", ".GGGGGGGG", "..DD..DD.", "..DD..DD." },
	trophy = { ".GGGGGGG.", "GGGGGGGGG", "G.GGGGG.G", "G.GGGGG.G", "GGGGGGGGG", "..GGGGG..", "...GGG...", "....G....", "..DDDDD..", "..DDDDD.." },
	coin = { "..GGGG..", ".GGGGGG.", "GGGDDGGG", "GGDGGGGG", "GGGDDGGG", "GGGGGDGG", "GGGDDGGG", ".GGGGGG.", "..GGGG.." },
	star = { "....G....", "...GGG...", "...GGG...", "GGGGGGGGG", ".GGGGGGG.", "..GGGGG..", "..GGGGG..", ".GGG.GGG.", ".GG...GG." },
	hammer = { ".GGGGGG..", "GGGGGGGG.", "GGGGGGGG.", ".G..DD...", "....DD...", "....DD...", "....DD...", "....DD...", "....DD..." },
	scroll = { ".GGGGGGG.", "GG.....GG", ".GDDDDDG.", ".G.....G.", ".GDDDD.G.", ".G.....G.", ".GDDDDDG.", "GG.....GG", ".GGGGGGG." },
	eye = { "....GGG....", "..GGGGGGG..", ".GG.GGG.GG.", "GG.GGDGG.GG", "G..GGDGG..G", "GG.GGDGG.GG", ".GG.GGG.GG.", "..GGGGGGG..", "....GGG...." },
	mask = { "GG.....GG", "GGGGGGGGG", "G..GGG..G", "GG.GGG.GG", "GGGGGGGGG", ".GGGGDGG.", ".GG...DG.", "..GGGGD..", "...GGG..." },
	flame = { "....G....", "...GG....", "..GGG..G.", "..GGGGGG.", ".GGGDGGGG", ".GGDDDGGG", ".GGDDDDGG", "..GDDDGG.", "...GGGG.." },
	leaf = { "......GGG", "...GGGGGG", "..GGGGDGG", ".GGGGDGGG", ".GGGDGGG.", ".GGDGGGG.", ".GDGGGG..", ".DGGG....", "D........" },
	sun = { "G...G...G", ".G.....G.", "...GGG...", "..GGGGG..", "G.GGGGG.G", "..GGGGG..", "...GGG...", ".G.....G.", "G...G...G" },
	snow = { "....G....", ".G..G..G.", "..G.G.G..", "...GGG...", "GGGGGGGGG", "...GGG...", "..G.G.G..", ".G..G..G.", "....G...." },
}
return S
