-- Household and garden things that woke up: the objects of the central plaza and a few rare ones elsewhere.
local Kit = require("./kit")

-- Two stubby feet that walk like legs.
local function feet(k, role: string, x: number, z: number, w: number)
	k:pair(function()
		k:limb("LegF", x, 0.5, z)
		k:box(role, { w, 0.55, w * 1.35 }, { x, 0.28, z - 0.15 })
	end)
end

local function Kettlebub()
	local k = Kit.new("Kettlebub", { P = "F2574E", S = "FFF1DC", A = "3E4C7A", G = "D9F6FF" })
	feet(k, "A", 0.75, 0, 0.75)
	k:limb("Body", 0, 0.5, 0)
	k:round("P", { 3.5, 2.6, 3 }, { 0, 1.8, 0 }, 0.7)
	k:box("P:D8433D", { 2.9, 0.35, 2.4 }, { 0, 0.5, 0 })
	k:box("S", { 3.54, 0.3, 2.34 }, { 0, 2.55, 0 }) -- enamel stripe
	k:box("S", { 2.84, 0.3, 3.04 }, { 0, 2.55, 0 })
	k:face({ x = 0.68, y = 1.9, z = -1.53, d = 0.85, iris = "C2392F", cheek = "FFB59E", mouth = "smile", my = 1.25 })
	k:limb("Tail", 1.6, 1.6, 0) -- the spout, to its left
	k:chain("P:D8433D", { { 1.6, 1.4, 0 }, { 2.3, 1.9, 0 }, { 2.7, 2.8, 0 } }, { 0.85, 0.62 })
	k:box("S", { 0.85, 0.25, 0.75 }, { 2.76, 3, 0 }, { 0, 0, -15 })
	k:limb("Head", 0, 3, 0)
	k:box("P", { 2.1, 0.45, 1.8 }, { 0, 3.3, 0 })
	k:box("P:FF7A68", { 1.4, 0.35, 1.2 }, { 0, 3.65, 0 })
	k:box("A", { 0.55, 0.5, 0.55 }, { 0, 4.05, 0 }, { 0, 45, 0 })
	k:limb("Extra", 0, 3, 0)
	k:chain("A", { { -1.5, 2.9, 0.2 }, { -1.5, 4.5, 0.2 }, { -0.9, 5, 0.2 }, { 0.9, 5, 0.2 }, { 1.5, 4.5, 0.2 }, { 1.5, 2.9, 0.2 } }, 0.36)
	k:from(2, function()
		k:limb("Body", 0, 0.5, 0)
		k:flower(0.75, { -1.25, 1, -1.5 }, { -90, 0, 0 }, "S:FFFFFF")
	end)
	k:from(3, function()
		k:limb("Extra", 0, 3, 0)
		k:box("S:E9B872", { 1.3, 0.5, 0.52 }, { 0, 5.02, 0.2 }) -- wooden grip
	end)
	k:from(4, function() -- boiling: a bow and steam hearts
		k:limb("Head", 0, 3, 0)
		k:pair(function()
			k:box("S:FFD257", { 0.75, 0.55, 0.25 }, { 0.5, 3.35, -1.05 }, { 0, 0, 20 })
		end)
		k:box("S:FFB52E", { 0.35, 0.35, 0.35 }, { 0, 3.33, -1.1 })
		k:limb("Extra", 0, 3, 0)
		k:box("G", { 0.75, 0.6, 0.6 }, { 3.1, 3.9, 0 }, { 0, 0, 15 })
		k:box("G", { 0.95, 0.75, 0.75 }, { 3.5, 4.8, 0.1 }, { 0, 15, -15 })
		k:box("G", { 0.6, 0.5, 0.5 }, { 3.15, 5.6, 0 }, { 0, 30, 0 })
	end)
	return k
end

local function Bootsprout()
	local k = Kit.new("Bootsprout", { P = "FFC23D", S = "FFF4D6", A = "5CB84A", G = "FFF08A" })
	k:limb("Body", 0, 0.3, 0)
	k:box("P:8A5A3A", { 2.3, 0.45, 4 }, { 0, 0.23, -0.35 }) -- sole
	k:box("P:73482D", { 2.1, 0.5, 1.1 }, { 0, 0.3, 1.1 })
	k:round("P", { 2.4, 1.5, 2.4 }, { 0, 1.15, -1.1 }, 0.5) -- toe
	k:round("P", { 2.3, 3.5, 1.9 }, { 0, 2.15, 0.65 }, 0.45)
	k:box("P:E8A42A", { 1.5, 0.3, 0.9 }, { 0, 1.98, -0.9 })
	k:face({ x = 0.55, y = 2.75, z = -0.33, d = 0.72, iris = "B97A17", cheek = "FF9F6E", mouth = "smile", my = 2.2 })
	k:limb("Extra", 0, 3.6, 0.6)
	k:round("S", { 2.7, 0.65, 2.3 }, { 0, 3.95, 0.65 }, 0.4) -- folded cuff
	k:box("P:73482D", { 1.8, 0.25, 1.4 }, { 0, 4.24, 0.65 }) -- soil
	k:limb("Head", 0, 4.2, 0.6)
	k:chain("A:4B9A3C", { { 0, 4.2, 0.65 }, { 0.08, 4.85, 0.6 }, { 0, 5.35, 0.5 } }, 0.3)
	k:pair(function()
		k:limb("Ear", 0.1, 5, 0.6)
		k:box("A", { 1.1, 0.24, 0.75 }, { 0.65, 5.4, 0.5 }, { 0, 10, 25 })
		k:box("A:82D86A", { 0.6, 0.2, 0.5 }, { 1.2, 5.68, 0.45 }, { 0, 10, 40 })
	end)
	k:from(2, function()
		k:limb("Body", 0, 0.3, 0)
		for i = 0, 1 do
			k:box("S", { 1.3, 0.2, 0.2 }, { 0, 1.55 + i * 0.36, -1.75 + i * 0.75 }, { 0, 0, 12 - 24 * i }) -- laces
		end
	end)
	k:from(3, function()
		k:limb("Extra", 0, 3.6, 0.6)
		k:flower(0.8, { -0.85, 4.6, 0.3 }, { -30, 0, 15 }, "S:FFFFFF")
		k:box("A", { 0.3, 0.7, 0.3 }, { 0.8, 4.55, 1 }, { 0, 0, -15 })
	end)
	k:from(4, function() -- a sunflower and wings on the heel
		k:limb("Head", 0, 4.2, 0.6)
		for i = 0, 3 do
			k:box("P:FFD84D", { 2.2, 0.5, 0.2 }, { 0, 6.15, 0.35 - i * 0.01 }, { 0, 0, i * 45 })
		end
		k:box("P:8A5A3A", { 0.95, 0.95, 0.35 }, { 0, 6.15, 0.25 }, { 0, 0, 45 })
		k:pair(function()
			k:limb("Wing", 1.1, 1.8, 1.2)
			k:wing({ 1.1, 1.8, 1.3 }, 35, { { "S", 50, 1.5, 0.5 }, { "S", 25, 1.3, 0.45 }, { "G", 0, 1, 0.4 } })
		end)
	end)
	return k
end

local function Toastle()
	local k = Kit.new("Toastle", { P = "7FD6D0", S = "F6FBFF", A = "E9A552", G = "FF9A4D" })
	feet(k, "P:55AFA9", 1.05, 0, 0.7)
	k:limb("Body", 0, 0.5, 0)
	k:round("P", { 3.7, 2.4, 2.3 }, { 0, 1.75, 0 }, 0.6)
	k:box("S", { 3.2, 0.35, 1.9 }, { 0, 0.55, 0 })
	k:box("S", { 3.74, 0.25, 1.74 }, { 0, 2.3, 0 })
	k:face({ x = 0.75, y = 1.75, z = -1.18, d = 0.78, iris = "2E8E88", cheek = "FF9FA8", mouth = "cat", my = 1.18 })
	k:limb("Tail", 1.8, 1.6, 0) -- the lever
	k:box("S", { 0.5, 0.35, 0.7 }, { 2.05, 1.9, 0 })
	k:box("G", { 0.12, 0.3, 0.3 }, { 1.88, 1, -0.4 })
	k:limb("Head", 0, 2.95, 0) -- the slots; the toasts are its ears
	k:box("P:4C6470", { 2.7, 0.1, 0.42 }, { 0, 2.95, -0.42 })
	k:box("P:4C6470", { 2.7, 0.1, 0.42 }, { 0, 2.95, 0.42 })
	k:pair(function(s)
		k:limb("Ear", 0.6, 2.9, 0)
		local z = s * 0.42
		k:box("A", { 1.5, 1.7, 0.34 }, { 0.62, 3.7, z }, { 0, 0, -5 })
		k:box("A:FFE2A8", { 1.1, 1.25, 0.4 }, { 0.62, 3.72, z }, { 0, 0, -5 })
		k:box("A", { 1.75, 0.6, 0.35 }, { 0.68, 4.45, z }, { 0, 0, -5 })
	end)
	k:from(2, function()
		k:limb("Extra", 0, 2.9, 0)
		k:box("A:FFE93F", { 0.55, 0.5, 0.2 }, { 0.62, 3.95, 0.16 }, { 0, 0, 10 }) -- butter
		k:box("A:FFE93F", { 0.25, 0.5, 0.2 }, { 0.75, 3.6, 0.16 })
	end)
	k:from(3, function()
		k:limb("Extra", 0, 2.9, 0)
		k:box("G:F0436B", { 0.8, 0.5, 0.2 }, { -0.62, 3.95, -0.7 }) -- jam
		k:box("G:F0436B", { 0.28, 0.5, 0.2 }, { -0.85, 3.6, -0.7 })
	end)
	k:from(4, function() -- a little castle: towers and flags
		k:pair(function()
			k:limb("Body", 0, 0.5, 0)
			k:box("P:55AFA9", { 0.7, 3.3, 0.7 }, { 1.95, 1.9, 0.95 })
			k:box("S", { 0.95, 0.4, 0.95 }, { 1.95, 3.7, 0.95 })
			k:box("S", { 0.3, 0.35, 0.3 }, { 2.28, 4.05, 0.62 })
			k:box("S", { 0.3, 0.35, 0.3 }, { 1.62, 4.05, 0.62 })
			k:limb("Extra", 1.95, 3.8, 0.95)
			k:box("A:8A5A3A", { 0.14, 1.5, 0.14 }, { 1.95, 4.6, 1 })
			k:box("G", { 0.8, 0.5, 0.12 }, { 2.35, 5.05, 1 })
		end)
	end)
	return k
end

local function Coinkle()
	local k = Kit.new("Coinkle", { P = "FF9DB8", S = "FFE3EA", A = "FFC428", G = "FFF2A0" })
	k:pair(function()
		k:limb("LegF", 0.85, 0.8, -0.7)
		k:box("P", { 0.8, 0.8, 0.8 }, { 0.85, 0.45, -0.75 })
		k:box("P:D8708F", { 0.84, 0.25, 0.84 }, { 0.85, 0.13, -0.75 })
		k:limb("LegB", 0.85, 0.8, 0.9)
		k:box("P", { 0.8, 0.8, 0.8 }, { 0.85, 0.45, 0.95 })
		k:box("P:D8708F", { 0.84, 0.25, 0.84 }, { 0.85, 0.13, 0.95 })
	end)
	k:limb("Body", 0, 0.8, 0)
	k:round("P", { 3.1, 2.7, 3.5 }, { 0, 2, 0.2 }, 0.8)
	k:box("P:B85573", { 1.3, 0.12, 0.35 }, { 0, 3.37, 0.4 }, { 0, 90, 0 }) -- the slot
	k:limb("Tail", 0, 2.2, 1.9)
	k:chain("P:EE7FA0", { { 0, 2.2, 1.9 }, { 0.35, 2.5, 2.15 }, { 0, 2.8, 2.25 }, { -0.2, 2.5, 2.45 } }, 0.25)
	k:limb("Head", 0, 2.2, -1.2)
	k:round("P", { 2.5, 2.1, 1.3 }, { 0, 2.35, -1.55 }, 0.5)
	k:box("P:EE7FA0", { 1.15, 0.8, 0.5 }, { 0, 2, -2.35 })
	k:pair(function()
		k:box("E:A04062", { 0.2, 0.36, 0.1 }, { 0.26, 2, -2.62 }, nil, "Nose")
	end)
	k:face({ x = 0.78, y = 2.75, z = -2.23, d = 0.68, iris = "C04B75", cheek = "FF7FA2", mouth = "smile", my = 1.45 })
	k:pair(function()
		k:limb("Ear", 0.8, 3.2, -1.3)
		k:tri("P", { 0.95, 0.95, 0.35 }, { 0.95, 3.7, -1.35 }, { 0, 0, -15 }, 0.7)
		k:box("P:EE7FA0", { 0.5, 0.35, 0.2 }, { 0.95, 3.5, -1.55 }, { 0, 0, -15 })
	end)
	k:limb("Extra", 0, 3.4, 0.4)
	k:cyl("A", 0.28, 1.4, { 0, 3.75, 0.4 }) -- the coin going in
	k:from(2, function()
		k:limb("Extra", 0, 3.4, 0.4)
		k:cyl("A:FFE27A", 0.34, 0.8, { 0, 3.78, 0.4 })
	end)
	k:from(3, function()
		k:limb("Body", 0, 0.8, 0)
		k:pair(function()
			k:box("A", { 0.12, 0.9, 0.9 }, { 1.56, 2.2, 0.4 }, { 45, 0, 0 })
		end)
		k:box("A", { 3.14, 0.28, 0.4 }, { 0, 3.05, -0.75 }) -- collar
	end)
	k:from(4, function() -- top hat and a ring of coins
		k:limb("Head", 0, 2.2, -1.2)
		k:box("A:3E3560", { 2, 0.22, 1.7 }, { 0, 3.5, -1.5 })
		k:box("A:3E3560", { 1.3, 1.1, 1.1 }, { 0, 4.1, -1.5 })
		k:box("A", { 1.34, 0.3, 1.14 }, { 0, 3.75, -1.5 })
		k:limb("Extra", 0, 3.4, 0.4)
		k.spin = true
		for i = 0, 3 do
			local a = i * math.pi / 2 + 0.4
			k:cyl("G", 0.18, 0.7, { math.cos(a) * 2.6, 3 + (i % 2) * 0.7, math.sin(a) * 2.6 }, { 0, i * 45, 0 })
		end
		k.spin = nil
	end)
	return k
end

local function Drumbug()
	local k = Kit.new("Drumbug", { P = "E8433F", S = "FFF3DE", A = "FFC428", G = "8DF1FF" })
	k:pair(function()
		k:limb("LegF", 1.1, 0.7, -0.6)
		k:box("A:33294A", { 0.45, 0.75, 0.6 }, { 1.2, 0.38, -0.7 })
		k:limb("LegB", 1.1, 0.7, 0.8)
		k:box("A:33294A", { 0.45, 0.75, 0.6 }, { 1.2, 0.38, 0.8 })
	end)
	k:limb("Body", 0, 0.7, 0)
	k:cyl("P", 1.9, 3.5, { 0, 1.7, 0.2 }, { 0, 0, 90 })
	k:cyl("A", 0.35, 3.75, { 0, 0.85, 0.2 }, { 0, 0, 90 })
	k:cyl("A", 0.35, 3.75, { 0, 2.6, 0.2 }, { 0, 0, 90 })
	k:cyl("S", 0.2, 3.35, { 0, 2.8, 0.2 }, { 0, 0, 90 }) -- the skin
	for i = 0, 5 do -- cords
		local a = i * math.pi / 3
		k:box("S", { 0.16, 1.5, 0.16 }, { math.cos(a) * 1.78, 1.72, 0.2 + math.sin(a) * 1.78 }, { 0, 0, if i % 2 == 0 then 12 else -12 })
	end
	k:limb("Head", 0, 1.7, -1.4)
	k:round("A:33294A", { 2.1, 1.9, 1.3 }, { 0, 1.8, -1.95 }, 0.45)
	k:face({ x = 0.52, y = 2, z = -2.62, d = 0.76, white = true, iris = "E8433F", cheek = "FF7F92", mouth = "smile", my = 1.3 })
	k:pair(function() -- drumsticks for antennae
		k:limb("Ear", 0.5, 2.6, -1.9)
		k:chain("A:C98B54", { { 0.5, 2.6, -1.9 }, { 1, 3.8, -1.6 } }, 0.22)
		k:box("S", { 0.55, 0.55, 0.55 }, { 1.05, 3.95, -1.56 }, { 0, 15, -20 })
	end)
	k:from(2, function()
		k:limb("Body", 0, 0.7, 0)
		k:pair(function()
			k:cyl("P:33294A", 0.06, 0.7, { 0.75, 2.92, 0.7 }, { 0, 0, 90 })
		end)
		k:cyl("P:33294A", 0.06, 0.6, { 0, 2.92, -0.5 }, { 0, 0, 90 })
	end)
	k:from(3, function()
		k:limb("Tail", 0, 2.8, 1.2)
		k:box("A:C98B54", { 0.18, 1.3, 0.18 }, { 0, 3.4, 1.3 })
		k:cyl("A:FFE27A", 0.16, 1.7, { 0, 4, 1.3 }, { 0, 0, 80 }) -- cymbal
	end)
	k:from(4, function() -- wing cases open, sound waves
		k:pair(function()
			k:limb("Wing", 0.6, 2.9, 0.6)
			k:box("P", { 1.7, 0.25, 2.3 }, { 1.7, 3.75, 0.7 }, { 0, -15, 40 })
			k:box("P:33294A", { 0.7, 0.3, 0.8 }, { 1.75, 3.8, 0.6 }, { 0, -15, 40 })
			k:box("G", { 1.7, 0.1, 1.1 }, { 1.9, 3.1, 1.1 }, { 0, -30, 15 })
		end)
		k:limb("Extra", 0, 3, 0)
		k.spin = true
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			k:box("G", { 0.35, 0.35, 0.35 }, { math.cos(a) * 2.7, 3.6 + i * 0.4, math.sin(a) * 2.7 }, { 45, 0, 45 })
		end
		k.spin = nil
	end)
	return k
end

local function Gumglobe()
	local k = Kit.new("Gumglobe", { P = "2F7DF0", S = "E6F7FF", A = "FF4F6E", G = "FFE36B" })
	feet(k, "P:1F57B4", 0.75, 0, 0.75)
	k:limb("Body", 0, 0.5, 0)
	k:round("P", { 2.8, 1.7, 2.5 }, { 0, 1.35, 0 }, 0.5)
	k:box("P:1F57B4", { 2.4, 0.3, 2.1 }, { 0, 0.5, 0 })
	k:face({ x = 0.55, y = 1.55, z = -1.28, d = 0.68, iris = "FF4F6E", cheek = "FF9FB4" })
	k:box("E:2A2238", { 0.75, 0.42, 0.12 }, { 0, 0.92, -1.27 }, nil, "Mouth") -- the chute
	k:box("P:9CC4FF", { 2.1, 0.3, 1.9 }, { 0, 2.3, 0 })
	k:limb("Head", 0, 2.4, 0)
	local COLORS = { "A", "G:FFC93A", "A:4FCB6B", "A:A565E8", "A:FF8B3D", "A:3FC7E8" }
	for i = 0, 8 do -- gumballs
		local a, ring = i * math.pi * 2 / 8, if i == 8 then 0 else 0.85
		k:ball(COLORS[i % 6 + 1], 0.95, { math.cos(a) * ring, 2.95 + (i % 2) * 0.55, math.sin(a) * ring })
	end
	local glass = k:ball("S", 3.4, { 0, 3.9, 0 })
	glass.Transparency = 0.6
	k:box("P", { 1.7, 0.35, 1.7 }, { 0, 5.5, 0 })
	k:box("P:9CC4FF", { 1, 0.3, 1 }, { 0, 5.82, 0 })
	k:box("A", { 0.5, 0.5, 0.5 }, { 0, 6.2, 0 }, { 0, 45, 0 })
	k:pair(function()
		k:limb("Arm", 1.4, 1.5, 0)
		k:box("P:9CC4FF", { 0.35, 0.35, 0.9 }, { 1.6, 1.4, -0.2 })
	end)
	k:from(2, function()
		k:limb("Head", 0, 2.4, 0)
		for i = 0, 3 do
			local a = i * math.pi / 2 + 0.4
			k:ball(COLORS[(i + 2) % 6 + 1], 0.9, { math.cos(a) * 0.7, 4.1, math.sin(a) * 0.7 })
		end
	end)
	k:from(3, function()
		k:limb("Body", 0, 0.5, 0)
		k:box("G", { 2.86, 0.16, 2.06 }, { 0, 2.02, 0 })
		k:box("G", { 2.36, 0.16, 2.56 }, { 0, 2.02, 0 })
	end)
	k:from(4, function() -- gumballs in orbit
		k:limb("Extra", 0, 3.9, 0)
		k.spin = true
		for i = 0, 5 do
			local a = i * math.pi / 3
			k:ball(COLORS[i + 1], 0.6, { math.cos(a) * 2.5, 3.9 + math.sin(a * 2) * 0.5, math.sin(a) * 2.5 })
		end
		k.spin = nil
		k:limb("Head", 0, 2.4, 0)
		k:pair(function()
			k:box("G", { 0.35, 0.9, 0.35 }, { 0.6, 6.05, 0 }, { 0, 0, -20 })
		end)
	end)
	return k
end

local function Clockodile()
	local k = Kit.new("Clockodile", { P = "4FB56A", S = "FFEFC2", A = "D9A441", G = "FFF3B0" })
	k:pair(function()
		k:limb("LegF", 0.9, 0.9, -0.7)
		k:box("P:3E9857", { 0.75, 0.95, 0.9 }, { 1.05, 0.48, -0.75 })
		k:limb("LegB", 0.9, 0.9, 1)
		k:box("P:3E9857", { 0.8, 0.95, 1 }, { 1.1, 0.48, 1 })
	end)
	k:limb("Body", 0, 0.9, 0)
	k:round("P", { 2.4, 1.7, 3.2 }, { 0, 1.6, 0.15 }, 0.5)
	k:box("S", { 1.6, 0.3, 2.8 }, { 0, 0.8, 0.1 })
	-- the clock it swallowed: a case on its back that faces forward
	k:cyl("A", 0.9, 2.9, { 0, 3.35, 0.7 }, { 0, 90, 0 })
	k:cyl("S:FFFDF2", 0.2, 2.4, { 0, 3.35, 0.2 }, { 0, 90, 0 })
	k:limb("Extra", 0, 3.35, 0.05)
	k:box("P:3A2C22", { 0.18, 0.95, 0.12 }, { 0, 3.7, 0.05 })
	k:box("P:3A2C22", { 0.75, 0.18, 0.12 }, { 0.3, 3.35, 0.05 })
	k:limb("Head", 0, 1.9, -1.3)
	k:round("P", { 2.1, 1.3, 1.5 }, { 0, 2, -1.85 }, 0.4)
	k:box("P", { 1.6, 0.6, 1.8 }, { 0, 1.75, -3.1 }) -- snout
	k:box("P:3E9857", { 1.4, 0.35, 1.7 }, { 0, 1.3, -3 })
	k:pair(function()
		k:box("P:3E9857", { 0.4, 0.3, 0.4 }, { 0.42, 2.15, -3.75 })
		k:box("E:FFFFFF", { 0.2, 0.3, 0.2 }, { 0.72, 1.38, -3.6 }, nil, "Tooth")
		k:box("E:FFFFFF", { 0.2, 0.3, 0.2 }, { 0.74, 1.38, -2.9 }, nil, "Tooth")
		k:box("P", { 0.85, 0.85, 0.7 }, { 0.6, 2.8, -2 })
	end)
	k:face({ x = 0.62, y = 2.85, z = -2.37, d = 0.66, iris = "D98A1E" })
	k:limb("Tail", 0, 1.6, 1.7)
	k:chain("P", { { 0, 1.6, 1.6 }, { 0, 1.3, 2.7 }, { 0.3, 1.1, 3.6 } }, { 1.2, 0.8 })
	k:from(2, function()
		k:limb("Body", 0, 0.9, 0)
		k:pair(function() -- alarm bells
			k:box("A:F2C75C", { 0.95, 0.6, 0.8 }, { 0.85, 4.75, 0.7 }, { 0, 0, -30 })
		end)
	end)
	k:from(3, function()
		k:limb("Tail", 0, 1.6, 1.7)
		k:spike("A", 0.5, 0.7, { 0, 1.75, 2.4 })
		k:spike("A", 0.45, 0.6, { 0.15, 1.5, 3.2 })
		k:limb("Body", 0, 0.9, 0)
		k:box("A", { 0.3, 0.5, 0.3 }, { 0, 5, 0.7 })
	end)
	k:from(4, function() -- time bends around it
		k:limb("Body", 0, 0.9, 0)
		for i = 0, 3 do
			local a = i * math.pi / 2
			k:box("G", { 0.25, 0.25, 0.1 }, { math.cos(a) * 0.98, 3.35 + math.sin(a) * 0.98, 0.07 })
		end
		k:limb("Extra", 0, 3.35, 0.05)
		k.spin = true
		for i = 0, 3 do
			local a = i * math.pi / 2 + 0.6
			k:cyl(if i % 2 == 0 then "A" else "G", 0.25, 0.9, { math.cos(a) * 2.7, 3.6 + (i % 2) * 0.8, math.sin(a) * 2.7 }, { 0, i * 45, 0 })
		end
		k.spin = nil
	end)
	return k
end

local function Quackrown()
	local k = Kit.new("Quackrown", { P = "FFD83A", S = "FFF6C9", A = "FF8A2B", G = "7DEBFF" })
	k:limb("Body", 0, 0.6, 0)
	k:round("P", { 3.4, 1.9, 4 }, { 0, 1.25, 0.4 }, 0.8)
	k:box("P:F2BE23", { 2.7, 0.4, 3.2 }, { 0, 0.25, 0.4 })
	k:box("S", { 2.2, 1, 0.3 }, { 0, 1.35, -1.55 })
	k:limb("Tail", 0, 1.8, 2.1)
	k:box("P", { 1.6, 0.6, 1.1 }, { 0, 2.1, 2.35 }, { -35, 0, 0 })
	k:box("P:F2BE23", { 0.9, 0.5, 0.8 }, { 0, 2.6, 2.75 }, { -50, 0, 0 })
	k:pair(function()
		k:limb("Wing", 1.6, 1.7, 0.2)
		k:box("P:F2BE23", { 0.4, 1.2, 2 }, { 1.8, 1.6, 0.5 }, { -10, 0, 0 })
		k:box("P", { 0.35, 0.7, 1.1 }, { 1.95, 1.75, 1.3 }, { -20, 0, 0 })
	end)
	k:limb("Head", 0, 2.2, -0.5)
	k:round("P", { 2.6, 2.3, 2.3 }, { 0, 3.3, -0.7 }, 0.6)
	k:box("A", { 1.5, 0.35, 1.1 }, { 0, 2.95, -2.15 })
	k:box("A:E86F16", { 1.2, 0.28, 0.85 }, { 0, 2.65, -2.05 })
	k:face({ x = 0.75, y = 3.65, z = -1.87, d = 0.8, iris = "2E9BD6", cheek = "FF9F7A", cx = 1.05, cy = 2.95 })
	-- the crown it was born with
	k:box("A:FFB52E", { 1.9, 0.45, 1.7 }, { 0, 4.6, -0.7 })
	k:from(2, function()
		k:limb("Head", 0, 2.2, -0.5)
		for _, x in { -0.75, 0, 0.75 } do
			k:spike("A:FFB52E", 0.5, 0.8, { x, 4.8, -1.35 }, { 0, 90, 0 })
		end
		k:box("G", { 0.4, 0.4, 0.2 }, { 0, 4.6, -1.6 }, { 0, 0, 45 })
	end)
	k:from(3, function()
		k:limb("Body", 0, 0.6, 0)
		k:box("G:E0435F", { 2.9, 0.4, 0.5 }, { 0, 2.35, -1.05 }) -- royal scarf
		k:box("G:E0435F", { 0.7, 1.2, 0.3 }, { 0.8, 1.7, -1.75 }, { 0, 0, 10 })
		k:limb("Head", 0, 2.2, -0.5)
		k:pair(function()
			k:spike("A:FFB52E", 0.5, 0.8, { 0.75, 4.8, -0.05 }, { 0, 90, 0 })
		end)
	end)
	k:from(4, function() -- floats on its own whirl of bubbles
		k:limb("Head", 0, 2.2, -0.5)
		k:box("G", { 0.55, 0.8, 0.55 }, { 0, 5.55, -0.7 }, { 0, 45, 0 })
		k:limb("Extra", 0, 0.6, 0.4)
		k.spin = true
		for i = 0, 7 do
			local a = i * math.pi / 4
			k:ball(if i % 2 == 0 then "G" else "G:FFFFFF", if i % 2 == 0 then 0.8 else 0.5, { math.cos(a) * 2.7, 0.45 + (i % 3) * 0.35, 0.4 + math.sin(a) * 2.7 })
		end
		k.spin = nil
	end)
	return k
end

local function Lanternip()
	local k = Kit.new("Lanternip", { P = "B65FC9", S = "FFF6EA", A = "4FAE4A", G = "FFD257" })
	k:limb("Tail", 0, 0.6, 0) -- the root it hops on
	k:box("S", { 0.9, 0.5, 0.9 }, { 0, 0.55, 0 })
	k:box("S:EADBC8", { 0.45, 0.45, 0.45 }, { 0, 0.2, 0.05 })
	k:limb("Body", 0, 0.7, 0)
	k:round("S", { 2.3, 0.8, 2.3 }, { 0, 1.1, 0 }, 0.5)
	k:round("S", { 3.1, 1.2, 3 }, { 0, 1.95, 0 }, 0.7)
	k:round("P", { 3, 1.1, 2.9 }, { 0, 2.95, 0 }, 0.8)
	k:box("P:9A48AD", { 1.7, 0.4, 1.7 }, { 0, 3.6, 0 })
	k:pair(function() -- carved windows with light inside
		k:box("G", { 0.14, 0.7, 0.55 }, { 1.52, 2, 0.35 })
		k:box("G", { 0.14, 0.45, 0.4 }, { 1.52, 2, -0.45 })
	end)
	k:face({ x = 0.62, y = 2.15, z = -1.53, d = 0.78, iris = "E0912A", cheek = "FF9FB4", mouth = "open", my = 1.55 })
	k:pair(function()
		k:limb("Ear", 0.3, 3.7, 0)
		k:chain("A", { { 0.25, 3.7, 0 }, { 0.8, 4.5, 0 }, { 1.6, 4.9, 0 } }, { 0.35, 0.6 }, 0.5)
	end)
	k:limb("Head", 0, 3.7, 0)
	k:chain("A:6FCB62", { { 0, 3.7, 0.1 }, { 0, 4.7, 0.25 }, { 0, 5.4, 0.1 } }, { 0.4, 0.75 }, 0.6)
	k:from(2, function()
		k:limb("Head", 0, 3.7, 0)
		k:chain("A", { { 0, 3.7, 0.2 }, { 0, 4.4, 0.9 }, { 0, 4.6, 1.6 } }, { 0.35, 0.6 }, 0.5)
	end)
	k:from(3, function()
		k:limb("Body", 0, 0.7, 0)
		k:box("G", { 0.6, 0.6, 0.14 }, { 0, 2.95, -1.47 }, { 0, 0, 45 })
	end)
	k:from(4, function() -- hangs from its own hook, among fireflies
		k:limb("Extra", 0, 3.6, 0)
		k:chain("A:4A3D63", { { -1.6, 2.9, 0 }, { -1.6, 5, 0 }, { -0.6, 6, 0 }, { 0.6, 6, 0 }, { 1.6, 5, 0 }, { 1.6, 2.9, 0 } }, 0.24)
		k.spin = true
		for i = 0, 3 do
			local a = i * math.pi / 2
			k:box("G", { 0.28, 0.28, 0.28 }, { math.cos(a) * 2.3, 2.4 + i * 0.6, math.sin(a) * 2.3 }, { 45, 0, 45 })
		end
		k.spin = nil
	end)
	return k
end

local function Moonjar()
	local k = Kit.new("Moonjar", { P = "8FB8FF", S = "F4F8FF", A = "C98B54", G = "FFF1A6" })
	feet(k, "P:4E6BC2", 0.8, 0, 0.75)
	k:limb("Body", 0, 0.5, 0)
	k:round("P:4E6BC2", { 3.1, 0.7, 3 }, { 0, 0.75, 0 }, 0.6)
	k:box("P:39509B", { 2.5, 0.5, 2.4 }, { 0, 1.25, 0 }) -- night at the bottom
	k:limb("Tail", 0, 2.6, 0) -- the moon floats inside
	k:chain("G", { { 0.55, 3.75, 0.1 }, { -0.25, 3.45, 0.1 }, { -0.6, 2.75, 0.1 }, { -0.25, 2.05, 0.1 }, { 0.55, 1.75, 0.1 } }, { 0.45, 0.75, 0.75, 0.45 })
	k:limb("Body", 0, 0.5, 0)
	local glass = k:box("P", { 3, 3.2, 2.9 }, { 0, 2.65, 0 })
	glass.Transparency = 0.62
	k:pair(function()
		k:box("S", { 0.22, 2.7, 0.22 }, { 1.45, 2.65, -1.4 }) -- glints on the edges
		k:box("S", { 0.22, 2.7, 0.22 }, { 1.45, 2.65, 1.4 })
	end)
	k:face({ x = 0.65, y = 2.55, z = -1.5, d = 0.8, white = true, iris = "4E6BC2", cheek = "FFA9C6", mouth = "smile", my = 1.85 })
	k:limb("Head", 0, 4.2, 0)
	k:box("S", { 2.7, 0.35, 2.6 }, { 0, 4.4, 0 })
	k:round("A", { 2.1, 0.8, 2 }, { 0, 4.95, 0 }, 0.4) -- cork
	k:from(2, function()
		k:limb("Extra", 0, 2.6, 0)
		for _, p in { { 0.75, 3.5, 0.5 }, { 0.6, 2.6, 0.7 }, { -1, 3.6, 0.6 } } do
			k:box("G", { 0.24, 0.24, 0.24 }, p, { 45, 0, 45 })
		end
	end)
	k:from(3, function()
		k:limb("Head", 0, 4.2, 0)
		k:chain("A:F2D7A6", { { -1.4, 4.3, -1.35 }, { 0, 4.15, -1.45 }, { 1.4, 4.3, -1.35 } }, 0.2)
		k:box("G", { 0.7, 0.7, 0.16 }, { 0.9, 3.95, -1.56 }, { 0, 0, 45 }) -- star tag
	end)
	k:from(4, function() -- the night spills out
		k:limb("Head", 0, 4.2, 0)
		k:pair(function()
			k:crystal("P", 0.6, 1.3, { 0.65, 5.2, 0.2 }, { 0, 0, -15 })
		end)
		k:limb("Extra", 0, 2.6, 0)
		k.spin = true
		for i = 0, 4 do
			local a = i * math.pi * 2 / 5
			k:box(if i % 2 == 0 then "G" else "P", { 0.4, 0.4, 0.4 }, { math.cos(a) * 2.6, 2.6 + (i % 3) * 0.9, math.sin(a) * 2.6 }, { 45, 0, 45 })
		end
		k.spin = nil
	end)
	return k
end

local function Voidonut()
	local k = Kit.new("Voidonut", { P = "3A2470", S = "B98CFF", A = "FF5FC4", G = "6FF7FF" })
	feet(k, "P:27174F", 0.8, 0, 0.75)
	-- a standing ring of dough with glaze on its front, and nothing at all in the middle
	local function ring(role: string, radius: number, width: number, z: number, n: number, from: number?, to: number?)
		local points = {}
		for i = from or 0, to or n do
			local a = i * math.pi * 2 / n + math.pi / 2
			table.insert(points, { math.cos(a) * radius, 2.95 + math.sin(a) * radius, z })
		end
		k:chain(role, points, width)
	end
	k:limb("Body", 0, 0.5, 0)
	ring("P", 1.75, 1.35, 0.1, 10)
	ring("S", 1.75, 0.95, -0.4, 10)
	k:limb("Extra", 0, 2.95, 0)
	k:cyl("E:07040F", 0.5, 2.3, { 0, 2.95, 0.1 }, { 0, 90, 0 }, "Void")
	k:limb("Body", 0, 0.5, 0)
	k:face({ x = 1.5, y = 3.2, z = -0.92, d = 0.85, white = true, iris = "FF5FC4", cheek = "FF9BDD", cx = 1.35, cy = 2.5, mouth = "smile", my = 1.25 })
	for i, p in { { -0.7, 4.75, 35 }, { 0.35, 4.6, -20 }, { 1.2, 4.2, 60 }, { -1.35, 4.05, -50 }, { 0.95, 1.6, 20 }, { -0.95, 1.55, -30 } } do -- sprinkles
		k:box(if i % 2 == 0 then "A" else "G", { 0.5, 0.18, 0.18 }, { p[1], p[2], -0.92 }, { 0, 0, p[3] })
	end
	k:from(2, function()
		k:limb("Extra", 0, 2.95, 0)
		k:cyl("G", 0.14, 0.9, { 0, 2.95, -0.2 }, { 0, 90, 0 })
	end)
	k:from(3, function()
		k:limb("Head", 0, 4.6, 0)
		k:pair(function()
			k:spike("A", 0.6, 1.1, { 0.85, 5.1, 0.1 }, { 0, 0, -20 })
		end)
	end)
	k:from(4, function() -- an accretion disc of stars
		k:limb("Extra", 0, 2.95, 0)
		k.spin = true
		for i = 0, 7 do
			local a = i * math.pi / 4
			k:box(if i % 3 == 0 then "A" elseif i % 3 == 1 then "G" else "S", { 0.9, 0.2, 0.45 }, { math.cos(a) * 3.3, 2.95 + math.cos(a) * 0.6, math.sin(a) * 3.3 }, { 0, -math.deg(a) + 90, 0 })
		end
		k.spin = nil
	end)
	return k
end

local function Magmuffin()
	local k = Kit.new("Magmuffin", { P = "5A3B4A", S = "FFE3B8", A = "FF7A2B", G = "FFD23D" })
	feet(k, "P:3F2836", 0.7, 0, 0.7)
	k:limb("Body", 0, 0.5, 0)
	k:box("P", { 2.3, 0.7, 2.3 }, { 0, 0.85, 0 })
	k:box("P", { 2.6, 0.7, 2.6 }, { 0, 1.5, 0 })
	k:box("P", { 2.9, 0.6, 2.9 }, { 0, 2.1, 0 })
	k:pair(function() -- paper folds of the cup
		for _, x in { 0.35, 1.05 } do
			k:box("P:7C5464", { 0.24, 1.75, 0.2 }, { x, 1.45, 1.38 }, { -9, 0, -4 })
		end
		k:box("G", { 0.14, 0.9, 0.2 }, { 1.42, 1.6, 0.3 }, { 0, 0, -9 }) -- glowing cracks
	end)
	k:face({ x = 0.6, y = 1.75, z = -1.52, d = 0.74, iris = "FF7A2B", cheek = "FF9A6B", mouth = "open", my = 1.2 })
	k:limb("Head", 0, 2.4, 0)
	k:round("A", { 3.7, 1.1, 3.6 }, { 0, 2.95, 0 }, 0.8)
	k:round("A:FF9A3D", { 2.8, 0.9, 2.7 }, { 0, 3.75, 0 }, 0.6)
	k:pair(function(s)
		k:box("A", { 0.5, 0.8, 0.3 }, { 1.05, 2.3, -1.6 + (s + 1) * 0.02 }) -- lava drips
	end)
	k:box("P", { 0.7, 0.35, 0.6 }, { -0.8, 3.65, -1.1 }, { 0, 15, 10 }) -- chunks of coal
	k:box("P", { 0.6, 0.35, 0.6 }, { 1.2, 3.5, 0.5 }, { 0, 30, 0 })
	k:from(2, function()
		k:limb("Head", 0, 2.4, 0)
		k:box("G", { 1.6, 0.35, 1.5 }, { 0, 4.3, 0 })
		k:box("P", { 0.5, 0.35, 0.5 }, { 0.5, 4.15, -0.9 }, { 0, 15, 0 })
	end)
	k:from(3, function()
		k:limb("Tail", 0, 4.4, 0)
		k:spike("G", 0.7, 1.4, { 0.1, 4.4, -0.1 }, { 0, 90, 0 }) -- one flame, like a candle
		k:spike("A:FF4B2B", 0.6, 0.9, { 0.4, 4.4, 0.15 }, { 0, -90, 0 })
	end)
	k:from(4, function() -- a small volcano
		k:limb("Head", 0, 2.4, 0)
		k:pair(function()
			k:spike("P", 0.8, 1.2, { 1.3, 3.9, 0.3 }, { 0, 0, -20 })
			k:spike("P:7C5464", 0.6, 0.8, { 1.2, 3.9, -0.7 }, { 0, 0, -20 })
		end)
		k:limb("Extra", 0, 4, 0)
		k.spin = true
		for i = 0, 4 do
			local a = i * math.pi * 2 / 5
			k:box(if i % 2 == 0 then "G" else "A", { 0.45, 0.45, 0.45 }, { math.cos(a) * 2.5, 4 + (i % 3) * 0.6, math.sin(a) * 2.5 }, { 45, 0, 45 })
		end
		k.spin = nil
	end)
	return k
end

return { Magmuffin, Kettlebub, Bootsprout, Toastle, Coinkle, Drumbug, Gumglobe, Clockodile, Quackrown, Lanternip, Moonjar, Voidonut }
