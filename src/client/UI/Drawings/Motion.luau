--!strict
-- Trails, auras and arrivals.
local Pen = require(script.Parent.Pen)
local rgb = Color3.fromRGB
local o, r, up, down, ring, star, flat, move, join, spark, light, dark = Pen.o, Pen.r, Pen.up, Pen.down, Pen.ring, Pen.star, Pen.flat, Pen.move, Pen.join, Pen.spark, Pen.light, Pen.dark
local W, INK, GOLD = Pen.W, Pen.INK, Pen.GOLD
local D: { [string]: any } = {}

-- Ribbons of speed behind the runner.
local function ribbons(c: Color3): { any }
	return { { r(-8, 10.4, 19, 2.6, 1.3, light(c, 0.35)) }, { r(-10, 13.4, 20, 3, 1.5, c) }, { r(-8, 16.8, 16, 2.2, 1.1, dark(c, 0.18)) } }
end
local function trail(sky: { Color3 }, ground: Color3, behind: { any }, runner: { any }, front: any?): any
	return { sky = sky, parts = join(Pen.ground(20.6, ground), behind, runner, front or {}) }
end

local LEAF, LEAF2 = rgb(126, 222, 84), rgb(62, 176, 92)
D.trail_leaf = trail({ rgb(150, 232, 236), rgb(222, 250, 190) }, rgb(96, 196, 104), join(ribbons(LEAF), Pen.leaf(-1, 4, 5.6, LEAF2), Pen.leaf(5.6, 7, 4.2, LEAF, true), Pen.leaf(0.6, 11.4, 4.6, LEAF, true), Pen.leaf(4.6, 16, 4.4, LEAF2)), move(Pen.runner(rgb(140, 82, 54), rgb(74, 190, 116)), 1.4, 0, 1), Pen.leaf(18.4, 0, 3.6, LEAF))

D.trail_star = trail({ rgb(72, 66, 170), rgb(176, 122, 226) }, rgb(98, 82, 176), join(ribbons(GOLD), { flat({ o(3, 2.6, 0.9, 0.9, W), o(22, 1.6, 0.9, 0.9, W), o(-1.6, 7.4, 0.9, 0.9, W) }), { star(-2.2, 9, 7, GOLD) }, { star(3.8, 4.6, 5.4, Pen.GOLD_LIGHT) }, { star(4.2, 14, 5.2, GOLD) } }), move(Pen.runner(rgb(255, 214, 104), rgb(92, 140, 240)), 1.4, 0, 1), { { star(18.8, 13.8, 4.6, GOLD) } })

local ROYAL = rgb(186, 104, 255)
D.trail_royal = trail({ rgb(255, 176, 214), rgb(190, 142, 255) }, rgb(146, 98, 214), join(ribbons(ROYAL), Pen.gem(-1.6, 5.4, 5, rgb(92, 214, 255)), Pen.gem(3.6, 15.6, 4.4, rgb(255, 110, 170)), Pen.crown(3, 5.6, 5.4), { spark(1.4, 14.6, 3.2, W), spark(7, 3, 2.6, W) }), move(Pen.runner(rgb(96, 58, 60), rgb(222, 62, 108)), 4, 3, 0.86), Pen.crown(13.6, -0.6, 7.6))

local FIRE, CORE = rgb(255, 112, 44), rgb(255, 216, 84)
D.trail_phoenix = trail({ rgb(255, 214, 120), rgb(255, 146, 104) }, rgb(196, 78, 70), join(ribbons(FIRE), Pen.flame(-3, 7.6, 7.4, FIRE, CORE), Pen.flame(3, 4.6, 5.8, rgb(255, 146, 50), CORE), Pen.flame(3.6, 12.6, 6, FIRE, CORE)), join(Pen.flame(14.4, -0.4, 6, FIRE, CORE), move(Pen.runner(rgb(232, 66, 52), rgb(84, 74, 150)), 4, 3, 0.86)), { spark(2, 3.6, 2.6, W) })

-- Entity on its pedestal; `back` turns behind it and `front` passes before it.
local function aura(sky: { Color3 }, ground: Color3, c: Color3, back: { any }, front: { any }): any
	return { sky = sky, parts = join({ flat({ o(0.6, -1.4, 22.8, 22.8, sky[2]:Lerp(W, 0.35)) }) }, Pen.ground(20.6, ground), back, Pen.pedestal(), Pen.spirit(6.6, 7, 10.8, c), front) }
end

local PINK = rgb(255, 142, 192)
D.aura_petal = aura({ rgb(255, 184, 212), rgb(255, 226, 226) }, rgb(122, 200, 134), rgb(255, 246, 240), join(Pen.flower(3.4, 5.6, 7.4, PINK), Pen.flower(20.6, 4.6, 6.4, light(PINK, 0.35)), Pen.leaf(9.6, 0.6, 3.4, PINK)), join(Pen.flower(20.4, 14.6, 6, PINK), Pen.leaf(1.4, 11.6, 4, light(PINK, 0.3), true), Pen.leaf(4.4, 16.6, 3, PINK), { spark(16, 3, 2.4, W) }))

local function firefly(x: number, y: number, s: number): { any }
	return move({
		flat({ o(-2.6, -2.2, 11, 11, rgb(150, 160, 96)) }),
		{ o(0.4, -0.6, 3, 3.4, W) }, { o(3, -0.6, 3, 3.4, W) },
		{ r(0, 1.8, 6.4, 3.8, 1.9, rgb(255, 228, 92)), r(3.8, 1.8, 2.6, 3.8, 1.3, rgb(92, 66, 110)) },
		flat({ o(4.8, 2.8, 0.9, 1.3, W), o(0.8, 2.4, 2, 0.8, W) }),
	}, x, y, s)
end
D.aura_firefly = { sky = { rgb(36, 60, 110), rgb(74, 128, 122) }, parts = join({ flat({ o(3, 1.4, 0.7, 0.7, W), o(21, 9.6, 0.7, 0.7, W), o(12, 1, 0.7, 0.7, W), o(-1, 9, 0.7, 0.7, W) }) }, Pen.ground(20.6, rgb(54, 116, 98)), Pen.pedestal(), Pen.spirit(6.6, 7, 10.8, rgb(178, 236, 214)), firefly(0, 3.6, 0.92), firefly(17.6, 2.6, 0.78), firefly(18, 13.2, 0.88), firefly(-0.6, 14, 0.7)) }

local ICE = rgb(104, 196, 255)
-- `left` = the tail streams up to the left instead of the right.
local function comet(x: number, y: number, s: number, c: Color3, left: boolean?): { any }
	local function streak(at: number, py: number, size: number, col: Color3): any
		return { (if left then down else up)(if left then 6 - at - size else at, py, size, 0.05, col) }
	end
	return move({ streak(1.4, -7.4, 11, W), streak(-0.6, -5, 8.4, light(c, 0.45)), streak(4, -4.2, 8, light(c, 0.45)), { o(0, 0, 6, 6, c) }, flat({ o(1, 1, 3.4, 3.4, light(c, 0.6)), o(1.5, 1.6, 1.2, 1.2, W) }) }, x, y, s)
end
D.aura_comet = aura({ rgb(40, 48, 128), rgb(94, 122, 218) }, rgb(84, 92, 176), rgb(214, 238, 255), join({ flat({ ring(2.2, 2.6, 19.6, 19.6, 0.6, light(ICE, 0.5)) }) }, comet(17.6, 5, 0.95, ICE), comet(1, 3.4, 0.8, rgb(255, 214, 96), true)), join(comet(0, 14.4, 0.95, rgb(255, 150, 214), true), { spark(20.4, 16, 3.2, W), spark(12, 1.6, 2.6, W) }))

local NOVA = rgb(92, 246, 226)
D.aura_nova = aura({ rgb(20, 96, 128), rgb(66, 196, 190) }, rgb(38, 128, 134), rgb(232, 255, 250), {
	{ Pen.br(1, 0, 11, NOVA), Pen.bl(12, 0, 11, NOVA), Pen.tr(1, 11, 11, NOVA), Pen.tl(12, 11, 11, NOVA), r(4.2, 3.2, 15.6, 15.6, 0, NOVA) },
	flat({ Pen.br(4, 3, 8, light(NOVA, 0.6)), Pen.bl(12, 3, 8, light(NOVA, 0.6)), Pen.tr(4, 11, 8, light(NOVA, 0.6)), Pen.tl(12, 11, 8, light(NOVA, 0.6)), r(6.3, 5.3, 11.4, 11.4, 0, light(NOVA, 0.6)) }),
}, { spark(2.6, 7, 3.6, W), spark(21.6, 8, 3, W), spark(5, 16.4, 2.4, W) })

-- How an entity takes shape on its pedestal.
local function arrival(sky: { Color3 }, ground: Color3, parts: { any }): any
	return { sky = sky, parts = join(Pen.ground(20.6, ground), parts) }
end
local function beam(c: Color3): { any }
	return { flat({ r(3.4, -12, 17.2, 31, 1, light(c, 0.25)), r(6.4, -12, 11.2, 31, 1, light(c, 0.55)), r(9.4, -12, 5.2, 31, 1, light(c, 0.85)) }) }
end

local BUD = rgb(255, 128, 178)
D.arrival_bloom = arrival({ rgb(122, 222, 190), rgb(220, 250, 206) }, rgb(88, 188, 116), join(beam(rgb(146, 240, 176)), Pen.pedestal(), Pen.leaf(0.8, 12.6, 5.4, LEAF2, true), Pen.leaf(17.8, 12.6, 5.4, LEAF2), {
	{ o(2.6, 5.6, 8, 11, BUD), o(13.4, 5.6, 8, 11, BUD) },
}, Pen.spirit(6.8, 2.4, 10.4, rgb(255, 250, 226)), {
	{ o(4.6, 10, 7, 8.2, light(BUD, 0.25)), o(12.4, 10, 7, 8.2, light(BUD, 0.25)) }, { o(8.6, 11, 6.8, 7.4, light(BUD, 0.5)) },
	spark(2.4, 3.4, 3, W), spark(21, 2.8, 2.6, W),
}))

D.arrival_comet = arrival({ rgb(46, 52, 140), rgb(122, 128, 232) }, rgb(88, 92, 184), join({
	flat({ o(3, 2.4, 0.9, 0.9, W), o(6.6, 6, 0.7, 0.7, W), o(1.4, 9.4, 0.7, 0.7, W), o(22.4, 14, 0.8, 0.8, W) }),
	{ up(8, -13.4, 27, 0.16, ICE) }, flat({ up(9.4, -11.6, 24, 0.1, light(ICE, 0.45)), up(10.4, -10, 22, 0.045, W) }),
}, Pen.pedestal(), {
	{ o(5, 5, 13, 13, ICE) }, flat({ o(6.2, 6.2, 10.6, 10.6, light(ICE, 0.5)) }),
}, Pen.spirit(7.2, 6.8, 8.6, rgb(240, 250, 255)), { { star(0.6, 13.4, 4.4, GOLD) }, { star(18.8, 13.6, 3.8, GOLD) } }))

local CLOUD, BOLT = rgb(232, 234, 255), rgb(255, 226, 84)
D.arrival_storm = arrival({ rgb(70, 76, 128), rgb(150, 158, 208) }, rgb(92, 100, 150), join(Pen.pedestal(), {
	{ Pen.br(7.2, 6.6, 7, BOLT), Pen.tl(9.2, 11.8, 7.2, BOLT) }, flat({ Pen.br(10, 9.2, 3.6, W) }),
	{ Pen.br(1, 8.6, 3.4, BOLT), Pen.tl(2, 11.2, 3.6, BOLT) }, { Pen.br(18, 8.6, 3.4, BOLT), Pen.tl(19, 11.2, 3.6, BOLT) },
	{ r(0, 4.4, 24, 6, 3, CLOUD), o(2.6, 0.4, 8.6, 8.6, CLOUD), o(9.2, -1.8, 10, 10, CLOUD) },
	flat({
		r(1.4, 8.6, 21.2, 1.5, 0.7, dark(CLOUD, 0.2)), o(7.8, 4, 1.9, 2.9, INK), o(13.8, 4, 1.9, 2.9, INK), o(8.3, 4.3, 0.8, 1, W), o(14.3, 4.3, 0.8, 1, W), o(5.6, 6.6, 1.9, 1.1, Pen.BLUSH), o(16, 6.6, 1.9, 1.1, Pen.BLUSH),
		o(10.6, 5.6, 2.2, 2.2, INK, { 90, 0.5, 1 }), r(-1.4, 15, 0.7, 3, 0.35, ICE), r(5.6, 13.4, 0.7, 3, 0.35, ICE), r(17.6, 14.4, 0.7, 2.8, 0.35, ICE), r(23.4, 13, 0.7, 3, 0.35, ICE),
	}),
}))

local RIFT = rgb(180, 104, 255)
D.arrival_rift = arrival({ rgb(74, 36, 130), rgb(206, 118, 214) }, rgb(108, 62, 158), join(Pen.pedestal(), {
	{ r(3, -2.6, 18, 21.4, 9, RIFT) }, flat({ r(4.6, -0.8, 14.8, 18, 7.4, light(RIFT, 0.5)) }), flat({ r(5.8, 0.6, 12.4, 15.4, 6.2, rgb(42, 18, 84)), ring(8, 3, 8, 10.6, 0.7, RIFT, { 60, 0, 0.6 }) }),
}, Pen.spirit(7.2, 5.4, 9.6, rgb(210, 178, 255)), {
	{ r(4, 14, 16, 3.6, 1.6, light(RIFT, 0.3)) }, { o(6.4, 12.6, 3, 3, rgb(210, 178, 255)) }, { o(14.6, 12.6, 3, 3, rgb(210, 178, 255)) },
}, Pen.gem(0, 3, 3.6, rgb(255, 128, 222)), Pen.gem(20.6, 8, 3.4, rgb(120, 220, 255)), { spark(21.6, 2.8, 3, W), spark(1.6, 11, 2.6, W) }))

D.arrival_crown = arrival({ rgb(255, 170, 88), rgb(255, 232, 160) }, rgb(222, 144, 74), join(beam(rgb(255, 214, 96)), Pen.pedestal(), Pen.spirit(6.8, 7.8, 10, rgb(255, 250, 236)), Pen.crown(6.4, -0.2, 11.2), { spark(2.6, 5, 3.8, W), spark(21.4, 5.6, 3.8, W), spark(3.6, 14, 2.6, W), spark(20.6, 14, 2.6, W) }))

return D
