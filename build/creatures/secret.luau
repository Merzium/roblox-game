local Kit = require("./kit")

local function Runewisp()
	local k = Kit.new("Runewisp", { P = "5B3FB8", S = "EADFFF", A = "FFD15C", G = "66F2FF" })
	k.model:SetAttribute("Float", true)
	-- a hooded spirit: no feet, the robe ends in a curl of light
	k:limb("Body", 0, 1.6, 0)
	k:round("P", { 2, 1.5, 1.7 }, { 0, 2.3, 0.1 }, 0.45)
	k:box("P:6E50D0", { 1.5, 0.8, 1.3 }, { 0, 1.4, 0.25 })
	k:box("A", { 2.06, 0.22, 1.76 }, { 0, 1.8, 0.1 })
	k:limb("Tail", 0, 1.1, 0.3)
	k:chain({ "P:7F63E0", "G:9C8BFF", "G" }, { { 0, 1.1, 0.3 }, { 0.15, 0.7, 0.6 }, { -0.15, 0.35, 0.95 }, { 0.25, 0.3, 1.45 } }, { 0.9, 0.55, 0.32 })
	k:limb("Head", 0, 2.9, 0)
	k:round("P", { 2.7, 2.2, 2.2 }, { 0, 3.8, 0.1 }, 0.55)
	k:round("S", { 2, 1.5, 0.4 }, { 0, 3.65, -1 }, 0.3) -- mask
	k:face({ x = 0.5, y = 3.7, z = -1.21, d = 0.74, iris = "36C9E8", cheek = "FF9FE0", mouth = "smile", my = 3.12 })
	k:box("G", { 0.3, 0.3, 0.1 }, { 0, 4.32, -1.2 }, { 0, 0, 45 })
	k:wedge("P:6E50D0", { 1.3, 1, 1.2 }, { 0, 5.1, 0.35 }, { 0, 0, 0 })
	k:box("P:6E50D0", { 0.7, 0.5, 0.9 }, { 0, 5.4, 1.1 }, { 20, 0, 0 })
	k:pair(function()
		k:limb("Arm", 1.1, 2.6, 0)
		k:box("P:6E50D0", { 0.7, 1.1, 0.8 }, { 1.4, 2.35, -0.2 }, { -20, 0, 35 })
		k:box("G", { 0.4, 0.4, 0.4 }, { 1.75, 1.8, -0.45 }, { 45, 0, 45 })
	end)
	k:limb("Extra", 0, 2.6, 0) -- orbiting rune stones
	k.spin = true
	local function stones(n, r, y, size, phase)
		for i = 1, n do
			local a = i / n * 360 + phase
			local x, z = math.sin(math.rad(a)) * r, math.cos(math.rad(a)) * r
			k:box("P:8B93B8", { size, size * 1.4, size * 0.45 }, { x, y, z }, { 0, a, 0 })
			k:box("G", { size * 0.35, size * 0.8, size * 0.5 }, { x, y, z }, { 0, a, 0 })
		end
	end
	k:from(2, function() stones(3, 2.1, 1.7, 0.75, 20) end)
	k:from(3, function() stones(3, 2.1, 2.1, 0.75, 80) end)
	k:from(4, function() -- second ring and a rune crown
		stones(3, 1.6, 6.1, 0.6, 45)
		k.spin = nil
		k:limb("Head", 0, 2.9, 0)
		k:pair(function()
			k:spike("A", 0.4, 1, { 0.85, 4.8, -0.4 }, { 0, 0, -20 })
		end)
	end)
	k.spin = nil
	return k
end

local function Cometail()
	local k = Kit.new("Cometail", { P = "3E4FB8", S = "DDE8FF", A = "FFB23E", G = "FFF0A0" })
	k:limb("Body", 0, 1.3, 0)
	k:round("P", { 1.7, 1.4, 2.4 }, { 0, 1.7, 0.3 }, 0.4)
	k:box("S", { 1, 1, 0.5 }, { 0, 1.75, -0.85 }, { 12, 0, 0 })
	k:pair(function()
		k:limb("LegF", 0.5, 1.4, -0.5)
		k:box("P", { 0.5, 1, 0.55 }, { 0.52, 0.95, -0.5 })
		k:box("A", { 0.56, 0.5, 0.7 }, { 0.52, 0.25, -0.55 })
		k:limb("LegB", 0.5, 1.4, 1.1)
		k:box("P", { 0.55, 1.1, 0.75 }, { 0.6, 1, 1.15 })
		k:box("A", { 0.56, 0.5, 0.7 }, { 0.6, 0.25, 1.1 })
	end)
	k:limb("Head", 0, 2.3, -0.4)
	k:round("P", { 2.6, 1.9, 1.9 }, { 0, 3.2, -0.7 }, 0.45)
	k:box("S", { 1.15, 0.65, 0.3 }, { 0, 2.65, -1.6 })
	k:face({ x = 0.66, y = 3.22, z = -1.66, d = 0.84, iris = "FF9A2E", cheek = "FF9CC8", mouth = "cat", my = 2.6, mz = -1.76, nose = "FF8FA6", ny = 2.85, nz = -1.76 })
	k:pair(function()
		k:limb("Ear", 0.8, 4, -0.5)
		k:tri("P", { 0.95, 1.5, 0.4 }, { 0.85, 4.65, -0.4 }, { 10, 0, -14 }, 0.75)
		k:tri("A", { 0.5, 0.9, 0.2 }, { 0.85, 4.5, -0.58 }, { 10, 0, -14 }, 0.75)
	end)
	k:limb("Head", 0, 2.3, -0.4)
	k:box("G", { 0.34, 0.34, 0.1 }, { 0, 3.88, -1.66 }, { 0, 0, 45 })
	-- the tail burns like a comet over its back
	k:limb("Tail", 0, 2, 1.4)
	k:chain({ "P", "P:6A78E0", "A:FF7A4A" }, { { 0, 1.9, 1.4 }, { 0, 2.5, 2.3 }, { 0, 3.5, 2.7 }, { 0, 4.5, 2.5 } }, { 0.5, 0.62, 0.78 })
	local function star(role, d, x, y, z)
		k:box(role, { d, d, 0.35 }, { x, y, z })
		k:box(role, { d, d, 0.4 }, { x, y, z }, { 0, 0, 45 })
	end
	k:from(2, function()
		k:chain({ "A", "A:FFD25A" }, { { 0, 4.4, 2.5 }, { 0, 5.3, 1.9 }, { 0, 5.7, 1.1 } }, { 0.92, 0.8 })
	end)
	k:from(3, function()
		star("G", 1.25, 0, 5.9, 0.35)
	end)
	k:from(4, function() -- twin side trails, star collar
		k:pair(function()
			k:chain({ "A:FF7A4A", "A:FFD25A" }, { { 0.3, 3.4, 2.7 }, { 1.4, 4.2, 2.5 }, { 2, 5.2, 1.9 } }, { 0.5, 0.4 })
			k:box("G", { 0.45, 0.45, 0.45 }, { 2.1, 5.55, 1.6 }, { 45, 0, 45 })
		end)
		k:limb("Body", 0, 1.3, 0)
		k:box("A", { 1.5, 0.35, 1.1 }, { 0, 2.35, -0.65 })
		k:box("G", { 0.5, 0.5, 0.2 }, { 0, 2, -1.2 }, { 0, 0, 45 })
	end)
	return k
end

local function Eggolem()
	local k = Kit.new("Eggolem", { P = "8D97A8", S = "FFF4DC", A = "6FCB57", G = "FFD968" })
	-- stone giant wearing the lower half of its egg
	k:limb("Body", 0, 0.8, 0)
	k:round("S", { 3.6, 2.2, 3.1 }, { 0, 1.75, 0.1 }, 0.8)
	k:box("S", { 2.4, 0.4, 2.1 }, { 0, 0.55, 0.1 })
	k:pair(function() -- cracked rim
		k:tri("S", { 0.9, 0.55, 0.3 }, { 0.95, 2.78, -1.15 })
		k:box("A", { 0.8, 0.7, 0.2 }, { 0.95, 1.9, -1.4 }, { 0, 0, 45 })
	end)
	k:tri("S", { 0.9, 0.45, 0.3 }, { 0, 2.76, -1.17 })
	k:box("A", { 0.55, 0.5, 0.2 }, { 0, 1.2, -1.38 }, { 0, 0, 45 })
	k:pair(function()
		k:limb("LegF", 0.8, 0.8, 0)
		k:box("P:737D90", { 1, 0.6, 1.3 }, { 0.85, 0.3, -0.15 })
		k:limb("Arm", 1.8, 2.8, 0)
		k:box("P", { 1, 1, 1.1 }, { 2.25, 2.6, 0 }, { 0, 0, 20 })
		k:box("P:737D90", { 1.35, 1.3, 1.4 }, { 2.6, 1.35, -0.15 }, { 0, 15, 0 })
		k:box("A", { 1.05, 0.25, 1.15 }, { 2.1, 3.15, 0 }, { 0, 0, 20 })
	end)
	k:limb("Head", 0, 2.7, 0)
	k:round("P", { 2.6, 1.8, 2 }, { 0, 3.7, 0 }, 0.45)
	k:box("P:A4AEBF", { 2, 0.35, 0.4 }, { 0, 4.32, -1 })
	k:face({ x = 0.62, y = 3.75, z = -1.01, d = 0.78, iris = "E8A21C", cheek = "FFB59A", mouth = "smile", my = 3.12 })
	-- shell cap, worn like a helmet
	k:round("S", { 2.9, 0.9, 2.4 }, { 0, 4.85, 0.1 }, 0.6)
	k:from(2, function()
		k:box("S", { 1.7, 0.4, 1.4 }, { 0, 5.4, 0.1 })
		k:box("A", { 0.7, 0.6, 0.2 }, { 0.6, 4.85, -1.12 }, { 0, 0, 45 })
	end)
	k:from(3, function() -- a sprout breaks the shell
		k:box("P:8A5A38", { 0.35, 0.9, 0.35 }, { 0, 5.8, 0.1 })
		k:pair(function()
			k:box("A", { 1, 0.22, 0.6 }, { 0.55, 6.3, 0.1 }, { 0, 0, 25 })
			k:limb("Arm", 1.8, 2.8, 0)
			k:box("G", { 0.7, 0.5, 0.12 }, { 2.6, 1.4, -0.86 }, { 0, 15, 0 }) -- glowing knuckle rune
		end)
	end)
	k:from(4, function() -- the sprout becomes a tree
		k:limb("Head", 0, 2.7, 0)
		k:box("A", { 2.2, 0.9, 1.9 }, { 0, 6.6, 0.1 })
		k:box("A:8BE070", { 1.4, 0.6, 1.3 }, { 0.15, 7.25, 0.1 }, { 0, 30, 0 })
		k:ball("G", 0.5, { 0.75, 6.2, -0.95 })
		k:ball("G", 0.45, { -0.7, 6.8, -0.95 })
	end)
	return k
end

local function Worldroot()
	local k = Kit.new("Worldroot", { P = "9A6440", S = "E9C795", A = "54C25A", G = "C8FF6E" })
	k:limb("Body", 0, 1, 0)
	k:box("P", { 2.6, 2.4, 2.2 }, { 0, 2.1, 0.1 })
	k:box("P:7F4F31", { 2.9, 0.7, 2.5 }, { 0, 1.1, 0.1 })
	k:box("P:AF7850", { 0.5, 2.1, 0.2 }, { -0.8, 2.1, -1.04 })
	k:box("P:AF7850", { 0.4, 1.4, 0.2 }, { 0.9, 2.3, -1.04 })
	k:box("G", { 0.7, 0.7, 0.2 }, { 0, 2.1, -1.05 }, { 0, 0, 45 }) -- heartwood
	k:pair(function()
		k:limb("LegF", 0.9, 1, 0)
		k:chain("P:7F4F31", { { 0.8, 1, -0.3 }, { 1.3, 0.5, -1 }, { 1.5, 0.22, -1.7 } }, { 0.8, 0.45 })
		k:limb("LegB", 0.9, 1, 0.8)
		k:chain("P:7F4F31", { { 0.9, 1, 0.6 }, { 1.7, 0.4, 1.2 } }, 0.8)
		k:limb("Arm", 1.4, 3, 0)
		k:chain("P", { { 1.3, 3, 0 }, { 2.1, 2.5, -0.1 }, { 2.3, 1.3, -0.5 } }, { 0.8, 0.9 })
		k:box("A", { 1.2, 0.5, 1.2 }, { 1.75, 3.2, 0 }, { 0, 15, -20 })
	end)
	k:limb("Head", 0, 3.2, 0)
	k:round("P", { 2.6, 1.9, 2.1 }, { 0, 4.05, -0.1 }, 0.4)
	k:box("S", { 2.1, 1.2, 0.3 }, { 0, 4.05, -1.1 })
	k:face({ x = 0.55, y = 4.15, z = -1.26, d = 0.78, iris = "3FA84A", cheek = "FFA488", mouth = "smile", my = 3.6 })
	k:box("A:3FA84A", { 1.7, 0.6, 0.3 }, { 0, 3.15, -1.1 }) -- moss beard
	k:box("A:3FA84A", { 0.9, 0.5, 0.3 }, { 0, 2.75, -1.12 })
	-- crown of leaves
	k:box("A", { 3.4, 0.9, 3 }, { 0, 5.3, 0 })
	k:from(2, function()
		k:box("A:74DB6C", { 2.5, 0.8, 2.3 }, { 0.2, 6, 0.1 }, { 0, 15, 0 })
	end)
	k:from(3, function()
		k:pair(function()
			k:box("A:3FA84A", { 1.5, 1, 1.6 }, { 1.8, 5.6, 0.3 }, { 0, 30, 0 })
			k:box("G", { 0.32, 0.32, 0.32 }, { 1.5, 4.75, -1.3 }, { 45, 0, 45 })
		end)
		k:box("A:9AEF86", { 1.4, 0.6, 1.4 }, { 0, 6.6, 0.1 })
	end)
	k:from(4, function() -- it carries a blossoming little world
		k:limb("Head", 0, 3.2, 0)
		k:flower(1.3, { 0, 5.9, -1.35 }, { -60, 0, 0 }, "S:FFB3DA", "G")
		k:limb("Extra", 0, 4.4, 0)
		k.spin = true
		for _, x in { -3.3, 3.3 } do -- little worlds in orbit
			k:box("A:74DB6C", { 1.1, 0.3, 1.1 }, { x, 4.5, 0 })
			k:box("P", { 0.75, 0.45, 0.75 }, { x, 4.15, 0 }, { 0, 15, 0 })
			k:box("G", { 0.35, 0.6, 0.35 }, { x, 4.9, 0 }, { 0, 45, 0 })
		end
		k.spin = nil
	end)
	return k
end

local function Emberwyrm()
	local k = Kit.new("Emberwyrm", { P = "E2452F", S = "FFD98A", A = "FF9A2B", G = "FFE45C" })
	-- coiled serpent: ring of segments, then the neck rises
	k:limb("Body", 0, 0.6, 0)
	local points = {}
	for i = 0, 8 do
		local a, r = math.rad(200 - i * 45), 1.65 - i * 0.05
		points[i + 1] = { math.sin(a) * r, 0.65 + i * 0.1, math.cos(a) * r + 0.4 }
	end
	k:chain({ "P:C93724", "P", "P:C93724", "P", "P:C93724", "P", "P:C93724", "P" }, points, 1.2)
	k:chain("P", { { 0.3, 1.3, 0.9 }, { 0, 2.4, 0.6 }, { 0, 3.6, -0.1 } }, { 1.35, 1.2 })
	k:chain("S", { { 0, 1.7, -0.05 }, { 0, 2.6, -0.1 }, { 0, 3.5, -0.75 } }, { 0.8, 0.75 })
	k:limb("Tail", -1.2, 0.9, -0.8)
	k:chain({ "P", "P:C93724" }, { { -1, 0.7, -1 }, { -2, 0.6, -1.3 }, { -2.6, 1.2, -1.2 } }, { 0.8, 0.5 })
	k:spike("G", 0.7, 1.1, { -2.65, 1.2, -1.2 }, { 0, 0, 20 })
	k:limb("Head", 0, 3.6, -0.2)
	k:round("P", { 2.5, 1.7, 2 }, { 0, 4.5, -0.6 }, 0.45)
	k:box("P:F0603F", { 1.6, 0.75, 1 }, { 0, 4.1, -1.8 })
	k:box("S", { 1.4, 0.3, 0.95 }, { 0, 3.7, -1.7 })
	k:face({ x = 0.64, y = 4.75, z = -1.61, d = 0.82, iris = "F5A314", mouth = "cat", my = 3.98, mz = -2.31 })
	k:pair(function()
		k:box("E:7A1F1A", { 0.18, 0.14, 0.1 }, { 0.4, 4.35, -2.31 }, nil, "Nose")
	end)
	k:from(2, function() -- flame horns
		k:pair(function()
			k:chain({ "A", "G" }, { { 0.7, 5.2, -0.3 }, { 1.15, 5.8, 0.2 }, { 1.15, 6.6, 0.3 } }, { 0.45, 0.34 })
		end)
	end)
	k:from(3, function() -- fire mane down the neck
		k:spike("A", 0.8, 1.3, { 0, 5.1, 0 }, { 15, 0, 0 })
		k:limb("Body", 0, 0.6, 0)
		for i, t in { { 4.1, 0.6 }, { 3.2, 0.95 }, { 2.3, 1.2 } } do
			k:spike(if i % 2 == 0 then "G" else "A", 0.8, 1.2, { 0, t[1], t[2] }, { 60, 0, 0 })
		end
	end)
	k:from(4, function() -- wings of fire
		k:pair(function()
			k:limb("Wing", 0.5, 2.9, 0.6)
			k:wing({ 0.5, 2.8, 0.8 }, 15, { { "P:C93724", 70, 3.4, 0.5 }, { "A", 46, 3, 0.8 }, { "G", 24, 2.5, 0.6 }, { "A:FF6A2B", 4, 2.1, 0.6 } })
		end)
	end)
	return k
end

local function Nebulynx()
	local k = Kit.new("Nebulynx", { P = "4A2C94", S = "C9B0FF", A = "FF6FD0", G = "7DF0FF" })
	k:limb("Body", 0, 1.8, 0)
	k:round("P", { 2, 1.7, 2.8 }, { 0, 2.2, 0.5 }, 0.45)
	k:box("S", { 1.6, 1.5, 0.9 }, { 0, 2.4, -0.9 }, { 10, 0, 0 })
	k:pair(function()
		k:limb("LegF", 0.65, 1.9, -0.5)
		k:box("P", { 0.65, 1.5, 0.7 }, { 0.65, 1.2, -0.5 })
		k:box("S", { 0.8, 0.5, 0.95 }, { 0.65, 0.25, -0.6 })
		k:limb("LegB", 0.7, 1.9, 1.5)
		k:box("P:3B2279", { 0.75, 1.6, 1 }, { 0.75, 1.25, 1.5 })
		k:box("S", { 0.8, 0.5, 0.95 }, { 0.75, 0.25, 1.4 })
	end)
	k:limb("Tail", 0, 2.7, 1.9)
	k:chain({ "P", "A" }, { { 0, 2.6, 1.8 }, { 0, 3.1, 2.4 }, { 0, 3.8, 2.6 } }, { 0.6, 0.8 })
	k:limb("Head", 0, 3, -0.5)
	k:round("P", { 2.7, 2, 2 }, { 0, 4.1, -0.9 }, 0.45)
	k:box("S", { 1.2, 0.7, 0.4 }, { 0, 3.5, -1.85 })
	k:face({ x = 0.68, y = 4.15, z = -1.91, d = 0.84, iris = "E05CD8", cheek = "FF9CE0", mouth = "cat", my = 3.42, mz = -2.06, nose = "FF6FD0", ny = 3.72, nz = -2.06 })
	k:pair(function()
		k:tri("S", { 0.9, 1.5, 0.7 }, { 1.45, 3.4, -0.8 }, { 0, 0, 170 }, 0.7) -- cheek ruff
		k:limb("Ear", 0.85, 5, -0.7)
		k:tri("P", { 1.05, 1.4, 0.45 }, { 0.95, 5.6, -0.7 }, { 0, 0, -10 }, 0.7)
		k:spike("A", 0.25, 0.9, { 1.25, 6.2, -0.7 }, { 0, 0, -10 }) -- tufts
	end)
	k:from(2, function() -- constellation on the flanks and brow
		k:limb("Head", 0, 3, -0.5)
		k:box("G", { 0.36, 0.36, 0.1 }, { 0, 4.85, -1.9 }, { 0, 0, 45 })
		k:limb("Body", 0, 1.8, 0)
		k:pair(function()
			k:box("G", { 0.1, 0.3, 0.3 }, { 1, 2.5, 0.3 }, { 45, 0, 0 })
			k:box("G", { 0.1, 0.22, 0.22 }, { 1, 2.1, 1 }, { 45, 0, 0 })
		end)
	end)
	k:from(3, function() -- a planet with its ring circles the lynx
		k:limb("Extra", 0, 3, 0)
		k.spin = true
		k:ball("A", 0.9, { 2.6, 4.6, 0.6 })
		k:cyl("G", 0.08, 1.5, { 2.6, 4.6, 0.6 }, { 0, 0, 70 })
		k.spin = nil
	end)
	k:from(4, function() -- galaxy mantle
		k:limb("Extra", 0, 3, 0)
		k.spin = true
		k:ball("S:FFE27A", 0.6, { -2.6, 3.6, -0.6 })
		k.spin = nil
		k:limb("Body", 0, 1.8, 0)
		k:box("A", { 2.2, 0.4, 1.7 }, { 0, 3.15, 0.3 })
		k:pair(function()
			k:limb("Wing", 0.8, 3.1, 0.6)
			k:wing({ 0.6, 2.9, 0.7 }, 30, { { "A", 58, 2.9, 0.55 }, { "S", 34, 2.4, 0.5 } })
		end)
	end)
	return k
end

local function Primordia()
	local k = Kit.new("Primordia", { P = "FFF6E6", S = "FFD35C", A = "5FE0D0", G = "8DFFF0" })
	k:limb("Body", 0, 2.1, 0)
	k:round("P", { 2, 1.7, 2.9 }, { 0, 2.6, 0.5 }, 0.45)
	k:box("P", { 1.3, 1.5, 1 }, { 0, 3.2, -0.8 }, { 15, 0, 0 })
	k:box("S", { 1.9, 0.9, 1.4 }, { 0, 3.3, -0.9 }, { 15, 0, 0 })
	k:box("G", { 0.55, 0.55, 0.2 }, { 0, 3.05, -1.75 }, { 0, 0, 45 })
	k:pair(function(s) -- one hoof per element
		k:limb("LegF", 0.65, 2.2, -0.5)
		k:box("P", { 0.55, 1.7, 0.6 }, { 0.65, 1.4, -0.5 })
		k:box(if s < 0 then "A:62CF5A" else "A:FF8A3C", { 0.7, 0.6, 0.8 }, { 0.65, 0.3, -0.55 })
		k:limb("LegB", 0.65, 2.2, 1.5)
		k:box("P", { 0.6, 1.7, 0.75 }, { 0.7, 1.4, 1.5 })
		k:box(if s < 0 then "A:6CC8FF" else "A:B07BFF", { 0.7, 0.6, 0.8 }, { 0.7, 0.3, 1.45 })
	end)
	-- tail of four colours
	k:limb("Tail", 0, 3, 1.9)
	k:chain({ "A:62CF5A", "A:FFC23C", "A:B07BFF" }, { { 0, 2.9, 1.8 }, { 0, 3.3, 2.8 }, { 0, 4.4, 3.3 }, { 0, 5.5, 2.9 } }, { 0.6, 0.85, 1.05 })
	k:limb("Head", 0, 3.7, -0.9)
	k:round("P", { 2.3, 1.8, 1.8 }, { 0, 4.6, -1.1 }, 0.4)
	k:box("P:FFFFFF", { 1.1, 0.65, 0.5 }, { 0, 4.05, -2 })
	k:face({ x = 0.6, y = 4.7, z = -2.01, d = 0.78, iris = "18B5A6", cheek = "FFB3C8", mouth = "cat", my = 3.92, mz = -2.26, nose = "E8A93A", ny = 4.2, nz = -2.26 })
	k:pair(function()
		k:limb("Ear", 1, 4.9, -0.9)
		k:box("P", { 0.85, 0.42, 0.25 }, { 1.4, 4.95, -0.9 }, { 0, -15, 20 })
	end)
	k:from(2, function() -- golden antlers
		k:limb("Head", 0, 3.7, -0.9)
		k:pair(function()
			k:chain("S", { { 0.5, 5.4, -1 }, { 0.95, 6.1, -0.8 }, { 0.85, 7, -0.6 } }, { 0.32, 0.26 })
		end)
	end)
	k:from(3, function() -- one feather per element
		k:pair(function()
			k:limb("Wing", 0.8, 3.1, 0.5)
			k:wing({ 0.7, 3, 0.7 }, 18, { { "A:62CF5A", 66, 4.2, 0.75 }, { "A:FF9A3C", 46, 4.1, 0.85 }, { "A:6CC8FF", 25, 3.4, 0.8 }, { "A:B07BFF", 3, 2.7, 0.7 } })
		end)
		k:limb("Head", 0, 3.7, -0.9)
		k:pair(function()
			k:chain("S", { { 0.9, 6, -0.8 }, { 1.7, 6.5, -0.8 } }, 0.26)
		end)
	end)
	k:from(4, function() -- the four elements circle above the crown
		k:limb("Extra", 0, 6.8, -0.8)
		k.spin = true
		for i, c in { "62CF5A", "FFB03C", "6CD6FF", "C08BFF" } do
			local a = i * math.pi / 2
			k:ball("G:" .. c, 0.6, { math.cos(a) * 1.9, 7.2, -0.8 + math.sin(a) * 1.9 })
		end
		k.spin = nil
		k:limb("Head", 0, 3.7, -0.9)
		k:spike("G", 0.7, 1.4, { 0, 5.4, -1.3 }, { -10, 0, 0 })
	end)
	return k
end

return { Runewisp, Cometail, Eggolem, Worldroot, Emberwyrm, Nebulynx, Primordia }
