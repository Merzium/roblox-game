--!strict
-- The five powers as little scenes of two or three layers: { sky, back, actor, front?, move } where `move` says how the actor lives.
local Pen = require(script.Parent.Pen)
local rgb = Color3.fromRGB
local o, r, ring, flat, light, join, move, spark = Pen.o, Pen.r, Pen.ring, Pen.flat, Pen.light, Pen.join, Pen.move, Pen.spark
local W, INK, GOLD = Pen.W, Pen.INK, Pen.GOLD
local HAIR, SHIRT = rgb(120, 72, 58), rgb(236, 78, 96)

export type Scene = { sky: { Color3 }, back: { any }, actor: { any }, front: { any }?, move: string }
local runner = move(Pen.runner(HAIR, SHIRT), -1.4, -1, 1)

return {
	dash = {
		sky = { rgb(255, 176, 96), rgb(255, 224, 150) },
		back = join(Pen.ground(20.6, rgb(222, 120, 84)), { flat({ r(-14, 3, 12, 1.4, 0.7, W), r(18, 6, 12, 1.4, 0.7, W), r(-6, 8, 7, 1.2, 0.6, W) }) }),
		actor = join({ { r(-9, 7.4, 17, 2.8, 1.4, light(SHIRT, 0.4)) }, { r(-12, 11, 20, 3.2, 1.6, SHIRT) }, { r(-8, 15, 15, 2.4, 1.2, GOLD) } }, runner, { spark(-4, 4, 4, W) }),
		move = "dash",
	},
	leap = {
		sky = { rgb(88, 170, 255), rgb(190, 236, 255) },
		back = join({ Pen.cloud(-10, 2, 12, W), Pen.cloud(20, 7, 12, W) }, Pen.ground(21.4, rgb(86, 196, 120))),
		actor = join({ { r(4, 21, 17, 4.4, 2.2, W), o(7, 19, 5.4, 5.4, W), o(12, 18.4, 6.4, 6.4, W) } }, move(Pen.runner(HAIR, SHIRT), -1.4, -3.4, 1)),
		move = "leap",
	},
	sense = {
		sky = { rgb(54, 46, 120), rgb(118, 92, 196) },
		back = join({ flat({ ring(-3, -3.4, 30, 30, 1.2, rgb(130, 220, 255)), ring(1.4, 1, 21.2, 21.2, 1.4, rgb(130, 220, 255)), ring(5.4, 5, 13.2, 13.2, 1.6, rgb(180, 240, 255)) }) }, Pen.ground(22, rgb(74, 62, 140))),
		actor = move({
			{ Pen.br(1, 5.7, 6.3, rgb(255, 242, 218)), Pen.tr(1, 11.95, 6.3, rgb(255, 242, 218)), Pen.bl(16.7, 5.7, 6.3, rgb(255, 242, 218)), Pen.tl(16.7, 11.95, 6.3, rgb(255, 242, 218)), o(3.4, 3.4, 17.2, 17.2, rgb(255, 242, 218)) },
			flat({ o(6.2, 6.2, 11.6, 11.6, INK), r(10.3, 7.2, 3.4, 9.6, 1.7, GOLD), o(7.6, 7.4, 2.8, 2.8, W) }),
		}, 3.6, 3, 0.7),
		front = { spark(-3, 5, 4, GOLD), spark(27, 15, 5, GOLD), spark(22, 1.6, 3, W) },
		move = "sense",
	},
	glide = {
		sky = { rgb(255, 156, 170), rgb(255, 226, 196) },
		back = join({ Pen.cloud(-11, 12, 13, W), Pen.cloud(20, 3, 13, W), Pen.cloud(18, 17, 15, W) }),
		actor = join({ { o(1.4, -3.4, 21, 21, rgb(92, 196, 240), { 90, 0, 0.42 }) }, flat({ o(7.6, -2.6, 8.6, 18, rgb(200, 238, 255), { 90, 0, 0.45 }) }), { r(3.2, 4.6, 1, 6, 0.5, W) }, { r(19.6, 4.6, 1, 6, 0.5, W) } }, move(Pen.runner(HAIR, SHIRT), 1, 5.6, 0.76)),
		move = "glide",
	},
	veil = {
		sky = { rgb(40, 28, 78), rgb(96, 60, 150) },
		back = join({ flat({ o(13, -4, 13, 13, rgb(255, 236, 170)), o(-6, 4, 1.4, 1.4, W), o(3, 0, 1, 1, W), o(27, 13, 1.4, 1.4, W) }) }, Pen.ground(21, rgb(62, 44, 112))),
		actor = {
			{ o(2, 0.6, 20, 20, rgb(120, 72, 210)), r(2, 10.6, 20, 9, 0, rgb(120, 72, 210)), o(2, 15.6, 7.2, 8, rgb(120, 72, 210)), o(8.4, 15.6, 7.2, 8, rgb(120, 72, 210)), o(14.8, 15.6, 7.2, 8, rgb(120, 72, 210)) },
			flat({ o(5, 4, 14, 14.6, INK), o(6.8, 9.4, 4, 5.2, GOLD), o(13.2, 9.4, 4, 5.2, GOLD), o(8.2, 10.4, 1.6, 2, W), o(14.6, 10.4, 1.6, 2, W), r(4.4, 2.8, 5.6, 1.6, 0.8, light(rgb(182, 110, 255), 0.4)) }),
		},
		move = "veil",
	},
} :: { [string]: Scene }
