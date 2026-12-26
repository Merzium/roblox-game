-- Entities that belong to no island: event guests, forgotten gods and the last three things there are.
local Kit = require("./kit")

-- Something is erasing it, one cube at a time, and it has not noticed yet.
local function Unmade()
	local k = Kit.new("Unmade", { P = "4A3F8C", S = "7D6FD0", A = "FF6FB5", G = "7CF5FF" })
	k:float(0.05)
	k:limb("Body", 0, 2.6, 0)
	k:box("P", { 1.7, 1.9, 1 }, { 0.1, 3.2, 0 })
	k:box("S", { 0.9, 0.9, 1.04 }, { -0.3, 3.8, 0 })
	k:box("P", { 0.8, 0.8, 0.8 }, { 0.3, 1.8, 0 })
	k:box("G", { 0.5, 0.5, 1.08 }, { 0.45, 3, 0 })
	k:limb("Head", 0, 4.3, 0)
	k:move("gaze;sway,0,0,1,0.9,0.14")
	k:box("P", { 1.3, 1.4, 1.2 }, { 0, 5, 0 })
	k:box("S", { 0.7, 0.7, 0.7 }, { 0.5, 5.6, 0.2 })
	k:box("E:0E0820", { 0.9, 0.7, 0.1 }, { -0.1, 4.95, -0.62 })
	k:slit("G", 0.34, 0.34, { -0.3, 5, -0.7 })
	k:box("G", { 0.2, 0.2, 0.08 }, { 0.25, 5, -0.68 }) -- one eye already gone
	k:limb("ArmL", -0.8, 3.9, 0)
	k:chain("P", { { -0.8, 3.9, 0 }, { -1.6, 3, -0.3 }, { -1.5, 2, -0.9 } }, { 0.55, 0.45 })
	k:hand("S", { -1.5, 1.85, -1.1 }, { -30, 0, 0 }, 0.75)
	k:limb("Dust", 0.6, 3, 0) -- the side that is leaving
	k:move("bob,1,0.4,0,0.9,0.25;glitch,0,1,0,1.1,0.2")
	for i = 0, 9 do
		local s = 0.62 - i * 0.045
		k:box(if i % 4 == 3 then "G" elseif i % 2 == 0 then "S" else "P", { s, s, s }, { 1.25 + i * 0.2, 4.1 - i * 0.05 + ((i * 7) % 5) * 0.42 - 0.7, ((i * 3) % 4 - 1.5) * 0.36 }, { i * 20, i * 35, 0 })
	end
	k:limb("Tail", 0, 1.4, 0)
	k:move("bob,0,1,0,1.3,0.2")
	for i = 0, 3 do
		local s = 0.55 - i * 0.1
		k:box(if i % 2 == 0 then "P" else "A", { s, s, s }, { 0.25 - i * 0.15, 1.2 - i * 0.32, 0.1 * i }, { 0, 30 * i, 0 })
	end
	k:from(2, function()
		k:limb("Halo", 0, 5, 0)
		k:move("spin,0,1,0,0.8")
		for i = 0, 4 do
			local a = i * 1.257
			k:box("A", { 0.32, 0.32, 0.32 }, { math.cos(a) * 1.5, 6.2, math.sin(a) * 1.5 }, { 0, i * 30, 0 })
		end
	end)
	k:from(3, function()
		k:limb("Copy", 0, 3.6, 0.8)
		k:move("glitch,1,0,0,1.7,0.9")
		k:glass(0.5, function()
			k:box("G", { 1.9, 2.2, 0.1 }, { -0.2, 3.3, 0.8 })
			k:box("G", { 1.4, 1.5, 0.1 }, { -0.2, 5.2, 0.8 })
		end)
	end)
	k:from(4, function()
		k:limb("Frame", 0, 3.4, 0)
		k:move("tick,0,0,1,0.7,1.5708")
		for i = 0, 3 do -- the cursor that selects it
			local x, y = if i < 2 then 2.9 else -2.9, if i % 2 == 0 then 2.9 else -2.9
			k:box("G", { 1, 0.2, 0.2 }, { x - 0.4 * (x / 2.9), 3.6 + y, 0.2 })
			k:box("G", { 0.2, 1, 0.2 }, { x, 3.6 + y - 0.4 * (y / 2.9), 0.2 })
		end
	end)
	return k
end

-- It crossed nine skies to arrive here and still beats.
local function CometHeart()
	local k = Kit.new("CometHeart", { P = "3B4470", S = "5D6AA6", A = "FFB85C", G = "7DE3FF" })
	k:float(0.12)
	k:limb("Core", 0, 2.8, -0.4)
	k:move("beat,0,0,0,3,0.14")
	k:box("G", { 1.3, 1.3, 1.3 }, { 0, 2.8, -0.4 }, { 45, 0, 45 })
	k:box("A", { 0.8, 0.8, 1.5 }, { 0, 2.8, -0.5 }, { 0, 0, 45 })
	k:limb("Shell", 0, 2.8, 0)
	k:move("sway,0,0,1,0.8,0.1")
	for i = 0, 5 do
		local a = i * 1.047 + 0.3
		k:box(if i % 2 == 0 then "P" else "S", { 1.25, 1.2, 1.7 }, { math.cos(a) * 1.35, 2.8 + math.sin(a) * 1.35, 0.15 }, { i * 25, 20, math.deg(a) })
	end
	k:box("P", { 1.9, 1.9, 0.9 }, { 0, 2.8, 0.9 }, { 10, 0, 30 })
	k:limb("Tail", 0, 3, 1)
	k:move("sway,0,1,0,2.6,0.1;beat,0,0,0,5,0.05")
	for i = 0, 4 do
		local a = i * 1.257
		k:blade(if i % 2 == 0 then "G" else "A", { math.cos(a) * 0.7, 3 + math.sin(a) * 0.7, 1.2 }, { math.cos(a) * 1.3, 4.6 + math.sin(a) * 0.9 + (i % 2) * 0.7, 4 + (i % 3) * 0.5 }, 0.7, 0.45)
	end
	k:limb("Head", 0, 2.8, -1)
	k:move("gaze")
	k:pair(function()
		k:slit("E:FFFFFF", 0.42, 0.18, { 0.36, 3, -1.36 }, -18)
	end)
	k:from(2, function()
		k:pair(function()
			k:limb("Arm", 1.6, 2.4, 0)
			k:box("S", { 0.6, 0.6, 0.6 }, { 2.4, 2.2, -0.2 }, { 20, 30, 0 })
			k:hand("P", { 2.6, 1.7, -0.7 }, { -50, 0, 0 }, 0.85)
		end)
	end)
	k:from(3, function()
		k:limb("Orbit", 0, 2.8, 0)
		k:move("spin,0.3,1,0,1.1")
		k:ring("G", 2.6, 0.14, 0.14, 10, { 0, 2.8, 0 }, { 80, 0, 0 })
		k:box("A", { 0.6, 0.6, 0.6 }, { 2.6, 2.8, 0 }, { 45, 0, 45 })
	end)
	k:from(4, function()
		k:limb("Crown", 0, 4.4, 0)
		k:move("bob,0,1,0,3,0.1")
		k:rays("A", 1.7, 1.2, 0.5, 5, { 0, 2.8, 0.1 }, nil, 40, 100)
	end)
	return k
end

-- The hand is still looking for its Titan. Do not point at it.
local function TitanHand()
	local k = Kit.new("TitanHand", { P = "8D97B0", S = "4A5270", A = "D98C3A", G = "FF5B4C" })
	k:limb("Body", 0, 1, 0)
	k:box("S", { 2.4, 1.5, 1.6 }, { 0, 0.75, 0 })
	k:box("A", { 2.8, 0.4, 2 }, { 0, 1.35, 0 })
	k:box("P", { 3, 2.4, 1.2 }, { 0, 2.75, 0 })
	k:box("S", { 3.1, 0.3, 1.3 }, { 0, 3.75, 0 })
	k:limb("Head", 0, 2.7, -0.6)
	k:move("gaze")
	k:eye(1.6, { 0, 2.7, -0.4 }, "FF5B4C", nil, "F4E9D2")
	for i = 0, 3 do
		k:limb("Finger" .. i, -1.1 + i * 0.74, 4, 0)
		k:move(`sway,1,0,0,1.4,0.14,{i * 0.7}`)
		local x, long = -1.1 + i * 0.74, if i == 1 or i == 2 then 1.15 else 0.95
		k:box("P", { 0.62, long, 0.8 }, { x, 4 + long / 2, 0 }, { -6, 0, (1.5 - i) * 5 })
		k:box("A", { 0.44, 0.3, 0.6 }, { x - (1.5 - i) * 0.09, 4.1 + long, -0.06 }, { -10, 0, (1.5 - i) * 6 })
		k:box("P", { 0.54, long * 0.85, 0.7 }, { x - (1.5 - i) * 0.14, 4.2 + long * 1.45, -0.2 }, { -22, 0, (1.5 - i) * 7 })
	end
	k:limb("Thumb", 1.6, 2.4, 0)
	k:move("sway,0,0,1,1.4,0.12,2")
	k:chain("P", { { 1.4, 2.2, 0 }, { 2.4, 2.9, -0.2 }, { 2.6, 3.9, -0.5 } }, { 0.75, 0.6 })
	k:from(2, function()
		k:limb("Body", 0, 1, 0)
		k:pair(function()
			k:cyl("A", 1.3, 0.3, { 1.6, 2.4, 0.4 }, { 0, 0, 90 })
			k:box("G", { 0.16, 1.4, 0.1 }, { 1.2, 2.7, -0.62 })
		end)
	end)
	k:from(3, function()
		k:limb("Halo", 0, 1.4, 0)
		k:move("tick,0,1,0,1.5,0.5236")
		k:ring("S", 2.3, 0.4, 0.3, 8, { 0, 1, 0 }, { 90, 0, 0 })
		k:rays("G", 2.4, 0.6, 0.4, 4, { 0, 1, 0 }, { 90, 0, 0 })
	end)
	k:from(4, function() -- five rings for five kingdoms
		k:limb("Crown", 0, 5, 0)
		k:pair(function()
			k:eye(0.6, { 0.38, 6, -0.75 }, "FFC24B")
			k:eye(0.5, { 1.12, 5.6, -0.7 }, "FFC24B")
		end)
		k:limb("Tail", 0, 0.5, 0.8)
		k:chain("G", { { 0, 0.6, 0.8 }, { 0.6, 0.4, 1.7 }, { 1.6, 0.2, 2.2 } }, 0.2)
	end)
	return k
end

-- Nobody prays to it any more. It is not angry; it is patient.
local function ForgottenGod()
	local k = Kit.new("ForgottenGod", { P = "6D7089", S = "474A66", A = "3BBE9A", G = "9FFFD9" })
	k:limb("Body", 0, 1.4, 0)
	k:box("S", { 4.6, 1.2, 2.6 }, { 0, 0.6, 0.3 })
	k:box("P", { 3.8, 1, 2.2 }, { 0, 1.6, 0.3 }, { 0, 4, 0 })
	k:box("P", { 1.6, 0.8, 1.6 }, { 0, 2.4, 0.3 })
	k:box("A", { 2, 0.24, 1.6 }, { -1.1, 2.16, 0.4 })
	k:limb("Head", 0, 4, 0)
	k:move("sway,0,1,0,0.35,0.12;bob,0,1,0,0.6,0.08")
	k:box("P", { 2.7, 1.4, 2 }, { 0, 3.4, 0 })
	k:box("P", { 3, 1.9, 2.2 }, { 0, 5, 0.1 })
	k:box("S", { 3.1, 0.4, 2.3 }, { 0, 4.5, 0.1 })
	k:box("P", { 0.7, 1.5, 0.6 }, { 0, 4.3, -1.15 })
	k:box("E:15182A", { 1.4, 0.24, 0.12 }, { 0, 3.3, -1.02 })
	k:box("E:15182A", { 0.9, 0.55, 0.12 }, { 0.8, 4.95, -1.02 })
	k:box("E:15182A", { 0.9, 0.55, 0.12 }, { -0.8, 4.95, -1.02 })
	k:disc("G", 0.42, { 0.8, 4.95, -1.1 })
	k:blade("E:15182A", { -0.5, 5.9, -1.02 }, { -1, 3.6, -1.02 }, 0.24, 0.1) -- the crack that took the other eye
	k:limb("Chunk", -1.9, 5.6, 0)
	k:move("bob,1,1,0,0.7,0.12,1;sway,0,0,1,0.5,0.12")
	k:box("P", { 0.9, 1.3, 1.5 }, { -2.1, 5.7, 0 }, { 10, 0, 16 })
	for i = 0, 4 do -- a crown of pillars, one missing
		k:limb("Pillar" .. i, 0, 6.6, 0)
		k:move(`bob,0,1,0,0.7,0.12,{i * 1.2}`)
		local a = math.rad(-20 + i * 55)
		local x, z = math.cos(a) * 1.5, math.sin(a) * 1.1 + 0.2
		k:box("S", { 0.5, 1.5 + (i % 2) * 0.5, 0.5 }, { x, 7 + (i % 2) * 0.2, z })
		k:box("A", { 0.7, 0.22, 0.7 }, { x, 7.85 + (i % 2) * 0.45, z })
	end
	k:from(2, function()
		k:pair(function()
			k:limb("Arm", 2.6, 2.4, 0)
			k:hand("P", { 2.9, 2.2, -1.2 }, { -20, 0, 0 }, 1.5)
			k:box("A", { 1.1, 0.24, 0.8 }, { 2.9, 1.9, -1 }, { -20, 0, 0 })
		end)
	end)
	k:from(3, function()
		k:limb("Glyphs", 0, 5, 1.4)
		k:move("spin,0,0,1,0.18")
		k:ring("G", 2.9, 0.14, 0.12, 9, { 0, 5, 1.6 })
	end)
	k:from(4, function() -- its name, in a script no one reads
		k:limb("Glyphs", 0, 5, 1.4)
		for i = 0, 4 do
			local a = i * 1.257
			local x, y = math.cos(a) * 3.4, 5 + math.sin(a) * 3.4
			k:box("G", { 0.7, 0.16, 0.12 }, { x, y + 0.25, 1.6 })
			k:box("G", { 0.16, 0.6, 0.12 }, { x + (i % 2) * 0.24 - 0.12, y - 0.1, 1.6 })
		end
	end)
	return k
end

-- Follow one edge with your finger. You will arrive before you leave.
local function Paradox()
	local k = Kit.new("Paradox", { P = "F0ECFF", S = "8C7BE0", A = "2B2358", G = "FFD56B" })
	k:float(0.08)
	k:limb("Shape", 0, 3.6, 0)
	k:move("sway,0,1,0,0.7,0.35")
	local v = { { 0, 6.6 }, { 2.7, 2 }, { -2.7, 2 } }
	for i = 1, 3 do
		local a, b = v[i], v[i % 3 + 1]
		local mx, my = (a[1] + b[1]) / 2, (a[2] + b[2]) / 2
		local angle = math.deg(math.atan2(b[2] - a[2], b[1] - a[1]))
		local nx, ny = -math.sin(math.rad(angle)), math.cos(math.rad(angle))
		for layer, role in { "P", "S", "A" } do
			local o = (layer - 2) * 0.46
			k:box(role, { 5.4, 0.46, 0.9 + layer * 0.06 }, { mx + nx * o, my + ny * o, (layer - 2) * 0.12 }, { 0, 0, angle })
		end
	end
	k:limb("Head", 0, 3.5, 0)
	k:move("gaze;tick,0,0,1,0.5,2.0944")
	k:eye(1.35, { 0, 3.5, 0 }, "FFD56B", nil, "F0ECFF")
	k:pair(function()
		k:limb("Arm", 2.6, 2, 0)
		k:chain("A", { { 2.4, 2, 0 }, { 3, 1, -0.4 }, { 2.2, 0.6, -1 } }, { 0.32, 0.26 })
		k:hand("P", { 2, 0.65, -1.15 }, { 20, 40, 0 }, 0.65)
	end)
	k:from(2, function()
		k:limb("Inner", 0, 3.5, 0)
		k:move("spin,0,0,1,-0.6")
		k:ring("G", 1.2, 0.14, 0.2, 3, { 0, 3.5, 0 }, nil, 30, 390)
	end)
	k:from(3, function()
		k:limb("Stairs", 0, 3.5, 0)
		k:move("spin,0,1,0,0.6")
		for i = 0, 7 do -- stairs that only go up
			local a = i * 0.785
			k:box("S", { 0.9, 0.2, 0.6 }, { math.cos(a) * 3.1, 1.4 + i * 0.55, math.sin(a) * 3.1 }, { 0, -math.deg(a), 0 })
		end
	end)
	k:from(4, function()
		k:limb("Echo", 0, 3.6, 0.9)
		k:move("sway,0,1,0,0.7,-0.35;beat,0,0,0,0.9,0.06")
		k:glass(0.45, function()
			k:ring("S", 2.9, 0.4, 0.2, 3, { 0, 3.6, 1 }, nil, -90, 270)
		end)
		k:limb("Tips", 0, 3.6, 0)
		k:move("sway,0,1,0,0.7,0.35")
		for i = 1, 3 do
			k:box("G", { 0.7, 0.7, 0.7 }, { v[i][1] * 1.12, v[i][2] + (v[i][2] - 3.5) * 0.14, 0 }, { 45, 0, 45 })
		end
	end)
	return k
end

-- Half of it is always leaving. Which half is a matter of the hour.
local function Eclipse()
	local k = Kit.new("Eclipse", { P = "FFF0C9", S = "1B1533", A = "FF9A3D", G = "FFE58A" })
	k:float(0.08)
	k:pair(function(s)
		local role, trim = if s > 0 then "P" else "S", if s > 0 then "A" else "P:5B47B8"
		k:limb("Body", 0, 3, 0)
		k:box(role, { 0.72, 1.7, 1 }, { 0.36, 4, 0 })
		k:blade(role, { 0.42, 3.4, 0 }, { 0.36, 0.2, 0.2 }, 0.7, 1)
		k:blade(trim, { 0.7, 3.2, 0.1 }, { 1.2, 0.9, 0.5 }, 0.6, 0.5)
		k:box(trim, { 0.14, 1.3, 0.1 }, { 0.3, 4, -0.54 }, { 0, 0, 14 })
		k:limb("Head", 0, 5, 0)
		k:move("gaze")
		k:box(role, { 0.56, 1.3, 1.1 }, { 0.28, 5.6, 0 })
		k:slit(if s > 0 then "E:1B1533" else "G", 0.34, 0.16, { 0.28, 5.65, -0.58 }, -14)
		k:limb("Arm", 0.8, 4.6, 0)
		k:chain(role, { { 0.8, 4.6, 0 }, { 1.7, 4, -0.2 }, { 1.9, 5, -0.8 } }, { 0.42, 0.34 })
		k:hand(role, { 1.95, 5.1, -0.95 }, { 20, 0, 0 }, 0.7)
		k:limb("Wing", 0.7, 4.6, 0.5)
		k:wing({ 0.6, 4.5, 0.6 }, 20, { { role, 58, 3, 0.85 }, { trim, 34, 3.4, 0.85 }, { role, 10, 2.8, 0.8 } })
	end)
	k:limb("Disc", 0, 5.6, 1)
	k:move("spin,0,0,1,0.4")
	k:disc("S", 2.9, { 0, 5.6, 1 }) -- the moon in front of the sun
	k:rays("G", 1.45, 0.8, 0.5, 10, { 0, 5.6, 1.1 })
	k:from(2, function()
		k:limb("Orbs", 0, 5, -0.9)
		k:move("spin,0,1,0,0.9")
		k:ball("G", 0.7, { 2.5, 3, 0 })
		k:ball("S", 0.7, { -2.5, 3, 0 })
	end)
	k:from(3, function()
		k:limb("Ring", 0, 5.6, 1.1)
		k:move("spin,0,0,1,-0.25")
		k:ring("A", 2.7, 0.22, 0.2, 10, { 0, 5.6, 1.2 })
	end)
	k:from(4, function()
		k:limb("Shadow", 0, 3, 0)
		k:move("spin,0,1,0,-0.5")
		for i = 0, 3 do
			local a = i * 1.571
			k:blade(if i % 2 == 0 then "G" else "S", { math.cos(a) * 3, 1.4, math.sin(a) * 3 }, { math.cos(a) * 3, 3, math.sin(a) * 3 }, 0.6, 0.4)
		end
	end)
	return k
end

-- The machine that decides who may be king. It has never said yes.
local function CrownEngine()
	local k = Kit.new("CrownEngine", { P = "F0C050", S = "8A5A2A", A = "E9EEFF", G = "57E6FF" })
	k:float(0.05)
	k:limb("Core", 0, 3.4, 0)
	k:move("beat,0,0,0,2.4,0.08;spin,0,1,0,0.8")
	k:box("G", { 1.3, 1.3, 1.3 }, { 0, 3.4, 0 }, { 45, 0, 45 })
	k:limb("Low", 0, 1.8, 0)
	k:move("tick,0,1,0,1,0.7854")
	k:ring("S", 1.7, 0.5, 0.5, 8, { 0, 1.7, 0 }, { 90, 0, 0 })
	k:rays("P", 1.9, 0.7, 0.7, 4, { 0, 1.7, 0 }, { 90, 0, 0 })
	k:limb("Crown", 0, 4.4, 0)
	k:move("tick,0,1,0,-1,0.3927")
	k:ring("P", 1.7, 0.6, 0.4, 8, { 0, 4.6, 0 }, { 90, 0, 0 })
	for i = 0, 7 do
		local a = i * 0.785 + 0.39
		k:blade(if i % 2 == 0 then "P" else "A", { math.cos(a) * 1.75, 4.8, math.sin(a) * 1.75 }, { math.cos(a) * 2.1, if i % 2 == 0 then 6.7 else 5.9, math.sin(a) * 2.1 }, 0.62, 0.3)
	end
	k:limb("Head", 0, 3.4, 0)
	k:move("gaze")
	k:box("A", { 1.5, 0.5, 0.3 }, { 0, 3.95, -1.25 })
	k:box("S", { 1.2, 1, 0.24 }, { 0, 3.2, -1.25 })
	k:pair(function()
		k:slit("G", 0.34, 0.16, { 0.3, 3.4, -1.42 }, -12)
		k:limb("Piston", 1.3, 3, 0)
		k:move("bob,0,1,0,2.4,0.18")
		k:cyl("A", 1.7, 0.36, { 1.35, 3.1, 0.5 }, { 0, 0, 90 })
		k:box("P", { 0.6, 0.4, 0.6 }, { 1.35, 3.7, 0.5 })
	end)
	k:blade("S", { 0, 1.4, 0 }, { 0, 0, 0 }, 1.4, 1.4)
	k:from(2, function()
		k:pair(function()
			k:limb("Arm", 1.9, 3, 0)
			k:box("S", { 0.6, 0.6, 0.6 }, { 2.4, 3, 0 }, { 0, 0, 45 })
			k:blade("A", { 2.4, 2.9, 0 }, { 2.6, 1.1, -0.7 }, 0.6, 0.3)
		end)
	end)
	k:from(3, function()
		k:limb("Crown2", 0, 6.4, 0)
		k:move("spin,0,1,0,0.7;bob,0,1,0,1.2,0.12")
		k:ring("A", 0.8, 0.3, 0.24, 6, { 0, 7, 0 }, { 90, 0, 0 })
	end)
	k:from(4, function()
		k:limb("Halo", 0, 4, 1)
		k:move("tick,0,0,1,1.6,0.5236")
		k:rays("G", 2.6, 0.9, 0.4, 6, { 0, 4.2, 0.9 })
	end)
	return k
end

-- [ this line was removed ]
local function Nameless()
	local k = Kit.new("Nameless", { P = "EDE3D6", S = "1A1420", A = "7E1230", G = "FF2E4F" })
	k:limb("Body", 0, 3, 0.4)
	k:box("S", { 2.6, 6.2, 1.2 }, { 0, 3.3, 0.6 })
	k:box("S", { 3.2, 2.2, 1.6 }, { 0, 1.2, 0.5 })
	k:hem("S", 0.5, 3.1, 1.8, 0.5)
	k:box("S", { 2, 1, 1.1 }, { 0, 6.8, 0.6 })
	k:pair(function()
		k:box("S", { 0.6, 5.4, 1.5 }, { 1.4, 3.2, 0.1 }, { 0, -14, 3 })
	end)
	for i = 0, 3 do -- a column of borrowed faces
		k:limb("Face" .. i, 0, 5.9 - i * 1.4, -0.1)
		k:move(`sway,0,0,1,0.7,0.16,{i * 1.7};gaze`)
		local y = 5.9 - i * 1.4
		k:box("P", { 1.3 - (i % 2) * 0.16, 1.15, 0.4 }, { (i % 2) * 0.2 - 0.1, y, -0.15 })
		k:box("E:1A1420", { 0.8, 0.1, 0.1 }, { (i % 2) * 0.2 - 0.1, y - 0.35, -0.38 })
	end
	k:limb("Bar", 0, 5, -0.5)
	k:move("glitch,1,0,0,2.1,0.35")
	for i = 0, 3 do
		k:box("E:08050B", { 1.9, 0.36, 0.2 }, { (i % 2) * 0.24 - 0.12, 6.05 - i * 1.4, -0.46 }) -- eyes redacted
	end
	k:from(2, function()
		k:pair(function(s)
			k:limb("Arm", 1.3, 4.6, 0)
			for i = 0, 1 do
				k:chain("S", { { 1.3, 4.8 - i * 1.6, 0 }, { 2.5, 4 - i * 1.6, -0.3 }, { 2.7, 5 - i * 1.6, -1 } }, { 0.36, 0.28 })
				k:box("P", { 0.4, 0.55, 0.2 }, { 2.7, 5.3 - i * 1.6, -1.05 }, { 0, 0, s * 10 })
			end
		end)
	end)
	k:from(3, function()
		k:limb("Wound", 0, 4, -0.4)
		k:move("beat,0,0,0,1.6,0.1")
		k:box("G", { 0.2, 5.4, 0.1 }, { 1, 3.7, -0.35 })
		k:box("G", { 0.2, 5.4, 0.1 }, { -1, 3.7, -0.35 })
	end)
	k:from(4, function()
		k:limb("Halo", 0, 6.6, 1)
		k:move("glitch,0,1,0,1.3,0.3")
		for i = 0, 3 do
			k:box(if i % 2 == 0 then "G" else "A", { 4.6 - i * 0.9, 0.22, 0.16 }, { 0, 7.6 + i * 0.42, 0.9 })
		end
	end)
	return k
end

-- It opens inwards, wherever you stand.
local function LastDoor()
	local k = Kit.new("LastDoor", { P = "2A2140", S = "493A72", A = "D8B25A", G = "FFF7DE" })
	k:limb("Body", 0, 0.4, 0)
	k:box("S", { 4.4, 0.5, 2.4 }, { 0, 0.25, 0 })
	k:box("P", { 3.8, 0.4, 1.8 }, { 0, 0.7, 0.1 })
	k:pair(function()
		k:box("P", { 0.7, 5.4, 1 }, { 1.7, 3.6, 0.2 })
		k:box("A", { 0.24, 5, 1.1 }, { 1.3, 3.4, 0.2 })
		k:box("S", { 1, 0.5, 1.3 }, { 1.7, 6.3, 0.2 })
		k:blade("A", { 1.7, 6.5, 0.2 }, { 1.9, 7.7, 0.2 }, 0.6, 0.5)
	end)
	k:ring("P", 1.55, 0.7, 0.9, 6, { 0, 6.2, 0.2 }, nil, 0, 180)
	k:limb("Light", 0, 3.4, 0.4)
	k:move("beat,0,0,0,1.1,0.03")
	k:box("G", { 2.4, 5.2, 0.12 }, { 0, 3.5, 0.45 })
	k:box("G", { 1.6, 1, 0.12 }, { 0, 6.5, 0.45 })
	k:limb("Head", 0, 3.5, 0.2)
	k:move("bob,0,0,1,0.5,0.2")
	k:box("E:0C0814", { 0.62, 0.8, 0.12 }, { 0, 4.5, 0.32 }) -- someone tall, waiting
	k:box("E:0C0814", { 1, 1.7, 0.12 }, { 0, 3.3, 0.32 })
	k:box("E:0C0814", { 0.7, 1.7, 0.12 }, { 0, 1.8, 0.32 })
	k:limb("LeafL", -1.25, 3.4, 0)
	k:move("sway,0,1,0,0.5,0.2")
	k:box("S", { 1.3, 5, 0.24 }, { -1.75, 3.4, -0.6 }, { 0, 55, 0 })
	k:box("A", { 0.8, 1.6, 0.3 }, { -1.75, 4.4, -0.6 }, { 0, 55, 0 })
	k:box("A", { 0.8, 1.6, 0.3 }, { -1.75, 2.4, -0.6 }, { 0, 55, 0 })
	k:limb("LeafR", 1.25, 3.4, 0)
	k:move("sway,0,1,0,0.5,-0.2")
	k:box("S", { 1.3, 5, 0.24 }, { 1.75, 3.4, -0.6 }, { 0, -55, 0 })
	k:box("A", { 0.8, 1.6, 0.3 }, { 1.75, 4.4, -0.6 }, { 0, -55, 0 })
	k:box("A", { 0.8, 1.6, 0.3 }, { 1.75, 2.4, -0.6 }, { 0, -55, 0 })
	k:from(2, function()
		k:limb("Eye", 0, 7.6, 0)
		k:move("gaze;bob,0,1,0,1,0.08")
		k:eye(0.9, { 0, 7.6, 0 }, "D8B25A")
	end)
	k:from(3, function()
		k:limb("Hands", 0, 3, -0.4)
		k:move("bob,0,0,1,0.5,0.25")
		k:pair(function(s)
			k:hand("E:0C0814", { 1.15, 3.4 + s * 0.6, -0.4 }, { 20, 60, 0 }, 0.8)
		end)
	end)
	k:from(4, function()
		k:limb("Steps", 0, 3, 0)
		k:move("spin,0,1,0,0.4")
		for i = 0, 5 do
			local a = i * 1.047
			k:box("A", { 0.7, 0.24, 0.9 }, { math.cos(a) * 3.4, 1 + i * 0.9, math.sin(a) * 3.4 }, { 0, -math.deg(a), 0 })
		end
	end)
	return k
end

-- Before one, there was this.
local function Zero()
	local k = Kit.new("Zero", { P = "0D0A18", S = "2C2350", A = "FFB24A", G = "FFF3D0" })
	k:float(0.1)
	k:limb("Core", 0, 3.8, 0)
	k:move("beat,0,0,0,0.8,0.05")
	k:ball("E:020104", 2.9, { 0, 3.8, 0 })
	k:limb("DiscA", 0, 3.8, 0)
	k:move("spin,0.16,1,0,1.6")
	k:ring("G", 2.1, 0.24, 0.16, 12, { 0, 3.8, 0 }, { 82, 0, 0 })
	k:limb("DiscB", 0, 3.8, 0)
	k:move("spin,0.16,1,0,1")
	k:ring("A", 2.65, 0.5, 0.14, 12, { 0, 3.8, 0 }, { 82, 0, 0 })
	k:limb("Lens", 0, 3.8, 0)
	k:ring("G", 1.72, 0.18, 0.14, 12, { 0, 3.8, 0.1 }) -- light bent over the top
	k:limb("Head", 0, 3.8, -1)
	k:move("gaze;blink,0,0,1,0,0.5")
	k:pair(function()
		k:slit("G", 0.5, 0.16, { 0.42, 4, -1.36 }, -10)
	end)
	k:from(2, function()
		k:pair(function()
			k:limb("Arm", 1.4, 3, 0)
			k:chain("S", { { 1.3, 3, -0.2 }, { 2.3, 1.8, -0.4 }, { 1.7, 0.9, -1 } }, { 0.4, 0.3 })
			k:hand("S", { 1.6, 0.75, -1.2 }, { -20, 20, 0 }, 0.75)
		end)
	end)
	k:from(3, function()
		k:limb("Debris", 0, 3.8, 0)
		k:move("spin,0.16,1,0,0.6")
		for i = 0, 2 do
			local a = i * 2.094
			k:box("S", { 0.5, 0.4, 0.6 }, { math.cos(a) * 3.3, 3.8, math.sin(a) * 3.3 }, { i * 40, i * 60, 0 })
		end
	end)
	k:from(4, function()
		k:limb("Jet", 0, 3.8, 0)
		k:move("beat,0,0,0,6,0.04")
		k:blade("G", { 0, 5, 0 }, { 0, 8.4, 0 }, 0.55, 0.55)
		k:blade("G", { 0, 2.6, 0 }, { 0, 0, 0 }, 0.55, 0.55)
	end)
	return k
end

-- The first thing that was ever imagined. It is still imagining you.
local function FirstDream()
	local k = Kit.new("FirstDream", { P = "FFD9EC", S = "8FD8FF", A = "FFC24B", G = "FFFDF2" })
	k:float(0.08)
	k:limb("Head", 0, 4, -0.2)
	k:box("P", { 1.7, 2, 1.3 }, { 0, 4.1, -0.2 })
	k:box("P", { 1.2, 0.6, 1.1 }, { 0, 2.9, -0.2 })
	k:pair(function()
		k:slit("E:4B3A78", 0.55, 0.1, { 0.42, 4.1, -0.9 }, 10) -- asleep
		k:slit("E:4B3A78", 0.14, 0.2, { 0.66, 3.98, -0.9 })
	end)
	k:limb("Eye", 0, 4.7, -0.6)
	k:move("gaze;blink,0,0,1,0,1.2")
	k:eye(0.8, { 0, 4.75, -0.65 }, "FFC24B")
	for i = 0, 5 do -- three pairs of wings, folded around it like petals
		local s = if i % 2 == 0 then 1 else -1
		local tier = i // 2
		k:limb("Petal" .. i, s * 0.7, 3.6, 0.3)
		k:move(`sway,0,0,1,0.9,{0.1 * s},{tier}`)
		for j = 0, 1 do
			local a = math.rad(78 - tier * 46 - j * 16)
			local long = 3.3 - tier * 0.4
			k:blade(if (tier + j) % 2 == 0 then "P" else "S", { s * 0.7, 3.7, 0.3 + tier * 0.2 }, { s * (0.7 + math.cos(a) * long), 3.7 + math.sin(a) * long, 0.6 + tier * 0.3 }, 1, 0.2, { s * -math.sin(a), math.cos(a), 0 })
		end
	end
	k:limb("Halo", 0, 4.4, 0.9)
	k:move("spin,0,0,1,0.25")
	k:ring("A", 2, 0.2, 0.18, 10, { 0, 4.4, 1 })
	k:limb("Tail", 0, 2.4, 0)
	k:move("sway,0,0,1,0.8,0.1")
	k:chain("S", { { 0, 2.6, -0.1 }, { 0.3, 1.6, 0.1 }, { -0.1, 0.7, 0 }, { 0.2, 0.05, -0.2 } }, { 0.7, 0.5, 0.3 })
	k:from(2, function()
		k:limb("Worlds", 0, 4, 0)
		k:move("spin,0.15,1,0,0.6")
		k:ball("S", 0.8, { 3, 3.6, 0 })
		k:ball("A", 0.6, { -1.6, 4.4, 2.6 })
		k:ball("G", 0.5, { -1.6, 3, -2.6 })
	end)
	k:from(3, function()
		k:limb("Crown", 0, 5.6, 0)
		k:move("bob,0,1,0,1.1,0.12")
		k:rays("G", 0.7, 1.3, 0.4, 7, { 0, 5.4, 0 }, nil, 10, 160)
	end)
	k:from(4, function()
		k:limb("Rays", 0, 4.4, 1.2)
		k:move("spin,0,0,1,-0.15")
		k:rays("G", 2.4, 1.6, 0.34, 5, { 0, 4.4, 1.2 }, nil, 18)
	end)
	return k
end

return { Unmade, CometHeart, TitanHand, ForgottenGod, Paradox, Eclipse, CrownEngine, Nameless, LastDoor, Zero, FirstDream }
