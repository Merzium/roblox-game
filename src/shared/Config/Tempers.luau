--!strict
-- How an entity behaves on the map. Calm ones are picked up at once; the others have to be won first, each in its own way:
--   restless  flees to another spot when somebody comes near; after its last hop it is tired
--   sealed    held by seal stones around it: touch them all before the first one lights again
--   watching  opens its eye now and then: whoever moves near it while it looks makes it vanish. Reach it unseen
-- Winning one makes it `won` by that player for HOLD seconds, and it comes home already awake (LEVEL).
export type Temper = { id: string }

local Tempers = {
	list = { "restless", "sealed", "watching" },
	byOrigin = { void = "restless", nightmare = "restless", ancient = "sealed", machine = "sealed", celestial = "watching", infernal = "watching" } :: { [string]: string },
	-- share of the entities of each rarity order that are not calm. Never on the plaza: beginners start there.
	CHANCE = { 0, 0.35, 0.55, 0.75, 0.9, 1, 1, 1, 1, 1 },
	LEVEL = 3, -- level a won entity starts at
	XP = 1.6, -- times the XP of a calm catch
	HOLD = 10, -- seconds only the winner may pick it up
	-- the further the biome, the harder: { forest, desert, frost, secret }
	TIER = { forest = 1, arena = 1, desert = 2, frost = 3, secret = 4 } :: { [string]: number },
	NEAR = 40, -- studs from which somebody counts as busy with it: the clock of its stay waits for them...
	EXTEND = 60, -- ...for this many seconds at most
	-- notice: studs at which it sees you; wait: seconds until it jumps; reach: longest jump; touch: get this close before it jumps and it is yours
	restless = { hops = { 2, 3, 3, 4 }, notice = 15, wait = 0.4, reach = 90, touch = 4 },
	sealed = { stones = { 3, 3, 4, 5 }, seconds = { 8, 7, 7, 6.5 }, radius = 15, touch = 5 },
	-- moves faster than `speed` studs/s while it looks = seen; `blink` = how long after opening the eye it still forgives
	watching = { cycle = 3.4, open = { 1.3, 1.5, 1.7, 1.9 }, blink = 0.45, sees = 32, speed = 3, touch = 9 },
}

function Tempers.tier(zone: string): number
	return Tempers.TIER[zone] or 1
end

-- "" = calm. r in [0, 1)
function Tempers.roll(origin: string, order: number, zone: string, r: number): string
	return if zone ~= "lobby" and r < Tempers.CHANCE[order] then Tempers.byOrigin[origin] else ""
end

-- Is the eye of a watching entity open at server time `t`? `phase` is its attribute. Also: seconds until that changes.
function Tempers.looking(t: number, phase: number, tier: number): (boolean, number)
	local w = Tempers.watching
	local at = (t + phase) % w.cycle
	local from = w.cycle - w.open[tier]
	return at >= from, if at >= from then w.cycle - at else from - at
end

-- Where seal stone `i` of `n` stands, around the entity.
function Tempers.stone(center: Vector3, i: number, n: number, phase: number): Vector3
	local a = phase + i / n * math.pi * 2
	return center + Vector3.new(math.cos(a), 0, math.sin(a)) * Tempers.sealed.radius
end

return Tempers
