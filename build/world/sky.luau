-- Backdrop: floating islands with waterfalls and a small castle around the lobby. Persistent, so it never streams out; nothing here is reachable.
local B = require("../lib/brick")
local N = require("../lib/nature")
local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb
local FAR = { deco = true, pat = "S", shadow = false }

local function castle(m, cf)
	local g = model(m, "SkyCastle")
	local wall, wall2, roof, roof2 = rgb(214, 204, 236), rgb(188, 176, 218), rgb(120, 96, 200), rgb(255, 178, 84)
	local function tower(x, z, w, h, c)
		part(g, "Tower", w, h, w, cf * CFrame.new(x, h / 2, z), wall, FAR)
		part(g, "Crown", w * 1.24, h * 0.07 + 1, w * 1.24, cf * CFrame.new(x, h, z), wall2, FAR)
		N.pyramid(g, "Spire", cf * CFrame.new(x, h + h * 0.035 + 0.5, z), w * 1.2, w * 1.7, c, FAR)
		part(g, "Window", w * 0.26, w * 0.5, 0.6, cf * CFrame.new(x, h * 0.7, z - w / 2 - 0.1), C.warm, { neon = true, deco = true })
	end
	part(g, "Keep", 34, 26, 26, cf * CFrame.new(0, 13, 4), wall, FAR)
	part(g, "KeepBand", 36, 3, 28, cf * CFrame.new(0, 26.4, 4), wall2, FAR)
	part(g, "Upper", 22, 16, 18, cf * CFrame.new(0, 35, 5), wall, FAR)
	part(g, "UpperBand", 24, 2.4, 20, cf * CFrame.new(0, 43, 5), wall2, FAR)
	N.pyramid(g, "Roof", cf * CFrame.new(0, 44, 5), 24, 22, roof2, FAR)
	part(g, "Door", 9, 13, 1, cf * CFrame.new(0, 6.5, -9.4), C.woodD, FAR)
	part(g, "DoorGlow", 6.4, 10, 1, cf * CFrame.new(0, 5.4, -9.8), C.warm, { neon = true, deco = true })
	tower(-23, -8, 12, 34, roof)
	tower(23, -8, 12, 34, roof)
	tower(-20, 18, 10, 48, roof2)
	tower(20, 18, 10, 44, roof)
	for _, s in { -1, 1 } do part(g, "Flag", 0.6, 5, 9, cf * CFrame.new(s * 23, 61, -12), C.red, { deco = true, pat = "S", shadow = false, anim = { "Sway", 0.8, 2 } }) end
end

return function(map)
	local r = B.rng(606)
	local m = model(map, "Sky", "Model", "Persistent")
	-- angle (0 = +Z, spawn looks towards 180), distance, height, width
	local isles = {
		{ 157, 470, 74, 118, "castle" }, { 200, 500, 92, 104, "falls" }, { 180, 640, 128, 84, "falls" }, { 228, 560, 60, 92, "trees" }, { 130, 600, 104, 88, "trees" },
		{ 262, 520, 88, 78, "falls" }, { 98, 520, 70, 82, "falls" }, { 40, 540, 86, 90, "trees" }, { 320, 540, 72, 84, "falls" }, { 0, 620, 96, 96, "trees" },
	}
	for k, q in isles do
		local a = math.rad(q[1])
		local x, z = math.sin(a) * q[2], math.cos(a) * q[2]
		local yaw = math.deg(math.atan2(x, z)) -- front looks back at the lobby
		N.islet(m, "SkyIsland", x, q[3], z, q[4], r, { yaw = yaw, cap = if k % 2 == 0 then C.grass else C.grass3 }, function(im, cf)
			local w = q[4]
			part(im, "Shelf", w * 0.5, w * 0.12, w * 0.4, cf * CFrame.new(w * 0.2, w * 0.06, w * 0.12), C.rock[3], { pat = "R", deco = true })
			part(im, "ShelfGrass", w * 0.54, 2.4, w * 0.44, cf * CFrame.new(w * 0.2, w * 0.12 + 1, w * 0.12), C.grass2, FAR)
			if q[5] == "castle" then castle(im, cf * CFrame.new(-w * 0.06, 0, 0)) end
			if q[5] ~= "trees" then N.waterfall(im, cf * CFrame.new(w * 0.3, 0.6, -w * 0.42), w * 0.13, w * 1.05, r, { streaks = 3, foam = false }) end
			for t = 1, 2 do
				local tx = (t - 2) * w * 0.26 + (if q[5] == "castle" then w * 0.05 else 0)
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
	-- blocky clouds below and around the islands
	for k = 0, 7 do
		local a = math.rad(k * 45 + 14)
		local d = 380 + (k * 97 % 200)
		local c = at(math.sin(a) * d, -70 + (k * 53 % 60), math.cos(a) * d, k * 45)
		local cl = model(m, "Cloud")
		local s = 46 + (k * 31 % 40)
		part(cl, "Puff", s * 1.5, s * 0.2, s * 0.6, c, C.white, FAR)
		part(cl, "Puff", s * 0.8, s * 0.36, s * 0.56, c * CFrame.new(s * 0.1, s * 0.09, 1), C.white, FAR)
		part(cl, "Puff", s * 0.44, s * 0.3, s * 0.7, c * CFrame.new(-s * 0.42, s * 0.06, 0), C.white, FAR)
	end
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CastShadow = false end end -- too far away to matter
end
