--!strict
-- Drawings of the adventure: powers, talents, tempers, chests, memories, trials. Same grid and ink as Icons/Shapes.
local Pen = require(script.Parent.Parent.Drawings.Pen)
local rgb = Color3.fromRGB
local o, r, ring, flat, light, dark, join, move, spark = Pen.o, Pen.r, Pen.ring, Pen.flat, Pen.light, Pen.dark, Pen.join, Pen.move, Pen.spark
local tl, tr, bl, br = Pen.tl, Pen.tr, Pen.bl, Pen.br
local W, INK, GOLD, GOLD3 = Pen.W, Pen.INK, Pen.GOLD, Pen.GOLD_LIGHT
local CREAM, GREY2 = rgb(255, 242, 218), rgb(150, 158, 200)
local RED, GREEN, GREEN2, BLUE, SKY = rgb(250, 84, 96), rgb(72, 218, 150), rgb(30, 152, 112), rgb(92, 190, 255), rgb(200, 238, 255)
local PURPLE, PURPLE2 = rgb(182, 110, 255), rgb(108, 64, 190)
local BROWN, BROWN2 = rgb(190, 118, 68), rgb(136, 80, 52)
local TINT = "tint" :: any

local I: { [string]: { any } } = {}

-- Powers
I.boot = {
	{ r(9.6, 1.4, 8.4, 14, 2.2, RED), r(9.6, 10.4, 13.2, 9, 4, RED) }, { r(8.8, 17.6, 14.4, 4.4, 1.9, W) },
	{ r(0.4, 4, 11.4, 3, 1.5, SKY), r(1.8, 7, 10, 3, 1.5, SKY), r(3.6, 10, 8.2, 3, 1.5, SKY) },
	flat({ r(9.6, 3.2, 8.4, 2.2, 0, GOLD), r(14.6, 11.8, 5, 1.6, 0.8, light(RED, 0.6)), r(10.4, 19.8, 11, 1.2, 0.6, GREY2) }),
}
I.jump = { { r(1, 16.4, 22, 6, 3, W), o(3.6, 13.6, 8, 8, W), o(11, 12.6, 9.4, 9.4, W) }, { br(4, 0.8, 8.05, GREEN), bl(12, 0.8, 8.05, GREEN), r(8.8, 8, 6.4, 8.6, 1, GREEN) }, flat({ r(4, 20, 15, 1.2, 0.6, GREY2), r(10.2, 5.4, 1.6, 7, 0.8, light(GREEN, 0.6)) }) }
I.sense = join({ { ring(0.8, 1.4, 22.4, 22.4, 2.4, BLUE, { 90, 0, 0.26 }) }, { ring(5, 6.2, 14, 14, 2.4, BLUE, { 90, 0, 0.26 }) } }, move({
	{ br(1, 5.7, 6.3, CREAM), tr(1, 11.95, 6.3, CREAM), bl(16.7, 5.7, 6.3, CREAM), tl(16.7, 11.95, 6.3, CREAM), o(3.4, 3.4, 17.2, 17.2, CREAM) },
	flat({ o(6.4, 6.4, 11.2, 11.2, INK), r(10.4, 7.6, 3.2, 8.8, 1.6, GOLD), o(7.8, 7.6, 2.4, 2.4, W) }),
}, 4, 8, 0.66))
I.feather = join(Pen.leaf(4, 0.8, 18.6, SKY), { flat({ r(6.6, 7, 6, 1.5, 0.75, BLUE), r(9.4, 12.6, 6, 1.5, 0.75, BLUE) }), { r(1, 16.6, 6, 2, 1, W) }, { r(3.4, 20.6, 8, 2, 1, W) } })
I.veil = {
	{ o(3, 0.8, 18, 18, PURPLE2), r(3, 9.6, 18, 9.4, 0, PURPLE2), o(3, 15.4, 6.4, 7, PURPLE2), o(8.8, 15.4, 6.4, 7, PURPLE2), o(14.6, 15.4, 6.4, 7, PURPLE2) },
	flat({ o(5.8, 3.8, 12.4, 13.2, INK), o(7.4, 8.6, 3.6, 4.6, GOLD), o(13, 8.6, 3.6, 4.6, GOLD), o(8.6, 9.6, 1.5, 1.8, W), o(14.2, 9.6, 1.5, 1.8, W), r(5, 2.6, 5, 1.5, 0.75, light(PURPLE, 0.4)) }),
}

-- Talents
I.clover = { { r(11, 12, 2.4, 11, 1.2, GREEN2) }, { o(2, 2, 10, 10, GREEN), o(12, 2, 10, 10, GREEN), o(2, 10.4, 10, 10, GREEN), o(12, 10.4, 10, 10, GREEN), r(8, 8, 8, 7, 2, GREEN) }, flat({ o(4.4, 3.8, 3.4, 2.2, light(GREEN, 0.65)), o(14.4, 3.8, 3.4, 2.2, light(GREEN, 0.65)), r(11.3, 5, 1.4, 12.6, 0.7, GREEN2), r(5.6, 10.5, 12.8, 1.4, 0.7, GREEN2) }) }
I.hourglass = { { r(5, 3, 14, 6, 2.6, SKY), tr(5.4, 7, 6.65, SKY), tl(12, 7, 6.65, SKY), br(5.4, 10.4, 6.65, SKY), bl(12, 10.4, 6.65, SKY), r(5, 15, 14, 6, 2.6, SKY) }, flat({ tr(7.6, 7.4, 4.45, GOLD), tl(12, 7.4, 4.45, GOLD), r(11.4, 11, 1.2, 6, 0.6, GOLD), r(6.8, 16.6, 10.4, 3, 1.4, GOLD) }), { r(3, 0.8, 18, 3.8, 1.5, BROWN) }, { r(3, 19.4, 18, 3.8, 1.5, BROWN) } }
I.lens = { { { "r", 11, 11, 12, 12, 3, BROWN2, { 135, 0.36, 0.64 } } }, { o(1, 1, 16.4, 16.4, GOLD) }, flat({ o(3.4, 3.4, 11.6, 11.6, SKY), o(5, 4.8, 4.6, 3.2, W), o(9.4, 9, 3.6, 3.6, BLUE) }) }
I.moon = { { o(1.6, 1.6, 20, 20, GOLD) }, flat({ o(8, 0.4, 16, 16, INK), o(4.4, 14.4, 3, 2, GOLD3) }), { Pen.star(11.6, 3, 8.6, W) } }

-- Tempers
I.hop = join({ flat({ o(0.8, 18.4, 3.4, 3.4, W), o(2.4, 12.4, 3, 3, W), o(6, 7.8, 2.6, 2.6, W) }) }, Pen.spirit(8, 2.4, 15.4, PURPLE), { flat({ r(10, 20.6, 11, 1.8, 0.9, dark(PURPLE2, 0.4)) }) })
I.seal = { { r(3.6, 1, 16.8, 21.6, 6, GREY2), r(2, 18.6, 20, 4, 1.6, GREY2) }, flat({ r(5.4, 2.6, 8, 1.6, 0.8, W), o(6.4, 6.2, 11.2, 11.2, INK), ring(8.6, 8.4, 6.8, 6.8, 1.6, TINT), r(11, 9.8, 2, 4, 1, TINT) }) }
I.shut = { { r(4.6, 14, 2.6, 6.6, 1.3, INK), r(10.7, 15.4, 2.6, 7.4, 1.3, INK), r(16.8, 14, 2.6, 6.6, 1.3, INK) }, { br(1, 5.7, 6.3, TINT), tr(1, 11.95, 6.3, TINT), bl(16.7, 5.7, 6.3, TINT), tl(16.7, 11.95, 6.3, TINT), o(3.4, 3.4, 17.2, 17.2, TINT) }, flat({ r(3.6, 12, 16.8, 2.4, 1.2, INK), r(7, 6.4, 6, 1.6, 0.8, W) }) }

-- Finds
I.gift = {
	{ ring(4.4, 1.6, 8, 7.4, 2.6, GOLD) }, { ring(11.6, 1.6, 8, 7.4, 2.6, GOLD) }, { r(2.8, 11, 18.4, 11.8, 2, RED) }, { r(1.4, 7.2, 21.2, 5.8, 1.7, light(RED, 0.14)) },
	flat({ r(9.8, 7.2, 4.4, 15.6, 0, GOLD), r(3, 8.4, 5, 1.4, 0.7, W), r(4.4, 14.4, 1.6, 6, 0.8, light(RED, 0.45)) }),
}
local function chest(wood: Color3, lid: Color3, trim: Color3, jewel: Color3): { any }
	return {
		{ r(2, 10, 20, 12.4, 2.2, wood) }, { r(2, 2.2, 20, 10, 4.6, lid) }, flat({ r(5.4, 3.6, 8, 1.5, 0.75, light(lid, 0.6)), r(3.4, 16.6, 17.2, 1.4, 0.7, dark(wood, 0.28)) }),
		{ r(4.4, 2.2, 3.2, 20.2, 0.8, trim) }, { r(16.4, 2.2, 3.2, 20.2, 0.8, trim) }, { r(1.2, 9.8, 21.6, 3.4, 1.2, trim) }, { o(8.6, 7.8, 6.8, 6.8, jewel) }, flat({ o(10.2, 9, 2.4, 1.8, W) }),
	}
end
I.chest_old = chest(BROWN, light(BROWN, 0.22), GREY2, GOLD)
I.chest_gilded = chest(rgb(196, 52, 84), RED, GOLD, BLUE)
I.chest_ancient = chest(rgb(48, 96, 128), rgb(70, 160, 168), GOLD3, PURPLE)
I.memory = {
	{ r(3.4, 1.4, 9, 13, 4.6, CREAM), r(8, 1.4, 5.4, 11, 0, CREAM), tr(4, 11.8, 9.4, CREAM), tl(13.2, 1.4, 5.4, CREAM), tl(13.2, 7, 4.2, CREAM) },
	flat({ o(5.4, 6.8, 5.6, 6, INK), o(6.6, 7.8, 2, 2.2, GOLD), o(5.6, 3.2, 4.4, 1.7, W), o(5, 13, 2.6, 1.5, Pen.BLUSH) }), { spark(18.6, 16.4, 9, GOLD)[1], spark(18.6, 16.4, 9, GOLD)[2], spark(18.6, 16.4, 9, GOLD)[3] },
}

-- Trials
I.ring = { flat({ o(4.4, 4.4, 15.2, 15.2, rgb(74, 60, 150)), ring(7.4, 7.4, 9.2, 9.2, 1.4, SKY, { 45, 0, 0.6 }) }), { ring(4, 4, 16, 16, 3.4, GOLD) }, flat({ ring(2.2, 2.2, 19.6, 19.6, 1.1, GOLD3, { 45, 0, 0.4 }) }), { Pen.star(7.2, 7.2, 9.6, W) } }
I.medal = { { { "r", 4.4, 0.6, 6.6, 11, 0.6, rgb(236, 62, 84) } }, { { "r", 13, 0.6, 6.6, 11, 0.6, rgb(64, 120, 226) } }, { o(3.2, 5.8, 17.6, 17.6, TINT) }, flat({ o(5.8, 8.4, 12.4, 12.4, rgb(255, 255, 255)), o(6.8, 9.4, 10.4, 10.4, TINT), Pen.star(8, 10.6, 8, W) }) }
I.flag = { { r(3, 1, 3, 22, 1.5, GREY2) }, { r(5.6, 2.4, 16.4, 11.4, 1.4, W) }, flat({ r(5.6, 2.4, 5.5, 3.8, 0, INK), r(16.6, 2.4, 5, 3.8, 0, INK), r(11.1, 6.2, 5.5, 3.8, 0, INK), r(5.6, 10, 5.5, 3.8, 0, INK), r(16.6, 10, 5, 3.8, 0, INK) }) }
I.points = { { Pen.star(-0.4, -0.4, 24.8, GREEN) }, { r(10.3, 8, 3.4, 9.4, 1.4, W), r(7.3, 11, 9.4, 3.4, 1.4, W) } }

return I
