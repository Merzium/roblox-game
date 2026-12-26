--!strict
-- Layered particle recipes (data only; Fx/Emit.luau plays them). Every hit reads anticipation -> flash -> body -> residue.
--   tex, n = count, at = delay, life = {min,max}, size/alpha/squash = {time,value,...}, speed, spread, drag, lift (studs/s2)
--   color = tokens over life: main (caller's colour) | hot | dark | white | black | Color3
--   light = LightEmission, bright = Brightness, z = ZOffset, y = height, shell = sphere radius (inward = gathers), extra = first to drop
local RING = "VelocityPerpendicular"
local STREAK = "VelocityParallel"
local SMOKE = Color3.fromRGB(236, 232, 240)
local GOLD, AMBER = Color3.fromRGB(255, 220, 96), Color3.fromRGB(255, 160, 40)

local function flash(size: number, at: number): any
	return { tex = "star", n = 1, at = at, life = { 0.1, 0.12 }, size = { 0, size * 0.4, 0.3, size, 1, size * 1.1 }, alpha = { 0, 0, 0.5, 0.1, 1, 1 }, color = { "hot" }, light = 1, bright = 6, z = 3 }
end
local function gather(size: number, at: number, time: number): any
	return { tex = "glow", n = 1, at = at, life = { time }, size = { 0, size, 1, 0 }, alpha = { 0, 0.7, 0.4, 0.2, 1, 0.1 }, color = { "main" }, light = 1, bright = 2, z = 1, spin = { -500, -400 } }
end
local function ring(size: number, at: number, life: number, y: number?): any
	return { tex = "ring", n = 1, at = at, life = { life }, y = y, size = { 0, size * 0.12, 0.35, size * 0.8, 1, size }, alpha = { 0, 0, 0.4, 0.15, 1, 1 }, color = { "hot", "main" }, bright = 3, z = 0.5, orient = RING }
end
local function body(size: number, n: number, at: number): any
	return { tex = "burst", n = n, at = at, life = { 0.18, 0.3 }, size = { 0, size * 0.5, 0.25, size, 1, size * 1.15 }, alpha = { 0, 0, 0.35, 0.1, 1, 1 }, color = { "hot", "main", "dark" }, light = -0.5, bright = 4, z = 1, spin = { -60, 60 } }
end
local function backing(size: number, at: number): any
	return { tex = "glow", n = 1, at = at, life = { 0.35 }, size = { 0, size * 0.8, 1, size * 1.2 }, alpha = { 0, 0.55, 1, 1 }, color = { "dark" }, z = -1, extra = true }
end
local function streaks(n: number, speed: number, size: number, at: number, spread: number?): any
	return { tex = "glow", n = n, at = at, life = { 0.22, 0.4 }, speed = { speed * 0.5, speed }, spread = spread or 180, drag = 8, size = { 0, size, 1, 0 }, squash = { 0, 3, 1, 1 }, alpha = { 0, 0, 1, 0.2 }, color = { "hot", "main" }, bright = 5, z = 2, orient = STREAK, rot = { -90, -90 } }
end
local function motes(n: number, speed: number, size: number, at: number, life: number, lift: number): any
	return { tex = "star", n = n, at = at, life = { life * 0.6, life }, speed = { speed * 0.3, speed }, spread = 180, drag = 4, lift = lift, size = { 0, 0, 0.15, size, 0.7, size * 0.7, 1, 0 }, alpha = { 0, 0, 0.75, 0.1, 1, 1 }, color = { "hot", "main" }, light = 0.8, bright = 3, z = 1.5, spin = { -120, 120 } }
end
local function puffs(n: number, speed: number, size: number, at: number): any
	return { tex = "smoke", n = n, at = at, life = { 0.7, 1.1 }, speed = { speed * 0.6, speed }, spread = 180, drag = 7, lift = 1.5, size = { 0, size * 0.5, 0.3, size, 1, size * 1.2 }, alpha = { 0, 0.45, 0.4, 0.65, 1, 1 }, color = { "main", SMOKE }, lit = 0.7, z = -0.5, spin = { -30, 30 }, extra = true }
end

local Library: { [string]: { any } } = {
	-- growth: baby -> young -> adult
	stage = {
		gather(6, 0, 0.16), flash(8, 0.15), backing(8, 0.16), body(5, 2, 0.17), ring(11, 0.18, 0.4, 0.2),
		streaks(10, 40, 0.8, 0.18), puffs(4, 14, 3, 0.2), motes(14, 16, 0.9, 0.2, 1.1, 4),
	},
	-- 1 s of gathering energy (CreatureController swaps the body at 1 s); the hit is evolveBurst
	evolveCharge = {
		{ tex = "star", n = 46, life = { 0.55, 0.95 }, shell = 9, inward = true, speed = { 9, 12 }, size = { 0, 0, 0.3, 0.9, 1, 0.3 }, alpha = { 0, 1, 0.25, 0.1, 1, 0 }, color = { "main", "hot" }, light = 0.8, bright = 3, z = 1 },
		{ tex = "star", n = 22, at = 0.35, life = { 0.4, 0.6 }, shell = 7, inward = true, speed = { 12, 16 }, size = { 0, 0, 0.3, 0.7, 1, 0.2 }, alpha = { 0, 1, 0.25, 0, 1, 0 }, color = { "hot" }, light = 1, bright = 4, z = 1, extra = true },
		{ tex = "ring", n = 1, at = 0.05, life = { 0.5 }, y = 0.2, size = { 0, 15, 1, 1 }, alpha = { 0, 1, 0.3, 0.3, 1, 0 }, color = { "main" }, bright = 3, orient = RING },
		{ tex = "ring", n = 1, at = 0.42, life = { 0.34 }, y = 0.2, size = { 0, 13, 1, 1 }, alpha = { 0, 1, 0.3, 0.2, 1, 0 }, color = { "main", "hot" }, bright = 4, orient = RING },
		{ tex = "ring", n = 1, at = 0.74, life = { 0.26 }, y = 0.2, size = { 0, 11, 1, 0 }, alpha = { 0, 0.8, 0.3, 0.1, 1, 0 }, color = { "hot" }, bright = 5, orient = RING },
		{ tex = "glow", n = 1, life = { 1.02 }, y = 2.4, size = { 0, 1, 0.8, 7, 0.93, 9, 1, 0 }, alpha = { 0, 1, 0.5, 0.6, 1, 0.1 }, color = { "main", "hot" }, light = 1, bright = 1.5, z = 1 },
	},
	evolveBurst = {
		flash(20, 0), backing(20, 0.02), body(12, 3, 0.03), ring(26, 0.03, 0.45, 0.3), ring(17, 0.16, 0.5, 2.5),
		streaks(22, 95, 1.4, 0.04), puffs(7, 34, 6, 0.06), motes(34, 34, 1.3, 0.06, 1.8, -5),
		{ tex = "flame", n = 8, at = 0.04, life = { 0.4, 0.65 }, speed = { 10, 20 }, spread = 28, drag = 4, size = { 0, 2, 0.4, 5, 1, 1 }, alpha = { 0, 0.1, 0.5, 0.4, 1, 1 }, color = { "hot", "main", "dark" }, bright = 4, rot = { -12, 12 }, extra = true },
		{ tex = "star", n = 16, at = 0.6, life = { 1.2, 2.2 }, shell = 6, speed = { 0.2, 0.8 }, y = 4, lift = -1.2, size = { 0, 0, 0.2, 0.6, 1, 0 }, color = { "hot", "main" }, light = 1, bright = 2, extra = true },
	},
	mutation = {
		gather(9, 0, 0.45),
		{ tex = "star", n = 20, life = { 0.35, 0.45 }, shell = 6, inward = true, speed = { 11, 14 }, size = { 0, 0, 0.4, 0.8, 1, 0.2 }, color = { "main", "hot" }, light = 0.8, bright = 3 },
		flash(13, 0.45), backing(13, 0.46), body(8, 2, 0.47), ring(17, 0.48, 0.5, 0.3), streaks(14, 60, 1, 0.48), motes(24, 22, 1.1, 0.5, 1.6, 3),
	},
	-- rewards
	coin = { flash(4, 0), ring(5, 0.02, 0.25, 0.1), motes(8, 14, 0.7, 0.02, 0.6, -14) },
	coins = { flash(8, 0), ring(11, 0.02, 0.35, 0.1), streaks(8, 34, 0.7, 0.03, 70), motes(18, 26, 0.9, 0.03, 0.9, -20) },
	discover = { gather(7, 0, 0.2), flash(11, 0.2), ring(14, 0.22, 0.5), streaks(12, 50, 0.9, 0.22), motes(26, 24, 1.1, 0.24, 1.6, -4) },
	quest = { flash(7, 0), ring(9, 0.02, 0.4, -2.5), motes(16, 18, 0.8, 0.03, 1.1, 5) },
	kudos = { flash(5, 0), ring(7, 0.02, 0.35), motes(12, 12, 0.9, 0.02, 1.2, 6), puffs(3, 9, 2, 0.04) },
	-- world
	gather = { flash(4, 0), body(2.4, 1, 0.01), motes(7, 14, 0.6, 0.01, 0.6, -12), puffs(3, 10, 2, 0.02) },
	hit = { flash(7, 0), backing(6, 0.02), body(4.5, 2, 0.02), ring(8, 0.03, 0.3), streaks(9, 45, 0.7, 0.03), motes(10, 20, 0.7, 0.04, 0.8, -12), puffs(3, 14, 2.5, 0.05) },
	impact = { -- meteor landing
		flash(22, 0), backing(22, 0.02), body(13, 3, 0.03), ring(30, 0.04, 0.55, 0.4), streaks(18, 90, 1.3, 0.04, 75), puffs(9, 42, 8, 0.06), motes(22, 46, 1.1, 0.06, 1.3, -40),
		{ tex = "flame", n = 7, at = 0.04, life = { 0.4, 0.7 }, speed = { 14, 26 }, spread = 25, drag = 3, size = { 0, 3, 0.4, 7, 1, 1 }, alpha = { 0, 0.1, 0.5, 0.4, 1, 1 }, color = { "hot", "main", "dark" }, bright = 4, rot = { -12, 12 } },
	},
	travel = { gather(9, 0, 0.18), flash(9, 0.16), ring(12, 0.18, 0.35, -2.6), streaks(14, 60, 0.9, 0.18, 12), motes(12, 14, 0.8, 0.2, 0.9, 8) },
	unlock = {
		gather(14, 0, 0.5), flash(24, 0.5), backing(20, 0.52), body(12, 2, 0.53), ring(34, 0.54, 0.7, -2.4), ring(22, 0.72, 0.6, -2.4), streaks(24, 100, 1.4, 0.54, 22), motes(40, 40, 1.4, 0.56, 2.2, -8), puffs(6, 36, 6, 0.56),
	},
	rune = {
		{ tex = "star", n = 26, life = { 0.6, 0.9 }, shell = 7, inward = true, speed = { 8, 10 }, size = { 0, 0, 0.4, 0.8, 1, 0.2 }, color = { "main", "hot" }, light = 1, bright = 3 },
		flash(14, 0.7), ring(18, 0.72, 0.6), ring(12, 0.9, 0.6), streaks(12, 60, 1, 0.72, 15), motes(24, 20, 1, 0.74, 2, 5),
	},
	firework = { flash(16, 0), ring(14, 0.02, 0.35), streaks(26, 70, 1.3, 0.02), motes(40, 52, 1.6, 0.03, 1.7, -9), { tex = "star", n = 14, at = 0.75, life = { 0.4, 0.8 }, shell = 9, speed = { 0.5, 1 }, size = { 0, 0, 0.3, 1.3, 1, 0 }, color = { "white", "main" }, light = 1, bright = 5, extra = true } },
	-- stealing
	alarm = { flash(12, 0), ring(20, 0.02, 0.5, 0.2), ring(20, 0.35, 0.5, 0.2), ring(20, 0.7, 0.5, 0.2), streaks(12, 42, 0.9, 0.03, 60) },
	steal = { gather(6, 0, 0.12), flash(9, 0.12), body(5, 2, 0.13), ring(12, 0.14, 0.35, -2.4), puffs(6, 22, 3.5, 0.15), motes(16, 24, 0.9, 0.15, 1.1, -10) },
	recovered = { gather(6, 0, 0.12), flash(10, 0.12), ring(16, 0.14, 0.5, -2.4), ring(10, 0.26, 0.4, -2.4), streaks(14, 55, 0.9, 0.14, 40), motes(24, 28, 1, 0.15, 1.4, -8) },
	shieldUp = { ring(48, 0, 0.8, 0.6), motes(22, 34, 1.3, 0.05, 1.6, 4) },

	-- held (rate) effects: parent is a part or an attachment
	portal = {
		{ tex = "star", rate = 10, life = { 0.9, 1.5 }, speed = { 1, 2.5 }, spread = 60, size = { 0, 0, 0.3, 0.8, 1, 0 }, color = { "hot", "main" }, light = 1, bright = 2 },
		{ tex = "glow", rate = 3, life = { 1.2 }, speed = { 0.2 }, size = { 0, 3, 0.5, 5, 1, 3 }, alpha = { 0, 1, 0.5, 0.75, 1, 1 }, color = { "main" }, light = 1, z = -0.5, extra = true },
	},
	waterfall = {
		{ tex = "smoke", rate = 7, life = { 1, 1.7 }, speed = { 2, 5 }, spread = 50, drag = 1, lift = 1, size = { 0, 2, 1, 6 }, alpha = { 0, 0.75, 0.5, 0.8, 1, 1 }, color = { "hot", "white" }, lit = 0.6, spin = { -20, 20 } },
		{ tex = "star", rate = 5, life = { 0.5, 0.9 }, speed = { 4, 8 }, spread = 45, lift = -14, size = { 0, 0.5, 1, 0 }, color = { "white" }, light = 0.8, bright = 2, extra = true },
	},
	tree = {
		{ tex = "star", rate = 1.2, life = { 1.8, 3 }, speed = { 0.4, 1.2 }, spread = 180, lift = -0.6, size = { 0, 0, 0.25, 0.7, 1, 0 }, color = { "hot", "main" }, light = 1, bright = 2, spin = { -60, 60 } },
	},
	rush = { -- dust and speed streaks behind a carrier
		{ tex = "smoke", rate = 7, life = { 0.4, 0.7 }, speed = { 1, 3 }, spread = 60, lift = 2, size = { 0, 0.8, 1, 2.4 }, alpha = { 0, 0.5, 1, 1 }, color = { SMOKE }, lit = 1, y = -2.5 },
		{ tex = "star", rate = 9, life = { 0.4, 0.8 }, speed = { 1, 4 }, spread = 180, size = { 0, 0.6, 1, 0 }, color = { "hot", "main" }, light = 0.8, bright = 3 },
	},
	fuse = { -- falling meteor
		{ tex = "flame", rate = 26, life = { 0.3, 0.5 }, speed = { 1, 4 }, spread = 25, size = { 0, 4.5, 1, 0.5 }, alpha = { 0, 0.1, 1, 1 }, color = { "hot", "main", "dark" }, bright = 4, rot = { -20, 20 } },
		{ tex = "smoke", rate = 12, life = { 0.6, 1 }, speed = { 1, 3 }, spread = 60, size = { 0, 2, 1, 6 }, alpha = { 0, 0.5, 1, 1 }, color = { "main", SMOKE }, lit = 0.5, z = -1, extra = true },
	},
	wisp = {
		{ tex = "glow", rate = 5, life = { 0.8 }, size = { 0, 2.5, 0.5, 4, 1, 2.5 }, alpha = { 0, 1, 0.5, 0.6, 1, 1 }, color = { "main" }, light = 1, bright = 1.5, z = -0.5, locked = true },
		{ tex = "star", rate = 5, life = { 0.6, 1.1 }, speed = { 0.5, 2 }, spread = 180, size = { 0, 0.7, 1, 0 }, color = { "hot", "main" }, light = 1, bright = 3, extra = true },
	},
	mark = { -- landing warning
		{ tex = "ring", rate = 2.5, life = { 0.8 }, size = { 0, 13, 1, 2 }, alpha = { 0, 1, 0.3, 0.2, 1, 0 }, color = { "main", "hot" }, bright = 4, orient = RING },
	},
	-- cosmetics (Config/Cosmetics ids)
	aura_petal = { { tex = "burst", rate = 3, life = { 1.4, 2.2 }, speed = { 0.6, 1.6 }, spread = 180, lift = -0.8, size = { 0, 0, 0.2, 0.5, 1, 0.3 }, squash = { 0, -1, 0.5, 1, 1, -1 }, color = { "hot", "main" }, bright = 1.5, spin = { -160, 160 } } },
	aura_firefly = { { tex = "glow", rate = 4, life = { 1.2, 2 }, speed = { 0.6, 1.8 }, spread = 180, drag = 1, lift = 0.6, size = { 0, 0, 0.3, 0.55, 0.5, 0.2, 0.7, 0.55, 1, 0 }, alpha = { 0, 0, 1, 0.3 }, color = { "hot", "main" }, light = 1, bright = 4 } },
	aura_comet = {
		{ tex = "star", rate = 5, life = { 0.8, 1.3 }, speed = { 1.5, 3.5 }, spread = 30, size = { 0, 0.8, 1, 0 }, color = { "white", "main" }, light = 1, bright = 3, spin = { -90, 90 } },
		{ tex = "ring", rate = 0.6, life = { 1.4 }, size = { 0, 2, 1, 7 }, alpha = { 0, 1, 0.3, 0.5, 1, 1 }, color = { "main" }, bright = 2, orient = RING, extra = true },
	},
	trail_leaf = { { tex = "burst", rate = 6, life = { 0.7, 1.1 }, speed = { 0.5, 2 }, spread = 180, lift = -3, size = { 0, 0.6, 1, 0.1 }, squash = { 0, -1.2, 0.5, 1.2, 1, -1.2 }, color = { "hot", "main" }, bright = 1.2, spin = { -200, 200 } } },
	trail_star = { { tex = "star", rate = 9, life = { 0.6, 1 }, speed = { 0.2, 1 }, spread = 180, size = { 0, 1, 1, 0 }, color = { "hot", "main" }, light = 0.8, bright = 3, spin = { -120, 120 } } },
	trail_royal = {
		{ tex = "star", rate = 7, life = { 0.7, 1.2 }, speed = { 0.4, 1.4 }, spread = 180, size = { 0, 0.9, 1, 0 }, color = { GOLD, "main" }, light = 0.8, bright = 3, spin = { -120, 120 } },
		{ tex = "smoke", rate = 5, life = { 0.5, 0.9 }, speed = { 0.4, 1 }, spread = 180, size = { 0, 1, 1, 2.2 }, alpha = { 0, 0.6, 1, 1 }, color = { "main" }, light = 0.4, extra = true },
	},
	trail_phoenix = {
		{ tex = "burst", rate = 9, life = { 0.5, 0.9 }, speed = { 0.4, 1.6 }, spread = 180, lift = 3, size = { 0, 0.8, 1, 0.1 }, squash = { 0, 1.2, 1, 0.2 }, color = { "hot", "main" }, light = 1, bright = 3, spin = { -160, 160 } },
		{ tex = "glow", rate = 5, life = { 0.6, 1 }, speed = { 0.2, 1 }, spread = 180, lift = 2, size = { 0, 1.6, 1, 0 }, alpha = { 0, 0.5, 1, 1 }, color = { "main" }, light = 1, extra = true },
	},
	aura_nova = {
		{ tex = "star", rate = 4, life = { 1, 1.6 }, speed = { 1, 2.4 }, spread = 180, drag = 1, size = { 0, 0, 0.3, 0.9, 1, 0 }, color = { "white", "main" }, light = 1, bright = 4, spin = { -120, 120 } },
		{ tex = "ring", rate = 0.8, life = { 1.2 }, size = { 0, 1, 1, 8 }, alpha = { 0, 1, 0.3, 0.4, 1, 1 }, color = { "main" }, bright = 3, orient = RING, extra = true },
	},
	seed = { { tex = "star", rate = 4, life = { 0.7, 1.2 }, speed = { 0.4, 1.4 }, spread = 180, size = { 0, 0.8, 1, 0 }, color = { GOLD, AMBER }, light = 1, bright = 3 } },
}

return Library
