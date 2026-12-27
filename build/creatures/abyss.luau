-- Entities of the Ashen Abyss: fire, iron, judgement and one that fell.
local Kit = require("./kit")

-- A book that burns every night and rewrites itself every morning.
local function Emberscribe()
	local k = Kit.new("Emberscribe", { P = "5B1F2C", S = "F2DDB4", A = "D9A441", G = "FF7A2E" })
	k:float(0.1)
	k:pair(function()
		k:limb("Wing", 0, 2.6, 0.3)
		k:box("P", { 2.3, 3, 0.28 }, { 1.25, 2.9, 0.35 }, { 0, 24, 0 })
		k:box("S", { 2, 2.7, 0.3 }, { 1.12, 2.9, 0.1 }, { 0, 24, 0 })
		k:box("A", { 0.5, 0.5, 0.34 }, { 2.15, 4.2, 0.75 }, { 0, 24, 45 })
		k:box("A", { 0.5, 0.5, 0.34 }, { 2.15, 1.6, 0.75 }, { 0, 24, 45 })
		for i = 0, 2 do
			k:box("E:8B5A46", { 1.2 - i * 0.2, 0.14, 0.06 }, { 1.2, 2.2 - i * 0.35, -0.1 }, { 0, 24, 0 }) -- lines of text
		end
		k:slit("G", 0.62, 0.3, { 0.95, 3.5, -0.18 }, -18)
	end)
	k:limb("Body", 0, 2.6, 0.4)
	k:box("P", { 0.45, 3.1, 0.6 }, { 0, 2.9, 0.4 })
	k:limb("Flame", 0, 4.2, 0.3)
	k:move("sway,0,0,1,4,0.1;beat,0,0,0,7,0.08")
	for i = -1, 1 do
		k:blade("G", { i * 0.8, 4.2, 0.35 }, { i * 1.05, 5.4 + (1 - math.abs(i)) * 0.7, 0.45 }, 0.8, 0.3)
	end
	k:blade("A", { 0, 4.1, 0.2 }, { 0.1, 5.2, 0.25 }, 0.6, 0.3)
	k:limb("Tail", 0, 1.4, 0)
	k:box("G", { 0.3, 1.5, 0.12 }, { 0.12, 0.9, 0 }, { 0, 0, 6 })
	k:blade("G", { 0.15, 0.3, 0 }, { 0.2, 0, 0 }, 0.3, 0.12)
	k:from(2, function()
		k:pair(function()
			k:limb("Horn", 0, 4.4, 0.4)
			k:blade("P", { 1.6, 4.3, 0.6 }, { 2.5, 5.6, 0.6 }, 0.55, 0.4)
		end)
	end)
	k:from(3, function()
		k:limb("Pages", 0, 3, 0)
		k:move("spin,0.15,1,0,0.7")
		for i = 0, 3 do
			local a = i * 1.57
			k:box("S", { 0.8, 1, 0.07 }, { math.cos(a) * 2.9, 2 + i * 0.7, math.sin(a) * 2.9 }, { 10, 60 * i, 14 })
		end
	end)
	k:from(4, function() -- the quill writes your name
		k:limb("Quill", 1, 2, -1.2)
		k:move("bob,1,0,0,3,0.3;bob,0,1,0,7,0.08")
		k:blade("A", { 0.9, 2.1, -1.1 }, { 0.4, 1.2, -0.7 }, 0.2, 0.2)
		k:blade("P", { 0.9, 2.1, -1.1 }, { 1.7, 4.4, -1.7 }, 0.7, 0.1)
		k:blade("G", { 1, 2.3, -1.2 }, { 1.5, 3.6, -1.6 }, 0.3, 0.14)
	end)
	return k
end

-- The cage was built for something else. This is what the cage became.
local function Shackle()
	local k = Kit.new("Shackle", { P = "464357", S = "6A6780", A = "B0482E", G = "FF5A36" })
	k:float(0.05)
	k:limb("Body", 0, 2.6, 0)
	k:ring("P", 1.35, 0.34, 0.34, 6, { 0, 1.3, 0 }, { 90, 0, 0 })
	k:ring("P", 1.35, 0.34, 0.34, 6, { 0, 4.1, 0 }, { 90, 0, 0 })
	for i = 0, 5 do
		local a = i * 1.047 + 0.52
		k:box("S", { 0.22, 2.8, 0.22 }, { math.cos(a) * 1.35, 2.7, math.sin(a) * 1.35 }, { 0, -math.deg(a), 0 })
	end
	k:blade("P", { 0, 1.2, 0 }, { 0, 0, 0 }, 1.2, 1.2)
	k:limb("Heart", 0, 2.6, 0)
	k:move("beat,0,0,0,4.4,0.16;spin,0,1,0,0.8")
	k:box("G", { 1.15, 1.15, 1.15 }, { 0, 2.6, 0 }, { 45, 0, 45 })
	k:box("A", { 1.25, 0.4, 0.4 }, { 0, 2.6, 0 }, { 0, 40, 30 })
	k:limb("Head", 0, 4.4, 0)
	k:box("P", { 1.6, 0.5, 1.6 }, { 0, 4.45, 0 }, { 0, 45, 0 })
	k:box("S", { 0.9, 0.45, 0.9 }, { 0, 4.85, 0 }, { 0, 45, 0 })
	k:ring("S", 0.42, 0.2, 0.2, 6, { 0, 5.4, 0 })
	k:pair(function()
		k:limb("Arm", 1.4, 3.9, 0)
		for i = 0, 3 do
			k:box("S", { if i % 2 == 0 then 0.5 else 0.2, 0.55, if i % 2 == 0 then 0.2 else 0.5 }, { 1.75 + i * 0.12, 3.7 - i * 0.46, -0.2 - i * 0.12 }, { 14, 0, 14 })
		end
		k:box("A", { 0.75, 0.75, 0.4 }, { 2.25, 1.75, -0.7 }, { 0, 0, 45 })
	end)
	k:from(2, function()
		k:limb("Body", 0, 2.6, 0)
		k:rays("P", 1.5, 0.7, 0.35, 6, { 0, 1.3, 0 }, { 90, 0, 0 }, 30)
	end)
	k:from(3, function()
		k:limb("Hands", 0, 2.6, 0)
		k:move("sway,0,1,0,1.2,0.1")
		k:pair(function(s)
			k:hand("P:1D1723", { 1.05, 3, -0.75 * s }, { 90, 60, 0 }, 0.7) -- it is holding the bars, from inside
		end)
	end)
	k:from(4, function()
		k:limb("Halo", 0, 2.7, 0)
		k:move("spin,0.2,1,0.1,-0.8")
		k:ring("G", 2.6, 0.2, 0.2, 7, { 0, 2.7, 0 }, { 80, 0, 0 }, 0, 250)
	end)
	return k
end

-- A walking chapel that burns prayers for fuel.
local function FurnaceSaint()
	local k = Kit.new("FurnaceSaint", { P = "6E4A3A", S = "3B3440", A = "D8903A", G = "FFB03B" })
	k:limb("Legs", 0, 1.2, 0)
	k:pair(function()
		k:box("S", { 0.8, 1.2, 0.9 }, { 0.85, 0.85, 0.1 })
		k:box("A", { 1, 0.35, 1.4 }, { 0.85, 0.18, -0.1 })
	end)
	k:limb("Body", 0, 1.4, 0)
	k:box("P", { 2.8, 2.6, 2.1 }, { 0, 2.7, 0 })
	k:box("S", { 3, 0.4, 2.3 }, { 0, 1.5, 0 })
	k:box("A", { 3, 0.26, 2.3 }, { 0, 3.95, 0 })
	k:limb("Fire", 0, 2.6, -1)
	k:move("beat,0,0,0,6,0.08")
	k:box("E:1B0C0C", { 1.6, 1.5, 0.12 }, { 0, 2.6, -1.05 })
	k:blade("G", { -0.35, 1.95, -1.14 }, { -0.3, 3.1, -1.14 }, 0.6, 0.12)
	k:blade("G", { 0.35, 1.95, -1.14 }, { 0.2, 2.9, -1.14 }, 0.6, 0.12)
	k:pair(function()
		k:box("S", { 0.16, 1.5, 0.16 }, { 0.42, 2.6, -1.22 }) -- grate: also its teeth
	end)
	k:limb("Head", 0, 4.2, 0)
	k:box("P", { 1.5, 1.3, 1.3 }, { 0, 4.7, -0.1 })
	k:wedge("S", { 1.7, 0.9, 0.8 }, { 0, 5.8, -0.5 })
	k:wedge("S", { 1.7, 0.9, 0.8 }, { 0, 5.8, 0.3 }, { 0, 180, 0 })
	k:disc("G", 0.75, { 0, 4.8, -0.8 })
	k:box("S", { 0.2, 0.62, 0.1 }, { 0, 4.8, -0.88 }) -- the rose window is its eye
	k:limb("Extra", 0, 4, 0.9)
	k:pair(function() -- organ pipes
		k:cyl("A", 2.4, 0.42, { 0.35, 4.6, 1.1 }, { 0, 0, 90 })
		k:cyl("A", 1.9, 0.42, { 0.85, 4.3, 1.1 }, { 0, 0, 90 })
		k:cyl("A", 1.4, 0.42, { 1.3, 4, 1.1 }, { 0, 0, 90 })
		k:limb("Arm", 1.6, 3.4, 0)
		k:box("S", { 0.8, 0.8, 0.8 }, { 1.8, 3.4, 0 }, { 0, 0, 45 })
		k:chain("P", { { 1.9, 3.3, 0 }, { 2.3, 2.3, -0.2 }, { 2, 1.6, -1 } }, { 0.5, 0.42 })
		k:hand("A", { 1.95, 1.5, -1.2 }, { 0, 0, 0 }, 0.8)
	end)
	k:from(2, function()
		k:limb("Body", 0, 1.4, 0)
		k:pair(function()
			k:box("G", { 0.12, 1, 0.5 }, { 1.44, 2.8, 0.1 })
		end)
	end)
	k:from(3, function()
		k:limb("Smoke", 0, 6, 1)
		k:move("bob,0,1,0,1.5,0.25;spin,0,1,0,0.4")
		k:box("G", { 0.4, 0.4, 0.4 }, { 0.4, 6.3, 1.1 }, { 30, 30, 0 })
		k:box("S", { 0.55, 0.45, 0.55 }, { -0.3, 6.7, 1.2 }, { 0, 30, 20 })
	end)
	k:from(4, function()
		k:limb("Halo", 0, 5, 0.6)
		k:move("tick,0,0,1,1.4,0.2618")
		k:ring("A", 1.7, 0.4, 0.2, 12, { 0, 5, 0.75 }) -- a cog for a halo
		k:rays("A", 1.8, 0.4, 0.4, 6, { 0, 5, 0.75 })
	end)
	return k
end

-- One of them agreed to be cut in half so that the other could leave.
local function ObsidianTwins()
	local k = Kit.new("ObsidianTwins", { P = "2A2336", S = "443A58", A = "FF5436", G = "FFA63E" })
	local function half(limb: string, s: number)
		k:limb(limb, 0, 2, 0)
		k:move(`bob,{s},0,0,1,0.16;bob,0,1,0,1.4,0.1,{s}`)
		k:box("P", { 0.75, 2.2, 1.2 }, { s * 0.75, 2.7, 0 }, { 0, 0, s * -5 })
		k:box("S", { 0.7, 0.6, 1.4 }, { s * 1.15, 3.8, 0 }, { 0, 0, s * -18 })
		k:box("A", { 0.1, 2, 0.9 }, { s * 0.34, 2.7, 0 }, { 0, 0, s * -5 })
		k:box("P", { 0.62, 1.3, 1.2 }, { s * 0.55, 4.9, -0.05 }, { 0, 0, s * -8 })
		k:slit("G", 0.4, 0.16, { s * 0.55, 5, -0.7 }, s * -20)
		k:box("G", { 0.1, 1.1, 0.9 }, { s * 0.22, 4.85, -0.05 }, { 0, 0, s * -8 })
		k:blade("S", { s * 0.7, 5.4, 0 }, { s * 1.5, 6.6 + s * 0.3, 0.2 }, 0.55, 0.45)
		k:blade("P", { s * 0.7, 1.7, 0 }, { s * 0.95, 0, 0 }, 0.9, 0.8)
		k:chain("P", { { s * 1.35, 3.6, 0 }, { s * 1.95, 2.5, -0.2 }, { s * 1.8, 1.5, -0.9 } }, { 0.44, 0.36 })
		k:blade("G", { s * 1.8, 1.5, -0.9 }, { s * 1.6, 0.9, -2 }, 0.42, 0.2)
	end
	half("HalfA", 1)
	half("HalfB", -1)
	k:limb("Body", 0, 3, 0)
	k:chain("G", { { -0.6, 2.2, 0 }, { 0, 2, 0.1 }, { 0.6, 2.3, 0 } }, 0.16)
	k:chain("A", { { -0.6, 3.4, 0.2 }, { 0, 3.2, 0.1 }, { 0.6, 3.5, 0.2 } }, 0.16)
	k:from(2, function()
		k:limb("Extra", 0, 4, 0)
		k:chain("G", { { -0.4, 4.9, 0 }, { 0, 4.7, 0 }, { 0.4, 5, 0 } }, 0.14)
		k:chain("A", { { -0.6, 2.8, -0.3 }, { 0, 2.6, -0.3 }, { 0.6, 2.9, -0.3 } }, 0.14)
	end)
	k:from(3, function()
		k:limb("Shards", 0, 3, 0)
		k:move("spin,0,1,0,-0.8")
		for i = 0, 5 do
			local a = i * 1.047
			k:box("S", { 0.3, 0.75, 0.2 }, { math.cos(a) * 2.7, 2 + (i % 3) * 1, math.sin(a) * 2.7 }, { 20, i * 50, 30 })
		end
	end)
	k:from(4, function()
		k:limb("Halo", 0, 5.2, 0.8)
		k:move("spin,0,0,1,0.4")
		k:ring("A", 1.7, 0.24, 0.2, 5, { 0, 5, 0.9 }, nil, 20, 160)
		k:ring("P", 1.7, 0.24, 0.2, 5, { 0, 5, 0.9 }, nil, 200, 340)
	end)
	return k
end

-- Frame 0: a demon. Frame 1: missing. Frame 2: behind you.
local function GlitchDemon()
	local k = Kit.new("GlitchDemon", { P = "25243E", S = "3E3D66", A = "FF2E7E", G = "2EF2E4" })
	k:limb("Body", 0, 2.4, 0)
	k:pair(function()
		k:box("P", { 0.7, 1.6, 0.8 }, { 0.6, 0.8, 0.1 })
		k:box("S", { 0.85, 0.3, 1.1 }, { 0.62, 0.15, -0.05 })
	end)
	k:box("P", { 1.7, 0.9, 1.1 }, { 0, 1.95, 0 })
	k:limb("SliceA", 0, 2.9, 0)
	k:move("glitch,1,0,0,3.1,0.6")
	k:box("S", { 2.3, 0.62, 1.2 }, { 0.16, 2.72, 0 })
	k:box("A", { 0.5, 0.2, 1.24 }, { 1.05, 2.72, 0 })
	k:limb("SliceB", 0, 3.5, 0)
	k:move("glitch,1,0,0,2.3,-0.5,2")
	k:box("P", { 2.6, 0.7, 1.3 }, { -0.18, 3.4, 0 })
	k:box("G", { 0.4, 0.2, 1.34 }, { -1.1, 3.4, 0 })
	k:limb("Head", 0, 4.2, 0)
	k:move("gaze;glitch,1,0.4,0,1.7,0.35,4")
	k:box("P", { 1.6, 0.7, 1.3 }, { 0.1, 4.2, -0.1 })
	k:box("S", { 1.6, 0.55, 1.3 }, { -0.12, 4.84, -0.1 })
	k:box("G", { 0.62, 0.3, 0.12 }, { -0.42, 4.75, -0.78 })
	k:box("A", { 0.62, 0.3, 0.12 }, { 0.42, 4.45, -0.78 })
	for i = 0, 4 do
		k:box(if i % 2 == 0 then "E:F4F4FF" else "A", { 0.2, 0.2, 0.12 }, { -0.4 + i * 0.22, 4.05 + (i % 2) * 0.14, -0.78 })
	end
	k:pair(function(s)
		k:limb("Horn", 0, 4.9, 0)
		k:box("A", { 0.4, 0.4, 0.4 }, { 0.8, 5.25, 0 })
		k:box("A", { 0.4, 0.4, 0.4 }, { 1.15, 5.6, 0 })
		k:box("G", { 0.3, 0.3, 0.3 }, { 1.15 + s * 0.2, 6.05, 0 })
		k:limb("Arm", 1.4, 3.4, 0)
		k:box("P", { 0.6, 1, 0.6 }, { 1.75, 3, 0 })
		k:box(if s > 0 then "A" else "G", { 0.6, 0.35, 0.6 }, { 1.9, 2.3, -0.05 })
		k:box("S", { 0.6, 0.8, 0.6 }, { 1.8, 1.7, -0.1 })
	end)
	k:from(2, function()
		k:limb("Ghost", 0, 3, 0)
		k:move("glitch,1,0.2,0.3,1.3,1.1,1")
		k:glass(0.55, function()
			k:box("G", { 1.7, 1.3, 0.1 }, { 0.35, 4.5, 0.5 })
			k:box("A", { 2.4, 1.6, 0.1 }, { -0.4, 3, 0.55 })
		end)
	end)
	k:from(3, function()
		k:limb("Bits", 0, 3, 0)
		k:move("glitch,0,1,0,2.7,0.8;tick,0,1,0,2,0.7854")
		for i = 0, 6 do
			local a = i * 0.9
			k:box(if i % 3 == 0 then "A" elseif i % 3 == 1 then "G" else "S", { 0.34, 0.34, 0.34 }, { math.cos(a) * 2.5, 0.8 + i * 0.7, math.sin(a) * 2.2 })
		end
	end)
	k:from(4, function() -- the error message is wearing it
		k:limb("Halo", 0, 5, 1)
		k:move("glitch,1,1,0,1.9,0.4")
		k:box("G", { 4.4, 0.2, 0.14 }, { 0, 6.6, 1 })
		k:box("A", { 4.4, 0.2, 0.14 }, { 0, 2.6, 1 })
		k:box("G", { 0.2, 4.2, 0.14 }, { -2.2, 4.6, 1 })
		k:box("A", { 0.2, 2.6, 0.14 }, { 2.2, 5.3, 1 })
	end)
	return k
end

-- Everything you did is on one plate. It is still looking for the other.
local function PyreJudge()
	local k = Kit.new("PyreJudge", { P = "6B1626", S = "2C1A2A", A = "E0A93F", G = "FF8A2B" })
	k:float(0.03)
	k:limb("Body", 0, 2.4, 0)
	k:robe("P", { { 4, 2, 1.3 }, { 3.2, 1.7, 1.3 }, { 2.2, 2.1, 1.6 }, { 1.3, 2.7, 2 } }, 0.5)
	k:hem("G", 0.55, 2.6, 2, 0.55)
	for i = 0, 2 do
		k:box("G", { 0.9 + i * 0.25, 0.16, 0.12 }, { 0, 3 - i * 0.95, -0.72 - i * 0.2 }) -- the verdict, line by line
	end
	k:limb("Head", 0, 4.3, 0)
	k:box("S", { 1.2, 1.5, 1.2 }, { 0, 4.9, -0.1 })
	k:box("A", { 1.3, 0.3, 1.3 }, { 0, 5.2, -0.1 })
	k:blade("S", { 0, 4.3, -0.4 }, { 0, 3.5, -0.8 }, 0.8, 0.5)
	k:pair(function()
		k:slit("G", 0.4, 0.14, { 0.28, 4.75, -0.74 }, -14)
		k:chain("S", { { 0.5, 5.5, 0 }, { 1.4, 5.9, 0.1 }, { 1.7, 6.8, -0.1 } }, { 0.42, 0.3 })
		k:blade("S", { 1.7, 6.8, -0.1 }, { 1.3, 7.6, -0.5 }, 0.3, 0.26)
	end)
	k:limb("Beam", 0, 4, -0.9)
	k:move("sway,0,0,1,0.8,0.12")
	k:box("A", { 5.6, 0.26, 0.26 }, { 0, 4, -0.9 })
	k:box("A", { 0.55, 0.55, 0.4 }, { 0, 4, -0.9 }, { 0, 0, 45 })
	k:pair(function(s)
		k:limb("Arm", 2.6, 4, -0.9)
		k:move(`bob,0,1,0,0.8,{s * 0.31}`) -- the plates hang from the tilting beam
		k:chain("S", { { 2.6, 4, -0.9 }, { 2.1, 2.6, -0.9 } }, 0.1)
		k:chain("S", { { 2.6, 4, -0.9 }, { 3.1, 2.6, -0.9 } }, 0.1)
		k:box("A", { 1.5, 0.2, 1.5 }, { 2.6, 2.5, -0.9 })
		if s > 0 then
			k:blade("G", { 2.6, 2.6, -0.9 }, { 2.7, 3.7, -0.9 }, 0.8, 0.6)
		else
			k:box("S", { 0.6, 0.6, 0.6 }, { 2.6, 2.9, -0.9 }, { 0, 30, 0 })
		end
	end)
	k:from(2, function()
		k:limb("Body", 0, 2.4, 0)
		k:pair(function()
			k:box("S", { 0.9, 0.5, 1.5 }, { 1.2, 4.1, 0 }, { 0, 0, -16 })
			k:blade("A", { 1.4, 4.2, 0 }, { 2, 5, 0.1 }, 0.4, 0.4)
		end)
	end)
	k:from(3, function()
		k:limb("Halo", 0, 5, 0.8)
		k:move("sway,0,0,1,0.6,0.2")
		k:rays("G", 1.5, 1.1, 0.5, 7, { 0, 4.9, 0.9 }, nil, 10, 160)
	end)
	k:from(4, function()
		k:limb("Verdict", 0, 3, 0)
		k:move("spin,0,1,0,0.5")
		for i = 0, 3 do
			local a = i * 1.57
			k:blade("A", { math.cos(a) * 3.5, 3.4, math.sin(a) * 3.5 }, { math.cos(a) * 3.5, 1, math.sin(a) * 3.5 }, 0.5, 0.14) -- swords point down
		end
	end)
	return k
end

-- One wing remembers the sky. The other remembers the landing.
local function FallenSeraph()
	local k = Kit.new("FallenSeraph", { P = "E9E2F2", S = "8D7FA8", A = "3A2036", G = "FFA23C" })
	k:float(0.04)
	k:limb("Body", 0, 3, 0)
	k:box("P", { 1.4, 1.7, 0.9 }, { 0, 4, 0.1 }, { 10, 0, 0 })
	k:robe("P", { { 3.1, 1.2, 0.9 }, { 2.4, 1.6, 1.2 }, { 1.5, 2, 1.5 } }, 0.8)
	k:hem("A", 0.85, 2.1, 1.5, 0.85)
	k:box("G", { 0.14, 1.5, 0.1 }, { 0.2, 3.9, -0.42 }, { 10, 0, 14 })
	k:limb("Head", 0, 5, 0)
	k:box("P", { 1, 1.2, 1 }, { 0, 5.4, -0.25 }, { 18, 0, 0 })
	k:box("S", { 1.2, 0.8, 1.1 }, { 0, 5.85, 0 }, { 18, 0, 0 })
	k:slit("G", 0.7, 0.13, { 0, 5.4, -0.8 }, 0)
	k:blade("G", { 0.28, 5.3, -0.8 }, { 0.32, 4.5, -0.75 }, 0.16, 0.1) -- it cries embers
	-- left wing whole
	k:limb("WingL", -0.6, 4.4, 0.5)
	for i, f in { { 70, 3.4, 1 }, { 48, 3.9, 1.05 }, { 26, 3.7, 1 }, { 4, 3, 0.9 }, { -20, 2.2, 0.8 } } do
		local a = math.rad(f[1])
		k:blade(if i % 2 == 1 then "P" else "S", { -0.6, 4.4, 0.55 + i * 0.09 }, { -0.6 - math.cos(a) * f[2], 4.4 + math.sin(a) * f[2], 1 + i * 0.09 }, f[3], 0.16, { math.sin(a), math.cos(a), 0 })
	end
	-- right wing burnt to the bone
	k:limb("WingR", 0.6, 4.4, 0.5)
	k:chain("A", { { 0.6, 4.4, 0.6 }, { 1.7, 5.5, 0.8 }, { 3.1, 5.6, 1 } }, { 0.36, 0.26 })
	for i = 0, 3 do
		k:blade("A", { 1.1 + i * 0.65, 5 + math.min(i, 1) * 0.5, 0.85 }, { 1.3 + i * 0.85, 3.4 + i * 0.35, 1 }, 0.3, 0.12)
	end
	k:box("G", { 0.3, 0.3, 0.3 }, { 1.7, 5.5, 0.8 }, { 45, 0, 45 })
	k:pair(function()
		k:limb("Arm", 0.9, 4.5, 0)
		k:chain("P", { { 0.85, 4.5, 0 }, { 1.25, 3.4, -0.2 }, { 0.6, 2.7, -1 } }, { 0.42, 0.34 })
	end)
	k:limb("Sword", 0, 2.6, -1)
	k:box("A", { 0.3, 0.9, 0.3 }, { 0, 3, -1.15 })
	k:box("A", { 1.3, 0.26, 0.34 }, { 0, 2.5, -1.15 })
	k:blade("G", { 0, 2.4, -1.15 }, { 0, 0.1, -1.15 }, 0.5, 0.18)
	k:from(2, function()
		k:limb("Halo", 0, 6.6, 0)
		k:move("sway,0,0,1,0.9,0.1")
		k:ring("G", 0.95, 0.2, 0.2, 7, { 0.1, 6.7, 0 }, { 74, 0, 12 }, 30, 290) -- broken
	end)
	k:from(3, function()
		k:limb("Feathers", 0, 3, 0)
		k:move("spin,0,1,0,-0.4;bob,0,1,0,0.8,0.3")
		for i = 0, 3 do
			local a = i * 1.57 + 0.4
			k:blade(if i % 2 == 0 then "P" else "A", { math.cos(a) * 2.6, 1.6 + i * 0.8, math.sin(a) * 2.6 }, { math.cos(a) * 2.6 + 0.5, 1.2 + i * 0.8, math.sin(a) * 2.6 }, 0.34, 0.08)
		end
	end)
	k:from(4, function()
		k:pair(function()
			k:limb("LowWing", 0.5, 3, 0.6)
			k:move("sway,0,0,1,1.3,0.1")
			k:blade("S", { 0.5, 3, 0.9 }, { 2.9, 1.9, 1.6 }, 0.9, 0.14)
			k:blade("G", { 0.5, 2.8, 1 }, { 2.4, 1.1, 1.5 }, 0.5, 0.12)
		end)
	end)
	return k
end

-- The throne is alive. The crown floats where every king has sat.
local function CinderThrone()
	local k = Kit.new("CinderThrone", { P = "33222F", S = "5A2A34", A = "F0B347", G = "FF6A1F" })
	k:limb("Base", 0, 0, 0)
	k:box("P", { 4.2, 0.6, 3.4 }, { 0, 0.3, 0 })
	k:box("S", { 3.6, 0.5, 2.9 }, { 0, 0.8, 0 })
	k:box("P", { 3, 1.2, 2.2 }, { 0, 1.6, 0.2 })
	k:box("G", { 2.4, 0.14, 1.8 }, { 0, 2.26, 0.1 })
	k:limb("Body", 0, 2, 1)
	k:box("P", { 2.8, 3.6, 0.7 }, { 0, 3.9, 1.1 })
	k:box("G", { 1.7, 2.6, 0.1 }, { 0, 3.8, 0.72 })
	k:box("S", { 1.1, 2, 0.14 }, { 0, 3.7, 0.68 })
	for i = -2, 2 do
		k:blade(if i % 2 == 0 then "P" else "S", { i * 0.62, 5.5, 1.15 }, { i * 0.85, 7.6 - math.abs(i) * 0.55, 1.4 }, 0.62, 0.5)
	end
	k:pair(function()
		k:box("P", { 0.55, 1.1, 2 }, { 1.6, 2.7, 0.1 })
		k:box("A", { 0.7, 0.3, 2.2 }, { 1.6, 3.3, 0.05 })
		k:limb("Arm", 1.6, 3.4, -0.6)
		k:hand("G", { 1.6, 3.55, -0.7 }, { -8, 0, 0 }, 0.85) -- hands of fire on the rests
	end)
	k:limb("Head", 0, 5, 0)
	k:move("bob,0,1,0,1.1,0.16;gaze")
	k:ring("A", 0.72, 0.34, 0.3, 7, { 0, 5.3, 0 }, { 90, 0, 0 })
	k:rays("A", 0.1, 0.9, 0.34, 3, { 0, 5.4, -0.7 }, nil, 60, 60)
	k:pair(function()
		k:slit("G", 0.34, 0.2, { 0.32, 4.7, -0.4 }, -20)
		k:limb("Flame", 0, 3, 0)
		k:move("beat,0,0,0,5,0.1")
		k:blade("G", { 2, 0.8, -1.1 }, { 2.1, 2.2, -1.1 }, 0.6, 0.5)
	end)
	k:from(2, function()
		k:limb("Body", 0, 2, 1)
		k:pair(function()
			k:blade("A", { 1.4, 4.6, 1.1 }, { 2.9, 5.7, 1.3 }, 0.6, 0.3)
		end)
	end)
	k:from(3, function()
		k:limb("Halo", 0, 5.4, 1.6)
		k:move("spin,0,0,1,0.3")
		k:rays("G", 2.4, 1, 0.5, 9, { 0, 5, 1.7 })
	end)
	k:from(4, function() -- the previous kings
		k:limb("Kings", 0, 3, 0)
		k:move("spin,0,1,0,0.45")
		for i = 0, 2 do
			local a = i * 2.094
			local x, z = math.cos(a) * 3.6, math.sin(a) * 3.6
			k:box("S", { 0.8, 0.9, 0.7 }, { x, 3.4, z }, { 0, 90 - math.deg(a), 0 })
			k:box("A", { 0.95, 0.26, 0.85 }, { x, 3.9, z }, { 0, 90 - math.deg(a), 0 })
		end
	end)
	return k
end

return { Emberscribe, Shackle, FurnaceSaint, ObsidianTwins, GlitchDemon, PyreJudge, FallenSeraph, CinderThrone }
