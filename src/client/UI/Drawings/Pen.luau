--!strict
-- Shapes the drawings are made of, on the 24 x 24 grid of Icons (y grows down; anything outside is clipped by the card).
-- A drawing is a list of groups. Each group gets one ink line around it, or none with flat = true.
local rgb = Color3.fromRGB
local Pen = {}
export type Group = { [any]: any }

Pen.INK, Pen.W, Pen.SKIN, Pen.BLUSH = rgb(38, 22, 56), rgb(255, 255, 255), rgb(255, 218, 178), rgb(255, 142, 138)
Pen.GOLD, Pen.GOLD_DARK, Pen.GOLD_LIGHT = rgb(255, 204, 60), rgb(226, 146, 26), rgb(255, 238, 160)
Pen.STONE, Pen.STONE_DARK = rgb(214, 210, 236), rgb(150, 144, 190)
local INK, W = Pen.INK, Pen.W

function Pen.light(c: Color3, a: number): Color3
	return c:Lerp(W, a)
end
function Pen.dark(c: Color3, a: number): Color3
	return c:Lerp(INK, a)
end

function Pen.o(x: number, y: number, w: number, h: number, c: Color3, cut: any?): any
	return { "o", x, y, w, h, c, cut }
end
function Pen.r(x: number, y: number, w: number, h: number, radius: number, c: Color3, cut: any?): any
	return { "r", x, y, w, h, radius, c, cut }
end
function Pen.ring(x: number, y: number, w: number, h: number, thick: number, c: Color3, cut: any?): any
	return { "s", x, y, w, h, math.min(w, h) / 2, thick, c, cut }
end
function Pen.star(x: number, y: number, s: number, c: Color3): any
	return { "g", x - s * 0.17, y - s * 0.21, s * 1.34, s * 1.38, "★", c }
end
-- Right triangles, named after the corner that holds the right angle.
function Pen.tl(x: number, y: number, s: number, c: Color3): any return { "r", x, y, s, s, 0, c, { 45, 0, 0.5 } } end
function Pen.br(x: number, y: number, s: number, c: Color3): any return { "r", x, y, s, s, 0, c, { 45, 0.5, 1 } } end
function Pen.tr(x: number, y: number, s: number, c: Color3): any return { "r", x, y, s, s, 0, c, { 135, 0, 0.5 } } end
function Pen.bl(x: number, y: number, s: number, c: Color3): any return { "r", x, y, s, s, 0, c, { 135, 0.5, 1 } } end
-- Diagonal bars across a circle: up "/", down "\".
function Pen.up(x: number, y: number, s: number, half: number, c: Color3): any return { "o", x, y, s, s, c, { 45, 0.5 - half, 0.5 + half } } end
function Pen.down(x: number, y: number, s: number, half: number, c: Color3): any return { "o", x, y, s, s, c, { 135, 0.5 - half, 0.5 + half } } end
local o, r, up, down = Pen.o, Pen.r, Pen.up, Pen.down

function Pen.flat(shapes: { any }): Group
	local g: Group = shapes :: any
	g.flat = true
	return g
end

-- The same groups, moved and scaled.
function Pen.move(groups: { Group }, dx: number, dy: number, k: number): { Group }
	local out = {}
	for _, group in groups do
		local copy: Group = { flat = group.flat }
		for i, s in ipairs(group :: any) do
			local n = table.clone(s)
			n[2], n[3], n[4], n[5] = s[2] * k + dx, s[3] * k + dy, s[4] * k, s[5] * k
			if s[1] == "r" or s[1] == "s" then
				n[6] = s[6] * k
			end
			if s[1] == "s" then
				n[7] = s[7] * k
			end
			copy[i] = n
		end
		table.insert(out, copy)
	end
	return out
end

-- One list of groups out of many.
function Pen.join(...: { Group }): { Group }
	local out = {}
	for _, groups in { ... } do
		table.move(groups, 1, #groups, #out + 1, out)
	end
	return out
end

function Pen.leaf(x: number, y: number, s: number, c: Color3, flip: boolean?): { Group }
	local h, a, b = s / 2, if flip then 0 else s / 2, if flip then s / 2 else 0
	return {
		{ o(x, y, s, s, c), r(x + a, y, h, h, 0, c), r(x + b, y + h, h, h, 0, c) },
		Pen.flat({ (if flip then down else up)(x + s * 0.14, y + s * 0.14, s * 0.72, 0.07, Pen.light(c, 0.55)) }),
	}
end

function Pen.flame(x: number, y: number, d: number, c: Color3, core: Color3): { Group }
	local function drop(px: number, py: number, s: number, col: Color3): (any, any, any)
		return o(px, py + s * 0.31, s, s, col), Pen.br(px + s * 0.06, py, s * 0.445, col), Pen.bl(px + s * 0.5, py, s * 0.445, col)
	end
	return { { drop(x, y, d, c) }, Pen.flat({ drop(x + d * 0.22, y + d * 0.5, d * 0.56, core) }) }
end

function Pen.flower(cx: number, cy: number, s: number, c: Color3): { Group }
	local petals, p = {}, s * 0.46
	for i = 0, 4 do
		local a = i / 5 * math.pi * 2 - math.pi / 2
		petals[i + 1] = o(cx + math.cos(a) * s * 0.29 - p / 2, cy + math.sin(a) * s * 0.29 - p / 2, p, p, c)
	end
	return { petals, Pen.flat({ o(cx - s * 0.16, cy - s * 0.16, s * 0.32, s * 0.32, Pen.GOLD) }) }
end

-- Four-pointed twinkle.
function Pen.spark(cx: number, cy: number, s: number, c: Color3): Group
	local t = s * 0.22
	return Pen.flat({ r(cx - t / 2, cy - s / 2, t, s, t / 2, c), r(cx - s / 2, cy - t / 2, s, t, t / 2, c), o(cx - t, cy - t, t * 2, t * 2, c) })
end

function Pen.gem(x: number, y: number, s: number, c: Color3): { Group }
	local h = s / 2
	return {
		{ Pen.br(x, y, h, Pen.light(c, 0.5)), Pen.bl(x + h, y, h, c), Pen.tr(x, y + h, h, c), Pen.tl(x + h, y + h, h, Pen.dark(c, 0.25)) },
	}
end

function Pen.crown(x: number, y: number, s: number): { Group }
	local G, D, u = Pen.GOLD, Pen.GOLD_DARK, s / 10
	return {
		{
			r(x, y + 4.4 * u, 10 * u, 3.6 * u, 0.6 * u, G), Pen.tr(x, y + 0.8 * u, 3.8 * u, G), Pen.tl(x + 6.2 * u, y + 0.8 * u, 3.8 * u, G),
			Pen.br(x + 2 * u, y + 1.4 * u, 3.05 * u, G), Pen.bl(x + 5 * u, y + 1.4 * u, 3.05 * u, G), r(x, y + 1.6 * u, 1.4 * u, 5 * u, 0, G), r(x + 8.6 * u, y + 1.6 * u, 1.4 * u, 5 * u, 0, G),
			o(x - 0.5 * u, y, 2 * u, 2 * u, Pen.GOLD_LIGHT), o(x + 4 * u, y, 2 * u, 2 * u, Pen.GOLD_LIGHT), o(x + 8.5 * u, y, 2 * u, 2 * u, Pen.GOLD_LIGHT),
		},
		Pen.flat({ r(x, y + 6.8 * u, 10 * u, 1.2 * u, 0.6 * u, D), o(x + 4.2 * u, y + 4.6 * u, 1.7 * u, 1.7 * u, rgb(240, 78, 104)), o(x + 1.6 * u, y + 4.9 * u, 1.2 * u, 1.2 * u, rgb(92, 200, 255)), o(x + 7.2 * u, y + 4.9 * u, 1.2 * u, 1.2 * u, rgb(92, 200, 255)) }),
	}
end

-- A little explorer running to the right.
function Pen.runner(hair: Color3, shirt: Color3): { Group }
	local pants, shoe, S = rgb(70, 62, 128), W, Pen.SKIN
	return {
		{ r(10.6, 16.6, 5, 2.8, 1.4, pants) }, { r(9, 15.6, 2.5, 4.2, 1.2, shoe) },
		{ r(16.2, 16.6, 3, 4.6, 1.2, pants) }, { r(16, 19.8, 4.8, 2.3, 1.1, shoe) },
		{ r(9.6, 13, 4.4, 2.3, 1.1, S) },
		{ r(12, 11.6, 7.4, 6.8, 2.6, shirt), r(12, 15.8, 7.4, 2.6, 1.3, Pen.dark(shirt, 0.22)) },
		{ r(17.6, 13, 4.8, 2.3, 1.1, S) },
		{ o(9.8, 2.4, 11.4, 11.4, S), o(9.2, 1.6, 12.6, 12.6, hair, { 90, 0, 0.36 }), r(9.2, 5.4, 3, 5.6, 1.4, hair) },
		Pen.flat({
			o(11.6, 2.8, 5, 1.5, Pen.light(hair, 0.4)), o(14.4, 7.2, 1.7, 2.9, INK), o(18.2, 7.2, 1.7, 2.9, INK), o(14.9, 7.5, 0.8, 1, W), o(18.7, 7.5, 0.8, 1, W),
			o(12.8, 9.9, 1.9, 1.2, Pen.BLUSH), o(19.2, 9.9, 1.6, 1.2, Pen.BLUSH), o(16, 9.4, 2.4, 2.4, rgb(188, 52, 74), { 90, 0.5, 1 }),
		}),
	}
end

-- A round little entity in a 10 x 10 box.
function Pen.spirit(x: number, y: number, s: number, c: Color3): { Group }
	local shade = Pen.dark(c, 0.16)
	return Pen.move({
		{ Pen.bl(1, 0, 2.8, Pen.GOLD), Pen.br(6.2, 0, 2.8, Pen.GOLD) },
		{ o(0.9, 1.2, 8.2, 8.2, c), r(0.9, 5, 8.2, 4, 0.6, c), o(0.9, 7.6, 2.9, 2.4, c), o(3.55, 7.6, 2.9, 2.4, c), o(6.2, 7.6, 2.9, 2.4, c) },
		Pen.flat({
			r(7.8, 4.6, 1.3, 4.2, 0.6, shade), o(2.2, 2.2, 2.4, 1.1, Pen.light(c, 0.7)), o(2.5, 3.9, 1.7, 2.6, INK), o(5.7, 3.9, 1.7, 2.6, INK), o(2.9, 4.2, 0.8, 1, W), o(6.1, 4.2, 0.8, 1, W),
			o(1.5, 6.4, 1.5, 0.9, Pen.BLUSH), o(6.9, 6.4, 1.5, 0.9, Pen.BLUSH), o(4.2, 5.6, 1.5, 1.5, INK, { 90, 0.5, 1 }),
		}),
	}, x, y, s / 10)
end

function Pen.pedestal(): { Group }
	return {
		{ r(7.4, 19.6, 9.2, 4.4, 0.4, Pen.STONE_DARK) },
		{ r(5.6, 17.4, 12.8, 2.8, 0.9, Pen.STONE), r(5.6, 19.2, 12.8, 1, 0.5, Pen.STONE_DARK) },
		Pen.flat({ o(10.9, 20.8, 2.2, 2.2, Pen.GOLD), r(6.6, 17.9, 5, 0.6, 0.3, W) }),
		{ r(6, 22.6, 12, 3, 0.8, Pen.STONE) },
	}
end

-- Rolling ground from height y down.
function Pen.ground(y: number, c: Color3): { Group }
	return { { o(-24, y, 72, 72, c) }, Pen.flat({ o(-22, y + 0.9, 68, 68, Pen.dark(c, 0.14)) }) }
end

-- Floating island; things stand on it at height 16.
function Pen.island(ground: Color3, stone: Color3): { Group }
	return {
		{ r(3, 17.4, 18, 4, 1.8, stone), r(6, 20, 12, 3, 1.4, Pen.dark(stone, 0.18)), r(9.2, 22, 5.6, 3, 1.4, Pen.dark(stone, 0.3)) },
		{ r(-0.6, 15.6, 25.2, 4, 2, ground) }, Pen.flat({ r(0.6, 16.1, 22, 0.9, 0.45, Pen.light(ground, 0.4)), r(4, 18.4, 3, 1, 0.5, Pen.dark(ground, 0.2)), r(16, 18.4, 4, 1, 0.5, Pen.dark(ground, 0.2)) }),
	}
end

function Pen.cloud(x: number, y: number, s: number, c: Color3): Group
	return Pen.flat({ r(x, y + s * 0.24, s, s * 0.26, s * 0.13, c), o(x + s * 0.18, y + s * 0.06, s * 0.36, s * 0.36, c), o(x + s * 0.46, y + s * 0.12, s * 0.3, s * 0.3, c) })
end

return Pen
