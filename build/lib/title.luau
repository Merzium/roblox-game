-- The game logo as a floating block-letter sculpture.
local B = require("./brick")
local N = require("./nature")
local T = require("./terrain")
local roblox = require("@lune/roblox")
local CFrame = roblox.CFrame
local part, model, at, C, rgb = B.part, B.model, B.at, B.C, B.rgb

local FONT = {
	G = { ".###.", "##..#", "##...", "##.##", "##..#", "##..#", ".####" },
	R = { "####.", "##.##", "##.##", "####.", "##.##", "##.##", "##.##" },
	O = { ".###.", "##.##", "##.##", "##.##", "##.##", "##.##", ".###." },
	W = { "#...#", "#...#", "#.#.#", "#.#.#", "#.#.#", "#####", ".#.#." },
	S = { ".####", "##...", "##...", ".###.", "...##", "...##", "####." },
	T = { "#####", "#####", ".##..", ".##..", ".##..", ".##..", ".##.." },
	E = { "#####", "##...", "##...", "####.", "##...", "##...", "#####" },
	A = { ".###.", "##.##", "##.##", "#####", "##.##", "##.##", "##.##" },
	L = { "##...", "##...", "##...", "##...", "##...", "##...", "#####" },
	["&"] = { ".##..", "#..#.", "#..#.", ".##..", "#.#.#", "#..#.", ".##.#" },
}
local function word(m, cf, text, px, top, low, edge, plain)
	local w = #text * 6 - 1
	for q = 1, #text do
		local ch = string.sub(text, q, q)
		local rows = FONT[ch]
		local g = model(m, "Letter" .. ch)
		local ox = (w / 2 - (q - 1) * 6) * px
		T.rects(5, 7, function(i, j) return if string.sub(rows[j + 1], i + 1, i + 1) == "#" then (if j < 4 then 1 else 2) else nil end, 5, 7, function(i, j, i1, j1, k)
			local pw, ph = (i1 - i + 1) * px, (j1 - j + 1) * px
			local c = cf * CFrame.new(ox - (i + i1 + 1) / 2 * px, (3.5 - (j + j1 + 1) / 2) * px, 0)
			part(g, "Face", pw + 0.02, ph + 0.02, 1.6, c, if k == 1 then top else low, { deco = true, neon = true })
			if not plain then part(g, "Edge", pw + 0.9, ph + 0.9, 1.3, c * CFrame.new(0, -0.15, 0.7), edge, { deco = true, pat = "N", shadow = false }) end
		end)
	end
end

-- cf = centre of the sign, front -Z.
return function(parent, cf, r)
	local m = model(parent, "TitleSign", "Model", "Persistent")
	local slab = model(m, "Slab")
	m.PrimaryPart = part(slab, "Core", 46, 17, 4, cf, rgb(70, 66, 98), { pat = "R", deco = true })
	part(slab, "Core", 39, 21, 3.6, cf, rgb(82, 78, 114), { pat = "R", deco = true })
	part(slab, "Core", 50, 11, 3.4, cf * CFrame.new(0, -1, 0), rgb(82, 78, 114), { pat = "R", deco = true })
	part(slab, "Core", 26, 24.5, 3.2, cf * CFrame.new(0, -0.6, 0), rgb(60, 56, 86), { pat = "R", deco = true })
	for k, q in { { -22, 7, 15 }, { 22, 7.4, -15 }, { -22.5, -7, 30 }, { 22, -7.4, 45 }, { -12, -10.6, 15 }, { 11, -10.8, -15 }, { 0, -12.4, 45 } } do
		part(slab, "Chunk", 6, 5, 4.6, cf * CFrame.new(q[1], q[2], 0) * CFrame.Angles(0, 0, math.rad(q[3])), C.stoneD, { pat = "R", deco = true })
		if k > 4 then part(slab, "Drip", 2.6, 5, 2.6, cf * CFrame.new(q[1] + 0.6, q[2] - 3, 0) * CFrame.Angles(0, 0, math.rad(q[3])), rgb(82, 78, 114), { pat = "R", deco = true }) end
	end
	for f = 0, 1 do
		local face = cf * CFrame.Angles(0, math.rad(180 * f), 0)
		word(m, face * CFrame.new(0, 5, -2.8), "GROW", 1.62, rgb(236, 246, 255), rgb(112, 206, 250), rgb(30, 60, 140), f == 1)
		word(m, face * CFrame.new(-4, -6.1, -2.9), "STEAL", 1.3, rgb(255, 222, 74), rgb(250, 156, 36), rgb(140, 56, 30), f == 1)
		word(m, face * CFrame.new(18.6, -6.1, -2.9), "&", 1.1, rgb(170, 236, 104), rgb(110, 204, 74), rgb(34, 92, 40), f == 1)
	end
	local vines = model(m, "Vines")
	for k, q in { { -24, 9, 7 }, { -25.5, 3, 5.4 }, { -20, 12, 6 }, { 24, 9.5, 7 }, { 25.6, 3.4, 5.4 }, { 20, 12.2, 6 }, { -25, -8, 5 }, { 25, -8.4, 5 }, { -13.5, 12.6, 4.6 }, { 13.6, 12.8, 4.6 } } do
		part(vines, "Leaves", q[3], q[3] * 0.7, q[3] * 0.9, cf * CFrame.new(q[1], q[2], 0) * CFrame.Angles(0, 0, math.rad(k * 15)), C.leaf[k % 4 + 1], { deco = true })
		part(vines, "Leaves", q[3] * 0.66, q[3] * 0.95, q[3] * 1.06, cf * CFrame.new(q[1], q[2], 0) * CFrame.Angles(0, 0, math.rad(k * 15 + 30)), C.leaf[k % 4 + 1], { deco = true })
	end
	for _, q in { { -22, 9.5 }, { 23, 10 }, { 25, -6.6 }, { -24.6, -6 } } do
		for f = 0, 1 do
			N.flower(vines, cf * CFrame.new(q[1], q[2], (f * 2 - 1) * 3.4) * CFrame.Angles(math.rad(f * 180 - 90), 0, 0), C.pink[1], 1.7)
		end
	end
	local crown = model(m, "Crown")
	local c = cf * CFrame.new(0, 13.2, 0)
	local p = part(crown, "Band", 13, 2.6, 5, c, C.gold, { deco = true, pat = "S" })
	crown.PrimaryPart = p
	part(crown, "Brim", 14, 1, 6, c * CFrame.new(0, -1.3, 0), C.goldD, { deco = true, pat = "S" })
	for k = -2, 2 do
		local h = if k == 0 then 6.4 elseif math.abs(k) == 1 then 4.4 else 5.4
		N.pyramid(crown, "Spike", c * CFrame.new(k * 2.6, 1.2, 0), 2.9, h, C.gold, { deco = true, pat = "N" })
		part(crown, "Jewel", 1.3, 1.3, 1.3, c * CFrame.new(k * 2.6, 1.4 + h, 0) * CFrame.Angles(0, math.rad(45), 0), if k % 2 == 0 then C.red else C.cyan, { deco = true, pat = "N", neon = true })
	end
	for f = 0, 1 do part(crown, "Gem", 1.8, 1.8, 0.8, c * CFrame.new(0, 0, (f * 2 - 1) * 2.6) * CFrame.Angles(0, 0, math.rad(45)), C.red, { deco = true, pat = "N" }) end
	return m
end
