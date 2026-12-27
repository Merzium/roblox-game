-- Sculpted props of the map (assets/meshes, docs/ART.md): each one is placed as a MeshProp with a light stand-in made of Parts
-- and invisible colliders. The client swaps the stand-in for the mesh; colliders never change.
local fs, serde, roblox = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local B = require("./brick")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local at, C, rgb = B.at, B.C, B.rgb
local P = { missing = {} }

local SLATE, SLATE2, LAMP = rgb(74, 68, 104), rgb(56, 50, 84), rgb(255, 196, 107)
local MOSS, MOSS2, WET, WET2, JADE = rgb(94, 140, 90), rgb(70, 116, 82), rgb(124, 132, 148), rgb(92, 102, 120), rgb(79, 224, 180)
local BASALT, BASALT2, EMBER, BONE = rgb(58, 42, 52), rgb(82, 56, 66), rgb(255, 106, 43), rgb(230, 211, 179)
local MARBLE, MARBLE2, NIGHT, GOLD, ICE = rgb(221, 228, 244), rgb(178, 186, 216), rgb(62, 78, 140), rgb(255, 217, 120), rgb(155, 232, 255)
local INK, MAGENTA = rgb(26, 18, 48), rgb(255, 92, 146)
local BARK, BARK2 = rgb(92, 68, 96), rgb(74, 52, 82)
local CORAL = { rgb(236, 96, 96), rgb(206, 66, 92), rgb(255, 144, 112) }
local G = { neon = true } -- glow

-- A leaning tree of three trunk blocks and `n` flat canopies.
local function tree(h, w, trunk, leaf, leaf2, glow, bend)
	return function(p)
		p("Trunk", 0, h * 0.2, 0, w, h * 0.42, w, trunk, { pat = "W" })
		p("Trunk", -bend * 0.5, h * 0.52, 0, w * 0.72, h * 0.36, w * 0.72, trunk, { pat = "W" }, 0, 0, math.deg(math.atan2(bend, h * 0.36)))
		for k, q in { { 0.14, 0.66, 0.56 }, { -0.04, 0.86, 0.46 } } do
			p("Leaves", -bend + q[1] * h, h * q[2], (k - 2) * h * 0.05, h * q[3], h * 0.15, h * q[3] * 0.84, if k == 2 then leaf2 else leaf, nil, 0, k * 40)
		end
		p("Strand", -bend + h * 0.2, h * 0.52, h * 0.1, 0.35, h * 0.14, 0.35, glow, G)
	end
end
local function column(h, w, top)
	return function(p)
		p("Foot", 0, w * 0.25, 0, w * 1.6, w * 0.5, w * 1.6, WET2)
		p("Shaft", 0, h * 0.5, 0, w, h - w, w, WET, { pat = "S" }, 0, 15)
		if top then p("Cap", 0, h - w * 0.25, 0, w * 1.5, w * 0.5, w * 1.5, WET2) else p("Break", 0.1 * w, h - w * 0.4, 0, w * 0.96, w * 0.8, w * 0.96, WET, { kind = "Wedge" }, 0, 15) end
		p("Rune", 0, h * 0.55, -w * 0.52, w * 0.3, h * 0.24, 0.3, JADE, G)
	end
end
local function rock(h, a, b, moss)
	return function(p)
		p("Slab", 0, h * 0.3, 0, h * 1.2, h * 0.6, h, a, { pat = "R" }, 0, 15)
		p("Slab", h * 0.1, h * 0.48, -h * 0.05, h * 0.85, h * 0.96, h * 0.72, b, { pat = "R" }, 0, 40)
		if moss then p("Moss", h * 0.1, h * 0.97, -h * 0.05, h * 0.6, h * 0.08, h * 0.5, moss, { pat = "S" }, 0, 40) end
	end
end
local function shards(h, c1, c2)
	return function(p)
		p("Base", 0, h * 0.06, 0, h * 0.6, h * 0.12, h * 0.5, NIGHT, { pat = "R" })
		p("Shaft", 0, h * 0.52, 0, h * 0.24, h * 0.94, h * 0.24, c1, { pat = "N" }, 0, 45)
		p("Shaft", -h * 0.18, h * 0.32, 0, h * 0.16, h * 0.6, h * 0.16, c2, { pat = "N" }, 0, 45, 18)
	end
end
local function lamp(h, post, foot, glow, roof)
	return function(p)
		p("Foot", 0, 0.7, 0, 2.6, 1.4, 2.6, foot, { pat = "W" })
		p("Post", 0, h * 0.4, 0, 0.9, h * 0.62, 0.9, post)
		p("Flame", 0, h * 0.78, 0, 1.6, h * 0.22, 1.6, glow, G)
		p("Hood", 0, h * 0.92, 0, 2.8, h * 0.08, 2.8, roof)
	end
end
local function pedestal(h, base, top, gems)
	return function(p)
		p("Base", 0, h * 0.2, 0, 7, h * 0.4, 7, base)
		p("Top", 0, h * 0.82, 0, 6, h * 0.36, 6, top, { pat = "S" })
		if gems then for k = 0, 3 do p("Gem", math.sin(k * math.pi / 2 + 0.785) * 3.9, h * 0.6, math.cos(k * math.pi / 2 + 0.785) * 3.9, 0.9, h * 0.7, 0.9, gems, G, 0, 45) end end
	end
end
-- Sizes of the world tree's trunk and crown by tier.
local function worldTree(tier, h)
	return function(p)
		local w = h * 0.12 + 0.4
		p("Trunk", 0, h * 0.18, 0, w * 1.3, h * 0.36, w * 1.3, BARK2, { pat = "W" }, 0, 45)
		p("Trunk", 0, h * 0.32, 0, w, h * 0.64, w, BARK, { pat = "W" })
		for k = 0, tier do
			local a = k / (tier + 1) * math.pi * 2 + 0.3
			p("Root", math.sin(a) * w * 0.8, w * 0.35, math.cos(a) * w * 0.8, w * 0.42, w * 1.4, w * 0.42, BARK2, { pat = "W" }, math.deg(math.cos(a) * 0.7), 0, math.deg(-math.sin(a) * 0.7))
			local r = h * 0.2
			p("Leaves", math.sin(a) * r, h * (0.6 + k % 2 * 0.1), math.cos(a) * r, h * 0.34, h * 0.14, h * 0.3, CORAL[k % 3 + 1], nil, 0, k * 25)
			p("Fruit", math.sin(a + 0.5) * r * 1.1, h * 0.48, math.cos(a + 0.5) * r * 1.1, 0.5 + tier * 0.25, 0.6 + tier * 0.3, 0.5 + tier * 0.25, if k % 2 == 0 then LAMP else C.cyan, G, 0, 45)
		end
		p("Leaves", 0, h * 0.8, 0, h * 0.44, h * 0.2, h * 0.4, CORAL[1], nil, 0, 15)
		p("Leaves", 0, h * 0.93, 0, h * 0.28, h * 0.14, h * 0.28, CORAL[3], nil, 0, 45)
	end
end

-- name = { height, fallback(p), colliders { sx, sy, sz, x, y, z, yaw?, pitch?, roll? } used until the mesh brings its own }
local LIB = {
	Pedestal1 = { 2, pedestal(2, C.stoneD, rgb(226, 214, 200)), { { 6, 2, 6, 0, 1, 0 } } },
	Pedestal2 = { 2, pedestal(2, C.stone, rgb(236, 226, 214)), { { 6, 2, 6, 0, 1, 0 } } },
	Pedestal3 = { 2.4, pedestal(2.4, C.goldD, rgb(120, 70, 190), C.purple), { { 6, 2.4, 6, 0, 1.2, 0 } } },
	TrialAltar = { 6, function(p)
		p("Foot", 0, 0.5, 0, 6, 1, 6, SLATE2)
		p("Step", 0, 1.2, 0, 4.6, 0.8, 4.6, SLATE, { pat = "S" })
		p("Stem", 0, 2.6, 0, 2, 2.4, 2, SLATE2, nil, 0, 45)
		p("Glass", 0, 4.6, 0, 1.8, 2.4, 1.8, GOLD, G, 0, 45)
		for s = -1, 1, 2 do p("Claw", s * 2, 4, 0, 0.8, 4, 1.2, SLATE, nil, 0, 0, s * 14) end
	end, { { 6, 1.6, 6, 0, 0.8, 0 }, { 3, 4.4, 3, 0, 3.6, 0 } } },
	-- the Threshold
	UmbralGate = { 26, function(p)
		for s = -1, 1, 2 do
			p("Foot", s * 8.8, 1.2, 0, 5, 2.4, 5.4, SLATE2)
			p("Pier", s * 8.8, 10, 0, 3.6, 16, 3.8, SLATE, { pat = "S" })
			p("Horn", s * 9.4, 21, 0, 2.4, 8, 2.6, SLATE2, nil, 0, 0, s * 16)
			p("Rune", s * 8.8, 10, -2, 1, 7, 0.4, LAMP, G)
		end
		p("Lintel", 0, 19, 0, 18, 3, 3.4, SLATE)
		p("Crown", 0, 21.6, 0, 9, 2.4, 3, SLATE2)
		p("Eye", 0, 20.6, -1.9, 3.2, 3.2, 0.6, LAMP, G, 0, 0, 45)
	end, { { 4.4, 26, 5, -8.8, 13, 0 }, { 4.4, 26, 5, 8.8, 13, 0 }, { 22, 3.4, 4, 0, 19.6, 0 } } },
	UmbralLantern = { 9, lamp(9, INK, SLATE2, LAMP, GOLD), { { 1.8, 9, 1.8, 0, 4.5, 0 } } },
	UmbralStatue = { 14, function(p)
		p("Plinth", 0, 0.7, 0, 7, 1.4, 6, SLATE2)
		p("Robe", 0, 4.2, 0.2, 5, 6, 4, SLATE, { pat = "S" })
		p("Shoulders", 0, 8, 0.2, 6, 2.4, 3.6, SLATE2)
		p("Hood", 0, 11, 0.2, 3.4, 4, 3.4, SLATE)
		p("HoodTip", 0, 13.2, 0.6, 1.8, 1.8, 1.8, SLATE2, nil, 0, 45)
		p("Void", 0, 10.8, -1.5, 2.3, 2.8, 0.4, INK)
		p("Slit", 0, 11, -1.76, 0.5, 1.8, 0.3, LAMP, G)
	end, { { 6.4, 9, 5.4, 0, 4.5, 0 }, { 3.6, 5, 3.6, 0, 11.4, 0 } } },
	UmbralTree = { 18, tree(18, 2.2, BARK2, CORAL[2], CORAL[1], LAMP, 1.4), { { 2.4, 8, 2.4, 0, 4, 0 } } },
	MarketStall = { 10, function(p)
		p("Counter", 0, 1.6, -1.6, 9, 3.2, 2, C.wood, { pat = "W" })
		for s = -1, 1, 2 do p("Post", s * 4.4, 4, 0, 0.8, 8, 5.6, C.woodD, { pat = "W" }) end
		p("Awning", 0, 8.4, -0.6, 10.6, 0.8, 7.4, rgb(120, 60, 150), { pat = "S" }, -12)
		p("Ridge", 0, 9.4, 1.4, 9.6, 1, 2.6, GOLD)
		for k = -1, 1 do p("Goods", k * 2.6, 3.7, -1.6, 1.4, 1.1, 1.2, ({ C.red, C.gold, C.cyan })[k + 2]) end
	end, { { 9.4, 3.2, 2.2, 0, 1.6, -1.6 }, { 0.9, 8, 5.4, -4.4, 4, 0 }, { 0.9, 8, 5.4, 4.4, 4, 0 }, { 10.4, 1.2, 7, 0, 8.8, -0.4 } } },
	-- the Whispering Ruins
	RuinTreeA = { 22, tree(22, 2.8, rgb(70, 58, 74), MOSS2, MOSS, JADE, 1), { { 2.8, 10, 2.8, 0, 5, 0 } } },
	RuinTreeB = { 16, tree(16, 2.2, rgb(84, 66, 80), MOSS, rgb(122, 164, 98), JADE, 3.4), { { 2.4, 7, 2.4, 0, 3.5, 0 } } },
	RuinHead = { 20, function(p)
		p("Head", 0, 8.6, 1, 16, 17, 13, WET, nil, 0, 0, 10)
		p("Brow", -1.4, 13, -5.8, 15, 3, 3, WET2, nil, 0, 0, 10)
		p("Nose", -0.6, 8.6, -6.6, 3, 6, 3, WET2, nil, 0, 0, 10)
		p("Mouth", 0.6, 2.6, -5.6, 8, 3, 1, INK, nil, 0, 0, 10)
		p("Crown", -2.6, 18, 1, 13, 2.6, 10, MOSS, { pat = "S" }, 0, 0, 10)
		for s = -1, 1, 2 do p("Eye", s * 4 - 1, 10.6 + s * 0.7, -5.9, 3, 1.4, 0.6, JADE, G, 0, 0, 10) end
	end, { { 16, 17, 13, 0, 8.6, 1, 0, 0, 10 } } },
	RuinArch = { 14, function(p)
		for s = -1, 1, 2 do
			p("Foot", s * 5.6, 0.8, 0, 3.8, 1.6, 3.8, WET2)
			p("Pier", s * 5.6, 5, 0, 2.6, 8, 2.6, WET, { pat = "S" })
			p("Rib", s * 3, 11, 0, 7.6, 2.2, 2.4, WET, nil, 0, 0, -s * 36)
		end
		p("Keystone", 0, 12.9, 0, 2.6, 2.4, 2.8, WET2)
		p("Rune", 0, 12.9, 0, 1.2, 1.2, 3.2, JADE, G, 0, 0, 45)
	end, { { 3, 10, 3, -5.6, 5, 0 }, { 3, 10, 3, 5.6, 5, 0 }, { 9, 2.6, 2.6, 0, 12.4, 0 } } },
	RuinPillar = { 12, column(12, 2.6, true), { { 3, 12, 3, 0, 6, 0 } } },
	RuinPillarBroken = { 6, column(6, 2.6, false), { { 3, 5.4, 3, 0, 2.7, 0 } } },
	RuinRock = { 5, rock(5, WET2, WET, MOSS), { { 5.6, 4.4, 4.6, 0, 2.2, 0 } } },
	RuinMushroom = { 6, function(p)
		p("Stem", 0, 2, 0, 1.6, 4, 1.6, rgb(206, 200, 224))
		p("Gills", 0, 4, 0, 4.4, 0.5, 4.4, JADE, G, 0, 22)
		p("Cap", 0, 4.9, 0, 6.4, 1.6, 5, rgb(92, 70, 160), { pat = "S" })
		p("Cap", 0, 5, 0, 5, 1.9, 6.4, rgb(104, 80, 176), { pat = "S" })
	end, { { 1.6, 4, 1.6, 0, 2, 0 }, { 5.6, 1.8, 5.6, 0, 5, 0 } } },
	RuinRoots = { 5, function(p)
		p("Root", -4, 1.8, 0, 6, 2, 2, BARK, { pat = "W" }, 0, 10, 34)
		p("Root", 1, 3.6, 0.4, 6, 2, 2, BARK2, { pat = "W" }, 0, -12, -4)
		p("Root", 5, 1.8, 0, 5.4, 1.8, 1.8, BARK, { pat = "W" }, 0, 16, -36)
	end, { { 13, 3.4, 2.4, 0, 1.7, 0 } } },
	-- the Ashen Abyss
	AbyssSkull = { 24, function(p)
		p("Cranium", 0, 17, 3, 18, 10, 17, BONE)
		p("Brow", 0, 17, -6.4, 17, 3.4, 3, rgb(204, 184, 154))
		p("Snout", 0, 13, -7.4, 9, 4, 5, BONE)
		p("Dark", 0, 7, 9, 13, 12, 1, INK)
		for s = -1, 1, 2 do
			p("Jaw", s * 7.6, 6, 1, 3, 12, 14, rgb(214, 194, 164))
			p("Tusk", s * 5.2, 9.4, -8.4, 1.6, 4.4, 1.6, BONE, nil, 12)
			p("Eye", s * 4.8, 15.4, -7.5, 3.4, 3, 1.4, EMBER, G, 0, 0, s * 14)
			p("Horn", s * 11, 20, 3, 8, 3.4, 3.4, BASALT2, nil, 0, 0, s * 24)
			p("Horn", s * 15, 24, 3, 2.6, 7, 2.6, BASALT, nil, 0, 0, -s * 14)
		end
	end, { { 3, 12, 14, -7.6, 6, 1 }, { 3, 12, 14, 7.6, 6, 1 }, { 18, 9, 17, 0, 16.5, 3 } } },
	AbyssRib = { 16, function(p)
		p("Rib", 0, 4.4, 0, 1.9, 9, 2, BONE, { pat = "S" }, 0, 0, 6)
		p("Rib", 1, 11, 0, 1.6, 6.4, 1.7, BONE, { pat = "S" }, 0, 0, -26)
		p("Rib", 4, 14.8, 0, 1.3, 5, 1.4, rgb(204, 184, 154), { pat = "S" }, 0, 0, -62)
	end, { { 2, 9, 2, 0, 4.5, 0 } } },
	AbyssSpire = { 20, function(p)
		p("Foot", 0, 2.6, 0, 7, 5.2, 6, BASALT2, { pat = "R" }, 0, 20)
		p("Spire", 0.6, 12, 0, 3.4, 15.6, 3.2, BASALT, { pat = "R" }, 0, 45, -6)
		p("Crack", 0, 7, -2.6, 0.7, 7, 0.6, EMBER, G, 0, 0, 8)
	end, { { 5, 12, 5, 0, 6, 0 } } },
	AbyssRock = { 6, rock(6, BASALT, BASALT2), { { 6.6, 5.4, 5.4, 0, 2.7, 0 } } },
	AbyssBrazier = { 7, function(p)
		p("Foot", 0, 0.5, 0, 3.6, 1, 3.6, BASALT)
		p("Leg", 0, 2.6, 0, 1.6, 3.4, 1.6, BASALT2, nil, 0, 45)
		p("Bowl", 0, 4.8, 0, 4.4, 1.4, 4.4, BASALT)
		p("Fire", 0, 6.2, 0, 2, 2, 2, EMBER, G, 0, 45)
	end, { { 3.6, 5.4, 3.6, 0, 2.7, 0 } } },
	AbyssTree = { 14, function(p)
		p("Trunk", 0, 3.4, 0, 2, 7, 2, BASALT, { pat = "W" }, 0, 0, 6)
		p("Branch", 1.8, 8.6, 0, 1.2, 6, 1.2, BASALT2, { pat = "W" }, 0, 0, -34)
		p("Branch", -2, 9.6, 0.4, 1.2, 7, 1.2, BASALT, { pat = "W" }, 0, 0, 30)
		p("Branch", 0.2, 10.6, -1, 0.9, 6, 0.9, BASALT2, { pat = "W" }, 20)
		p("Ember", 3.8, 11.4, 0, 1.4, 1.4, 1.4, EMBER, G, 0, 45)
	end, { { 2.2, 8, 2.2, 0, 4, 0 } } },
	AbyssChain = { 6, function(p)
		p("Link", 0, -1.6, 0, 2, 3.4, 0.8, BASALT)
		p("Link", 0, -4.4, 0, 0.8, 3.4, 2, BASALT2)
	end, {} },
	-- the Celestial Spires
	SpireOrrery = { 26, function(p, m, cf, k)
		p("Foot", 0, 1, 0, 12, 2, 12, MARBLE2)
		p("Foot", 0, 2.4, 0, 8, 1.6, 8, MARBLE, { pat = "S" }, 0, 45)
		p("Stem", 0, 5.6, 0, 2.4, 6, 2.4, NIGHT)
		p("Sun", 0, 15, 0, 5, 5, 5, GOLD, G, 0, 45, 45)
		for q = 0, 1 do
			local ring = B.model(m, "Halo")
			local c = cf * CFrame.new(0, 15 * k, 0)
			ring.PrimaryPart = B.ghost(ring, "Pivot", 0.4, 0.4, 0.4, c)
			local R, n = (8 + q * 2.6) * k, 8
			for a = 0, n - 1 do B.part(ring, "Arc", 2 * R * math.tan(math.pi / n) * 1.02, 0.9 * k, 1 * k, c * CFrame.Angles(math.rad(90 + 26 - q * 60), 0, 0) * CFrame.Angles(0, 0, math.rad(a * 45)) * CFrame.new(0, R, 0), if q == 0 then MARBLE else GOLD, { deco = true, pat = "S" }) end
			B.anim(ring, "Spin", 0.3 - q * 0.45, 1)
		end
	end, { { 12, 2, 12, 0, 1, 0 }, { 8, 1.2, 8, 0, 2.6, 0 }, { 2.4, 8, 2.4, 0, 7, 0 } } },
	SpireCrystalA = { 12, shards(12, ICE, rgb(196, 240, 255)), { { 3.4, 10, 3.4, 0, 5, 0 } } },
	SpireCrystalB = { 6, shards(6, rgb(124, 204, 250), ICE), { { 3, 4.4, 3, 0, 2.2, 0 } } },
	SpireArch = { 16, function(p)
		for s = -1, 1, 2 do
			p("Foot", s * 6, 1, 0, 4, 2, 4, MARBLE2)
			p("Pier", s * 6, 7, 0, 2.4, 11, 2.4, MARBLE, { pat = "S" })
			p("Rib", s * 3.2, 13.4, 0, 7.4, 1.8, 2.2, MARBLE, nil, 0, 0, -s * 24)
		end
		p("Star", 0, 14.8, 0, 2.2, 2.2, 2.6, GOLD, G, 0, 0, 45)
	end, { { 3, 13, 3, -6, 6.5, 0 }, { 3, 13, 3, 6, 6.5, 0 }, { 10, 2.4, 2.4, 0, 14, 0 } } },
	SpireAngel = { 15, function(p)
		p("Plinth", 0, 0.8, 0, 6, 1.6, 5.4, MARBLE2)
		p("Robe", 0, 5, 0, 3.8, 7, 3.2, MARBLE, { pat = "S" })
		p("Head", 0, 10, -0.2, 2.2, 2.6, 2.2, MARBLE)
		p("Mask", 0, 10, -1.4, 0.4, 1.8, 0.3, GOLD, G)
		for s = -1, 1, 2 do
			p("Wing", s * 3.4, 9.6, 1.4, 2, 8.4, 0.8, MARBLE2, nil, 0, 0, -s * 28)
			p("Wing", s * 5, 8.6, 1.5, 1.8, 6, 0.7, GOLD, nil, 0, 0, -s * 48)
		end
	end, { { 5.6, 1.6, 5.2, 0, 0.8, 0 }, { 4, 11, 3.6, 0, 6.5, 0 } } },
	SpireLamp = { 9, lamp(9, NIGHT, MARBLE2, GOLD, MARBLE), { { 1.8, 9, 1.8, 0, 4.5, 0 } } },
	SpireCloud = { 5, function(p)
		p("Puff", 0, 2, 0, 13, 3, 7, rgb(236, 236, 252), { pat = "S" })
		p("Puff", -1.6, 2.5, 0, 7, 4.6, 8, rgb(248, 246, 255), { pat = "S" })
		p("Puff", 3.6, 1.8, 0.4, 6, 3.4, 9, rgb(222, 224, 246), { pat = "S" })
	end, { { 12, 3.6, 7, 0, 2.2, 0 } } },
	SpireRock = { 6, rock(6, rgb(150, 146, 190), rgb(172, 168, 206), rgb(236, 232, 246)), { { 6.4, 5.4, 5.4, 0, 2.7, 0 } } },
	-- the Colosseum
	EclipseThrone = { 18, function(p)
		p("Base", 0, 1, 0, 14, 2, 11, INK)
		p("Seat", 0, 3.6, -0.6, 8, 3.4, 7, rgb(76, 66, 98))
		p("Back", 0, 9, 3.4, 8.4, 12, 2, INK)
		p("Sun", 0, 13, 2.2, 5, 5, 0.8, MAGENTA, G, 0, 0, 45)
		for s = -1, 1, 2 do
			p("Arm", s * 4.8, 4.6, -0.4, 2, 5, 7, rgb(92, 80, 112))
			p("Horn", s * 5.4, 14.6, 3.4, 2, 7, 2, rgb(110, 96, 128), nil, 0, 0, -s * 18)
		end
	end, { { 14, 2, 11, 0, 1, 0 }, { 10, 4, 8, 0, 3.4, 0 }, { 9, 14, 2.4, 0, 9, 3.4 } } },
}
for tier, h in { 7, 20, 32, 46, 62 } do
	local w = h * 0.12 + 0.4
	LIB["WorldTree" .. tier] = { h, worldTree(tier, h), { { w, h * 0.5, w, 0, h * 0.25, 0 } } }
end
P.library = LIB

local solids = {}
local function solid(name)
	if solids[name] == nil then
		local path = "assets/meshes/" .. name .. ".json"
		local data = fs.isFile(path) and serde.decode("json", fs.readFile(path))
		if not data then P.missing[name] = true end
		solids[name] = data and data.solid or false
	end
	return solids[name]
end

-- Puts one down with its base at cf, facing -Z, `k` times its size. o: light {color, range, brightness}, streaming, ghost (no colliders), name
function P.place(parent, name, cf, k, o)
	k, o = k or 1, o or {}
	local entry = assert(LIB[name], "unknown prop " .. name)
	local m = B.model(parent, o.name or name, "Model", o.streaming or "Atomic")
	m.PrimaryPart = B.ghost(m, "Root", 0.4, 0.4, 0.4, cf)
	m:SetAttribute("Mesh", name)
	m:SetAttribute("MeshScale", k)
	m:AddTag("MeshProp")
	local fallback = B.model(m, "Fallback")
	entry[2](function(part, x, y, z, sx, sy, sz, color, opts, pitch, yaw, roll)
		opts = opts or {}
		opts.deco = true
		return B.part(fallback, part, sx * k, sy * k, sz * k, cf * at(x * k, y * k, z * k, yaw, pitch, roll), color, opts)
	end, fallback, cf, k)
	local own = solid(name)
	if not o.ghost then
		if own then
			for _, s in own do
				if string.find(name, "Tree%u?$") and s.pos[2] - s.size[2] / 2 > 5 then continue end -- nobody bumps into a crown
				B.ghost(m, "Collider", s.size[1] * k, s.size[2] * k, s.size[3] * k,
					cf * CFrame.new(s.pos[1] * k, s.pos[2] * k, s.pos[3] * k) * CFrame.Angles(math.rad(s.rot[1]), math.rad(s.rot[2]), math.rad(s.rot[3])), { solid = true })
			end
		else
			for _, s in entry[3] do B.ghost(m, "Collider", s[1] * k, s[2] * k, s[3] * k, cf * at(s[4] * k, s[5] * k, s[6] * k, s[7], s[8], s[9]), { solid = true }) end
		end
	end
	if o.light then B.light(m.PrimaryPart, o.light[1], o.light[2] or 18, o.light[3] or 1.2) end
	return m
end
-- Same, on the ground at x, y, z turned by yaw degrees.
function P.put(parent, name, x, y, z, yaw, k, o) return P.place(parent, name, at(x, y, z, yaw), k, o) end
function P.height(name, k) return LIB[name][1] * (k or 1) end
-- Side (1 = +X, -1 = -X) to which a prop reaches further: which way a rib curves.
function P.leans(name)
	local path = "assets/meshes/" .. name .. ".json"
	if not fs.isFile(path) then return 1 end
	local box = serde.decode("json", fs.readFile(path)).box
	return if box[2][1] >= -box[1][1] then 1 else -1
end
-- Height of the highest collider of a placed prop on the vertical line at x, z (nil = nothing there).
function P.top(m, x, z)
	local best
	for _, c in m:GetChildren() do
		if c.Name == "Collider" then
			local o, d, h = c.CFrame:PointToObjectSpace(Vector3.new(x, 0, z)), c.CFrame:VectorToObjectSpace(Vector3.new(0, 1, 0)), c.Size / 2
			local t0, t1 = -1e9, 1e9
			for _, a in { "X", "Y", "Z" } do
				if math.abs(d[a]) < 1e-6 then
					if math.abs(o[a]) > h[a] then t0, t1 = 1, 0 end
				else
					local u, v = (-h[a] - o[a]) / d[a], (h[a] - o[a]) / d[a]
					t0, t1 = math.max(t0, math.min(u, v)), math.min(t1, math.max(u, v))
				end
			end
			if t0 < t1 and (not best or t1 > best) then best = t1 end
		end
	end
	return best
end

return P
