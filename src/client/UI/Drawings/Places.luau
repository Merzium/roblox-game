--!strict
-- Sanctuary themes, drawn with the palette the server really paints, and decor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local Pen = require(script.Parent.Pen)
local rgb = Color3.fromRGB
local o, r, ring, flat, move, join, spark, light, dark = Pen.o, Pen.r, Pen.ring, Pen.flat, Pen.move, Pen.join, Pen.spark, Pen.light, Pen.dark
local W, INK, GOLD = Pen.W, Pen.INK, Pen.GOLD
local STONE, STONE2 = Pen.STONE, Pen.STONE_DARK
local D: { [string]: any } = {}

local function temple(p: any): { any }
	return {
		{ r(9, 8.4, 11, 8.4, 0.4, p.stone), r(17, 8.4, 3, 8.4, 0.4, dark(p.stone, 0.18)) },
		{ r(12.2, 10.4, 4.6, 6.4, 2.3, dark(p.roof, 0.45)) }, flat({ r(13, 11.4, 3, 5.4, 1.5, p.glow) }),
		{ Pen.br(8.4, 1.4, 6.15, p.roof), Pen.bl(14.5, 1.4, 6.15, dark(p.roof, 0.2)), r(7.6, 7.2, 13.8, 1.9, 0.7, light(p.roof, 0.2)) },
		{ o(13, 3.6, 3, 3, p.glow) },
	}
end
local function tree(p: any): { any }
	return {
		{ r(3.6, 11, 2.2, 6, 0.6, rgb(120, 76, 78)) },
		{ o(0, 4.4, 6.4, 6.4, p.leaf), o(3.4, 4.8, 6, 6, p.leaf), o(1.4, 1.6, 6.4, 6.4, p.leaf), r(1.2, 7.4, 7, 4.4, 2.2, p.leaf) },
		flat({ o(2.6, 2.6, 2.8, 1.6, light(p.leaf, 0.5)), o(1.2, 6, 1.8, 1.2, light(p.leaf, 0.35)), r(2, 10, 5.4, 1.2, 0.6, dark(p.leaf, 0.2)) }),
	}
end
local function island(p: any): { any }
	return {
		{ r(3, 17.4, 18, 4, 1.8, p.stone), r(6, 20, 12, 3, 1.4, dark(p.stone, 0.18)), r(9.2, 22, 5.6, 3, 1.4, dark(p.stone, 0.3)) },
		{ r(-0.6, 15.6, 25.2, 4, 2, p.ground) }, flat({ r(0.6, 16.1, 22, 0.9, 0.45, light(p.ground, 0.4)), r(4, 18.4, 3, 1, 0.5, dark(p.ground, 0.2)), r(16, 18.4, 4, 1, 0.5, dark(p.ground, 0.2)) }),
	}
end
local function theme(id: string, sky: { Color3 }, back: (any) -> { any }, front: (any) -> { any })
	local p = (Cosmetics.byId["theme_" .. id] :: any).palette
	D["theme_" .. id] = { sky = sky, parts = join(back(p), island(p), move(temple(p), 1.4, 0, 1), front(p)) }
end

theme("sakura", { rgb(255, 172, 204), rgb(255, 232, 226) }, function()
	return { flat({ o(14.4, 0, 9, 9, rgb(255, 250, 236)) }), Pen.cloud(-5, 9, 12, W), Pen.cloud(18, 10, 12, W) }
end, function(p)
	return join(tree(p), Pen.leaf(9, 1.4, 2.6, p.leaf), Pen.leaf(21.6, 5, 2.6, p.leaf, true), Pen.leaf(8.4, 13, 2.2, p.leaf, true), Pen.flower(20.6, 16, 3.4, W))
end)
theme("autumn", { rgb(255, 196, 108), rgb(255, 236, 184) }, function()
	return { flat({ o(15, -1, 9, 9, rgb(255, 244, 190)) }), Pen.cloud(-6, 10, 11, rgb(255, 248, 226)), Pen.cloud(18, 9, 11, rgb(255, 248, 226)) }
end, function(p)
	local PUMPKIN = rgb(255, 146, 44)
	return join(tree(p), Pen.leaf(9.2, 2, 2.8, rgb(226, 72, 50), true), Pen.leaf(21.4, 4, 2.8, p.leaf), {
		{ r(20.2, 12.4, 1, 1.6, 0.4, rgb(86, 142, 72)) }, { o(18, 13.4, 3.4, 3.4, PUMPKIN), o(20, 13.4, 3.4, 3.4, PUMPKIN), o(19, 13.2, 3.4, 3.8, light(PUMPKIN, 0.2)) }, flat({ o(19.4, 14.4, 0.7, 0.9, INK), o(21.2, 14.4, 0.7, 0.9, INK), r(19.7, 15.6, 1.9, 0.5, 0.25, INK) }),
	})
end)
theme("twilight", { rgb(42, 40, 112), rgb(150, 122, 224) }, function()
	return { { o(0.6, -0.6, 7, 7, rgb(255, 240, 190)) }, flat({ o(1.8, 1, 1.4, 1.4, rgb(236, 210, 150)), o(4.6, 3, 1, 1, rgb(236, 210, 150)) }), spark(10.4, 2, 2.6, W), spark(22.4, 3, 3, W), flat({ o(9, 6.6, 0.7, 0.7, W), o(21.6, 9, 0.7, 0.7, W), o(-1, 10, 0.7, 0.7, W) }), Pen.cloud(-6, 9, 11, rgb(112, 98, 196)), Pen.cloud(19, 10, 11, rgb(112, 98, 196)) }
end, function(p)
	return join(move(tree(p), 0, 4.2, 0.72), Pen.gem(20.4, 12.8, 3.4, p.glow))
end)
theme("infernal", { rgb(120, 26, 48), rgb(255, 132, 64) }, function(p)
	return { { Pen.br(-5, 5, 9.05, rgb(110, 44, 62)), Pen.bl(4, 5, 9.05, rgb(84, 32, 54)), r(-5, 14, 18, 5, 0, rgb(110, 44, 62)) }, flat({ Pen.br(1, 5, 3, p.glow), Pen.bl(4, 5, 3, p.leaf), r(2.4, 8, 1.4, 3.4, 0.7, p.glow), r(4.6, 8, 1.2, 2, 0.6, p.leaf) }), flat({ o(0, 1, 3, 3, rgb(150, 60, 70)), o(3, -1, 4, 4, rgb(150, 60, 70)), o(21, 3, 0.8, 0.8, p.glow), o(9.4, 3, 0.8, 0.8, p.glow), o(22.6, 8, 0.8, 0.8, p.glow) }) }
end, function(p)
	return join(Pen.flame(1.4, 10, 5, p.leaf, rgb(255, 224, 90)), Pen.flame(5.8, 12, 3.6, p.leaf, rgb(255, 224, 90)), Pen.flame(20.4, 11.4, 4, p.leaf, rgb(255, 224, 90)), { { r(5.4, 17, 2.2, 6, 1.1, p.glow) }, flat({ r(6, 17.4, 0.8, 4.4, 0.4, rgb(255, 236, 130)) }) })
end)
theme("celestial", { rgb(120, 178, 250), rgb(255, 238, 206) }, function(p)
	return { flat({ o(5.4, -4.4, 21, 21, rgb(255, 246, 206)) }), { ring(9.8, -1.6, 12, 4, 1, GOLD) }, Pen.cloud(-6, 7, 12, W), Pen.cloud(18, 8, 13, W) }
end, function(p)
	local function column(x: number): { any }
		return { { r(x, 7.6, 2.6, 8.4, 0.3, W), r(x + 1.7, 7.6, 0.9, 8.4, 0.3, STONE) }, { r(x - 0.8, 6.4, 4.2, 1.7, 0.5, GOLD) }, { r(x - 0.8, 14.8, 4.2, 1.7, 0.5, GOLD) } }
	end
	return join(column(1.6), column(5.6), { spark(3, 3, 3.4, W), spark(22.2, 13.6, 2.8, W), { o(-3, 20, 7, 7, W), o(1.4, 21, 6, 6, W), o(16, 21, 6, 6, W), o(20, 19.6, 7, 7, W) } })
end)

local function decor(id: string, sky: { Color3 }, ground: Color3, parts: { any })
	D["decor_" .. id] = { sky = sky, parts = join({ flat({ o(1, -1, 22, 22, sky[2]:Lerp(W, 0.35)) }) }, Pen.ground(20, ground), parts) }
end
local GRASS = rgb(98, 192, 116)

decor("lantern", { rgb(60, 66, 140), rgb(214, 142, 150) }, rgb(88, 124, 128), {
	{ ring(9.4, 0.8, 5.2, 5, 1, GOLD) }, { r(6, 4.4, 12, 3, 1.2, rgb(90, 58, 110)) },
	{ r(7, 7, 10, 11.4, 1.2, rgb(255, 226, 120)) }, flat({ o(8.6, 8.6, 6.8, 8, rgb(255, 250, 214)) }),
	{ o(9.7, 11.2, 4.6, 4.6, rgb(255, 146, 50)), Pen.br(10, 9, 2.05, rgb(255, 146, 50)), Pen.bl(12, 9, 2.05, rgb(255, 146, 50)) }, flat({ o(10.6, 12.4, 0.9, 1.4, INK), o(12.6, 12.4, 0.9, 1.4, INK) }),
	{ r(5, 17.8, 14, 3.4, 1.2, rgb(90, 58, 110)) }, flat({ r(6.2, 18.4, 7, 0.7, 0.35, rgb(158, 118, 180)) }), spark(3, 6, 3.4, W), spark(21, 10, 2.8, W),
})
local WATER = rgb(96, 206, 255)
decor("fountain", { rgb(128, 216, 255), rgb(226, 250, 250) }, GRASS, join({
	{ ring(4, 4.4, 8, 12, 1.5, WATER, { 90, 0, 0.6 }), ring(12, 4.4, 8, 12, 1.5, WATER, { 90, 0, 0.6 }), r(10.9, 1.6, 2.2, 10, 1.1, WATER) }, flat({ r(11.4, 2.4, 0.7, 6, 0.35, W) }),
	{ r(10, 10.6, 4, 7, 0.6, STONE2) }, { r(7, 9.4, 10, 2.6, 1.3, STONE) }, { r(1, 15.4, 22, 6.4, 2.4, STONE), r(1, 19.4, 22, 2.4, 1.2, STONE2) }, { r(3, 14.6, 18, 2.8, 1.4, WATER) }, flat({ r(5, 15.2, 5, 0.8, 0.4, W), r(14, 15.6, 3.4, 0.7, 0.35, W), o(4, 8.6, 1.4, 1.4, W), o(19, 7.6, 1.2, 1.2, W) }),
}, Pen.flower(1.4, 21.4, 4, rgb(255, 150, 196)), Pen.flower(22, 21.6, 3.6, rgb(255, 214, 96))))

local function mushroom(x: number, y: number, s: number, c: Color3, face: boolean?): { any }
	return move({
		{ r(3, 4.6, 4, 5.4, 1.6, rgb(255, 240, 216)) }, if face then flat({ o(3.6, 6.4, 0.9, 1.5, INK), o(5.5, 6.4, 0.9, 1.5, INK), o(4.6, 7.6, 0.9, 0.9, INK, { 90, 0.5, 1 }) }) else flat({}),
		{ o(0, 0, 10, 10, c, { 90, 0, 0.54 }), r(0, 4, 10, 1.6, 0.8, c) }, flat({ o(1.6, 2.2, 2, 2, W), o(5, 0.9, 2.2, 2.2, W), o(7.2, 3.2, 1.5, 1.5, W) }),
	}, x, y, s / 10)
end
decor("mushring", { rgb(170, 236, 200), rgb(250, 250, 204) }, GRASS, join(mushroom(1, 5, 7, rgb(255, 146, 60)), mushroom(16, 4.4, 7.4, rgb(168, 104, 240)), mushroom(5.4, 5, 13.6, rgb(240, 66, 78), true), mushroom(-1, 13.6, 7.4, rgb(168, 104, 240)), mushroom(17.4, 13.4, 7.4, rgb(255, 146, 60)), { spark(4.4, 3, 2.4, W), spark(20, 2.4, 2.4, W) }))

local function crystal(x: number, y: number, w: number, h: number, c: Color3): any
	local s = w / 2
	return { Pen.br(x, y, s, light(c, 0.55)), Pen.bl(x + s, y, s, c), r(x, y + s - 0.05, s, h - s, 0, light(c, 0.35)), r(x + s, y + s - 0.05, s, h - s, 0, dark(c, 0.12)) }
end
local VIOLET = rgb(176, 104, 255)
decor("crystal", { rgb(92, 56, 160), rgb(232, 158, 236) }, rgb(122, 84, 170), {
	crystal(1.6, 9.4, 5, 11, rgb(92, 206, 255)), crystal(17.4, 8.4, 5, 12, rgb(255, 122, 200)), crystal(8, 0.8, 8, 20, VIOLET), crystal(5, 13, 4, 8, rgb(255, 122, 200)), crystal(14.6, 12.6, 4, 8.4, rgb(92, 206, 255)),
	{ r(0.6, 19.4, 22.8, 3, 1.4, rgb(94, 60, 140)) }, spark(4, 5, 3.6, W), spark(20.6, 4, 3, W), spark(10.4, 7, 2.4, W),
})
local COAL = rgb(96, 70, 112)
decor("brazier", { rgb(110, 42, 90), rgb(255, 156, 92) }, rgb(140, 78, 92), join({ { r(10.4, 15, 3.2, 5, 0.4, dark(COAL, 0.2)) }, { r(6.6, 19, 10.8, 2.8, 1, COAL) } }, Pen.flame(3.4, 4.6, 7.4, rgb(255, 112, 44), rgb(255, 216, 84)), Pen.flame(13.2, 4.6, 7.4, rgb(255, 112, 44), rgb(255, 216, 84)), Pen.flame(6.2, -0.6, 11.6, rgb(255, 138, 48), rgb(255, 232, 110)), {
	flat({ o(9.6, 8.6, 1.4, 2.2, INK), o(13, 8.6, 1.4, 2.2, INK), o(11.2, 10, 1.6, 1.6, INK, { 90, 0.5, 1 }) }), { o(3.6, 5.4, 16.8, 11.4, COAL, { 90, 0.62, 1 }), r(2.6, 11.8, 18.8, 2.8, 1.2, GOLD) }, flat({ r(4, 12.4, 7, 0.7, 0.35, Pen.GOLD_LIGHT), o(2, 3, 0.9, 0.9, GOLD), o(21, 2, 0.9, 0.9, GOLD), o(19.4, 4.4, 0.7, 0.7, GOLD) }),
}))
local TEAL = rgb(92, 236, 236)
decor("obelisk", { rgb(34, 92, 124), rgb(150, 230, 214) }, rgb(70, 146, 136), join({
	{ Pen.br(8, 0, 4.05, light(STONE2, 0.3)), Pen.bl(12, 0, 4.05, STONE2), r(8, 4, 8, 15, 0, light(STONE2, 0.2)), r(12.6, 4, 3.4, 15, 0, STONE2) },
	flat({ o(9.6, 6, 4.8, 4.8, dark(TEAL, 0.45)), o(10.2, 6.6, 3.6, 3.6, TEAL), o(11.4, 7.2, 1.2, 2.4, INK), r(10, 12.2, 4, 0.9, 0.45, TEAL), r(10.8, 14, 2.4, 0.9, 0.45, TEAL), r(10, 15.8, 4, 0.9, 0.45, TEAL) }), { r(5, 18, 14, 3.4, 0.9, STONE) },
}, Pen.gem(1.6, 7, 4, TEAL), Pen.gem(18.6, 5, 4, TEAL), Pen.leaf(3, 17.4, 3.6, rgb(74, 184, 118), true), { spark(4, 3.4, 2.6, W), spark(20.4, 13, 2.6, W) }))

decor("portal", { rgb(62, 36, 120), rgb(198, 124, 226) }, rgb(104, 70, 158), {
	{ r(2.4, 0.4, 19.2, 24, 9.6, STONE2) }, flat({ r(3.4, 1.4, 17.2, 23, 8.6, STONE), r(2.4, 9, 2.6, 0.8, 0, STONE2), r(19, 9, 2.6, 0.8, 0, STONE2), r(2.4, 14, 2.6, 0.8, 0, STONE2), r(19, 14, 2.6, 0.8, 0, STONE2) }),
	{ r(5.6, 3.6, 12.8, 20, 6.4, rgb(130, 66, 232)) }, flat({ ring(7.6, 6, 8.8, 9.4, 1.2, rgb(228, 176, 255), { 45, 0, 0.62 }), ring(9.8, 8.4, 4.4, 5, 1, W, { 225, 0, 0.62 }), o(11.2, 10.2, 1.6, 1.6, W) }),
	{ r(3, 19.6, 18, 2.6, 0.8, STONE) }, { r(1.4, 21.4, 21.2, 3, 0.8, STONE2) }, { o(10, -1, 4, 4, GOLD) }, spark(1.4, 4, 3, W), spark(22.4, 6, 2.6, W),
})
decor("statue", { rgb(255, 178, 96), rgb(255, 240, 184) }, rgb(196, 146, 92), {
	{ ring(4.6, 1, 14.8, 14.8, 1.2, Pen.GOLD_LIGHT) }, { r(4.4, 9, 3.4, 8.6, 1.4, Pen.GOLD_DARK) }, { r(16.2, 9, 3.4, 8.6, 1.4, Pen.GOLD_DARK) }, { r(6.6, 9.6, 10.8, 9.4, 2, GOLD), r(6.6, 16.4, 10.8, 2.6, 1.2, Pen.GOLD_DARK) },
	{ Pen.bl(5.8, 0.4, 3.2, GOLD), Pen.br(15, 0.4, 3.2, GOLD), r(6.4, 2.6, 11.2, 8.4, 3, GOLD) }, flat({ r(8, 5.4, 8, 3.6, 1.6, INK), o(9.2, 6.1, 1.6, 2.2, rgb(110, 240, 255)), o(13.2, 6.1, 1.6, 2.2, rgb(110, 240, 255)), r(8, 3.4, 4.4, 0.8, 0.4, W), o(10.6, 11.8, 2.8, 2.8, rgb(110, 240, 255)), o(11.2, 12.2, 1, 1, W) }),
	{ r(3.6, 18.6, 16.8, 3.4, 1, STONE) }, spark(2.4, 4, 3.4, W), spark(21.8, 6, 3, W),
})
local function planet(x: number, y: number, s: number, c: Color3): { any }
	return { { o(x, y, s, s, c) }, flat({ o(x + s * 0.18, y + s * 0.16, s * 0.34, s * 0.26, light(c, 0.65)), o(x + s * 0.56, y + s * 0.56, s * 0.24, s * 0.24, dark(c, 0.2)) }) }
end
decor("windmill", { rgb(38, 40, 110), rgb(140, 116, 222) }, rgb(86, 82, 160), join({
	flat({ o(1.4, 2, 0.8, 0.8, W), o(21, 1.4, 0.8, 0.8, W), o(22.6, 14, 0.8, 0.8, W), o(0.6, 13, 0.8, 0.8, W) }), { r(10.8, 12, 2.4, 8, 0.6, Pen.GOLD_DARK) }, { r(6.4, 18.8, 11.2, 3, 1, GOLD) },
	{ ring(1.6, 5, 20.8, 7.6, 0.8, GOLD, { 90, 0, 0.5 }) }, { ring(6.4, 0.6, 11.2, 15.6, 0.8, Pen.GOLD_LIGHT) },
}, planet(7.6, 4.2, 8.8, rgb(255, 162, 70)), { { ring(1.6, 5, 20.8, 7.6, 0.8, GOLD, { 90, 0.6, 1 }) } }, planet(0, 7.4, 4.4, rgb(92, 206, 255)), planet(19.4, 5, 4.8, rgb(255, 122, 180)), planet(14.6, 13.2, 3.4, rgb(120, 230, 150))))

return D
