-- The game logo as a floating block-letter sculpture.
local B = require("./brick")
local M = require("./mythic")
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
	m.PrimaryPart = part(slab, "Core", 46, 17, 4, cf, rgb(46, 38, 66), { pat = "R", deco = true })
	part(slab, "Core", 39, 21, 3.6, cf, rgb(58, 48, 82), { pat = "R", deco = true })
	part(slab, "Core", 50, 11, 3.4, cf * CFrame.new(0, -1, 0), rgb(58, 48, 82), { pat = "R", deco = true })
	part(slab, "Core", 26, 24.5, 3.2, cf * CFrame.new(0, -0.6, 0), rgb(38, 30, 56), { pat = "R", deco = true })
	for k, q in { { -22, 7, 15 }, { 22, 7.4, -15 }, { -22.5, -7, 30 }, { 22, -7.4, 45 }, { -12, -10.6, 15 }, { 11, -10.8, -15 }, { 0, -12.4, 45 } } do
		part(slab, "Chunk", 6, 5, 4.6, cf * CFrame.new(q[1], q[2], 0) * CFrame.Angles(0, 0, math.rad(q[3])), C.stoneD, { pat = "R", deco = true })
		if k > 4 then part(slab, "Drip", 2.6, 5, 2.6, cf * CFrame.new(q[1] + 0.6, q[2] - 3, 0) * CFrame.Angles(0, 0, math.rad(q[3])), rgb(58, 48, 82), { pat = "R", deco = true }) end
	end
	for f = 0, 1 do
		local face = cf * CFrame.Angles(0, math.rad(180 * f), 0)
		word(m, face * CFrame.new(0, 5, -2.8), "GROW", 1.62, rgb(255, 246, 224), rgb(255, 206, 104), rgb(120, 62, 30), f == 1)
		word(m, face * CFrame.new(-4, -6.1, -2.9), "STEAL", 1.3, rgb(255, 150, 140), rgb(255, 64, 92), rgb(96, 14, 44), f == 1)
		word(m, face * CFrame.new(18.6, -6.1, -2.9), "&", 1.1, rgb(190, 250, 246), rgb(80, 214, 226), rgb(18, 70, 96), f == 1)
	end
	-- chains that hold it down, runes round the rim, an eclipse for a crown
	for _, q in { -1, 1 } do
		local top = (cf * CFrame.new(q * 21, -8, 0)).Position
		M.chain(m, top, top + (cf.RightVector * q * 7) - roblox.Vector3.new(0, 17, 0), 7, -2, 1.5, C.curb)
		for f = 0, 1 do
			local face = cf * CFrame.Angles(0, math.rad(180 * f), 0)
			for k, y in { 7, 0, -7 } do part(m, "Rune", 2, 2, 0.5, face * CFrame.new(q * (25 - math.abs(y) * 0.3), y, -2.4) * CFrame.Angles(0, 0, math.rad(45)), if k == 2 then C.gold else C.cyan, { neon = true, deco = true }) end
		end
	end
	for f = 0, 1 do M.wing(m, cf * CFrame.new((f * 2 - 1) * 11, 9, 0.6), 15, 4, f * 2 - 1, C.stoneD, C.gold, { deco = true, pat = "S", shadow = false }) end
	M.eclipse(m, cf * CFrame.new(0, 17.4, 0), 5.4, { n = 14, color = C.gold, color2 = rgb(255, 232, 170) })
	return m
end
