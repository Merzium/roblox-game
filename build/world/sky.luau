-- Backdrop: a devoured sun, a broken moon, a celestial temple, a burning citadel and chained islands. Persistent, so it never streams out; nothing here is reachable.
local B = require("../lib/brick")
local N = require("../lib/nature")
local M = require("../lib/mythic")
local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local FAR = { deco = true, pat = "S", shadow = false }

-- White spires round a gold dome of steps, wings folded behind it.
local function temple(m, cf)
	local g = model(m, "SkyTemple")
	local wall, wall2, trim = rgb(222, 216, 238), rgb(186, 178, 214), C.gold
	local function tower(x, z, w, h)
		part(g, "Tower", w, h, w, cf * CFrame.new(x, h / 2, z), wall, FAR)
		part(g, "Crown", w * 1.24, h * 0.05 + 1, w * 1.24, cf * CFrame.new(x, h, z), trim, FAR)
		N.pyramid(g, "Spire", cf * CFrame.new(x, h + h * 0.025 + 0.5, z), w * 1.05, w * 3, wall2, FAR)
		part(g, "Window", w * 0.24, h * 0.3, 0.6, cf * CFrame.new(x, h * 0.62, z - w / 2 - 0.1), C.cyan, { neon = true, deco = true })
	end
	for k = 0, 2 do part(g, "Base", 74 - k * 10, 4, 46 - k * 8, cf * CFrame.new(0, 2 + k * 4, 2), if k % 2 == 0 then wall2 else wall, FAR) end
	part(g, "Hall", 36, 30, 26, cf * CFrame.new(0, 27, 4), wall, FAR)
	for k = 0, 3 do part(g, "Dome", 34 - k * 8, 6, 25 - k * 6, cf * CFrame.new(0, 45 + k * 5.6, 4), if k % 2 == 0 then trim else wall, FAR) end
	part(g, "Door", 11, 20, 1, cf * CFrame.new(0, 22, -9.4), C.warm, { neon = true, deco = true })
	for _, s in { -1, 1 } do
		tower(s * 26, -10, 10, 46)
		tower(s * 22, 16, 9, 66)
		M.wing(g, cf * CFrame.new(s * 16, 40, 18), 62, 4, s, wall, trim, FAR)
	end
	M.ring(g, "Halo", cf * CFrame.new(0, 76, 8), 22, 16, trim, { w = 2.4, d = 1.6, gaps = { [8] = true }, opts = { neon = true, deco = true } })
end

-- Black towers with fire in the windows and horns on the gate.
local function citadel(m, cf)
	local g = model(m, "SkyCitadel")
	local wall, wall2, fire = rgb(70, 40, 58), rgb(98, 54, 66), rgb(255, 110, 40)
	for k, q in { { 0, 4, 24, 44 }, { -22, -4, 13, 58 }, { 21, -2, 14, 38 }, { -16, 18, 11, 74 }, { 18, 16, 12, 62 } } do
		local c = cf * CFrame.new(q[1], 0, q[2])
		part(g, "Tower", q[3], q[4], q[3], c * CFrame.new(0, q[4] / 2, 0), if k % 2 == 0 then wall2 else wall, FAR)
		part(g, "Ledge", q[3] * 1.2, 3, q[3] * 1.2, c * CFrame.new(0, q[4], 0), wall, FAR)
		for s = -1, 1, 2 do N.pyramid(g, "Fang", c * CFrame.new(s * q[3] * 0.42, q[4] + 1.5, 0), q[3] * 0.36, q[3] * 1.1, wall2, FAR) end
		part(g, "Slit", q[3] * 0.18, q[4] * 0.34, 0.6, c * CFrame.new(0, q[4] * 0.62, -q[3] / 2 - 0.1), fire, { neon = true, deco = true })
	end
	for _, s in { -1, 1 } do M.horn(g, cf * CFrame.new(s * 9, 46, -6) * CFrame.Angles(0, 0, math.rad(-s * 40)), 34, 6, -s, C.cream, fire) end
	part(g, "Mouth", 10, 16, 1, cf * CFrame.new(0, 8, -8.6), fire, { neon = true, deco = true })
end

return function(map)
	local r = B.rng(606)
	local m = model(map, "Sky", "Model", "Persistent")
	-- angle (0 = +Z, spawn looks towards 180), distance, height, width
	local isles = {
		{ 157, 470, 86, 128, "temple" }, { 200, 500, 92, 104, "falls" }, { 180, 640, 128, 84, "falls" }, { 218, 520, 76, 100, "citadel" }, { 130, 600, 104, 88, "trees" },
		{ 262, 520, 88, 78, "falls" }, { 98, 520, 70, 82, "falls" }, { 40, 540, 86, 90, "trees" }, { 320, 540, 72, 84, "falls" }, { 0, 620, 96, 96, "trees" },
	}
	for k, q in isles do
		local a = math.rad(q[1])
		local x, z = math.sin(a) * q[2], math.cos(a) * q[2]
		local yaw = math.deg(math.atan2(x, z)) -- front looks back at the lobby
		N.islet(m, "SkyIsland", x, q[3], z, q[4], r, { yaw = yaw, cap = if q[5] == "citadel" then rgb(118, 76, 86) elseif q[5] == "temple" then rgb(206, 200, 226) elseif k % 2 == 0 then C.grass else C.grass3 }, function(im, cf)
			local w = q[4]
			part(im, "Shelf", w * 0.5, w * 0.12, w * 0.4, cf * CFrame.new(w * 0.2, w * 0.06, w * 0.12), C.rock[3], { pat = "R", deco = true })
			part(im, "ShelfGrass", w * 0.54, 2.4, w * 0.44, cf * CFrame.new(w * 0.2, w * 0.12 + 1, w * 0.12), C.grass2, FAR)
			local built = q[5] == "temple" or q[5] == "citadel"
			if q[5] == "temple" then temple(im, cf * CFrame.new(-w * 0.04, 0, 0)) elseif q[5] == "citadel" then citadel(im, cf * CFrame.new(-w * 0.06, 0, 0)) end
			if q[5] ~= "trees" then N.waterfall(im, cf * CFrame.new(w * 0.3, 0.6, -w * 0.42), w * 0.13, w * 1.05, r, { streaks = 3, foam = false, color = if q[5] == "citadel" then rgb(255, 104, 36) else nil }) end
			if built then return end
			for t = 1, 2 do
				local tx = (t - 2) * w * 0.26
				local tz = if t == 2 then -w * 0.22 else w * 0.16
				local p = (cf * CFrame.new(tx, 0, tz)).Position
				local ty = if tx > 0 and tz > 0 then q[3] + w * 0.12 + 2.2 else q[3]
				if (k + t) % 2 == 0 then N.pine(im, p.X, ty, p.Z, r, { h = w * 0.36, tiers = 2 }) else N.tree(im, p.X, ty, p.Z, r, { h = w * 0.3 }) end
			end
		end)
	end
	for k = 0, 8 do -- small bobbing rocks in the middle distance
		local a = math.rad(k * 40 + 8)
		local d = 215 + (k * 61 % 70)
		local i = N.islet(m, "DriftIslet", math.sin(a) * d, 46 + (k * 43 % 70), math.cos(a) * d, 9 + k % 4 * 3, r, {})
		B.anim(i, "Bob", 0.2 + (k % 4) * 0.05, 2)
	end
	-- the sun has been eaten, and the moon did not survive it
	M.eclipse(m, B.face(-180, 330, -1050, 0, 0) * CFrame.Angles(math.rad(-15), 0, 0), 92, { n = 24, color = C.gold, color2 = rgb(255, 150, 90) })
	M.shatteredMoon(m, B.face(720, 300, 560, 0, 0), 70, rgb(208, 200, 236), C.cyan)
	-- blocky clouds below and around the islands
	for k = 0, 7 do
		local a = math.rad(k * 45 + 14)
		local d = 380 + (k * 97 % 200)
		local c = at(math.sin(a) * d, -70 + (k * 53 % 60), math.cos(a) * d, k * 45)
		local cl = model(m, "Cloud")
		local s = 46 + (k * 31 % 40)
		part(cl, "Puff", s * 1.5, s * 0.2, s * 0.6, c, rgb(176, 162, 214), FAR)
		part(cl, "Puff", s * 0.8, s * 0.36, s * 0.56, c * CFrame.new(s * 0.1, s * 0.09, 1), rgb(196, 180, 226), FAR)
		part(cl, "Puff", s * 0.44, s * 0.3, s * 0.7, c * CFrame.new(-s * 0.42, s * 0.06, 0), rgb(186, 170, 220), FAR)
	end
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CastShadow = false end end -- too far away to matter
end
