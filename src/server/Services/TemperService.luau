--!strict
-- The entities that have to be won before they can be picked up (Config/Tempers). Nobody presses anything: ten times a second the
-- server looks at where the characters are and lets each entity react. The clients draw what the attributes of the drop say.
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage").Shared
local Balance = require(Shared.Config.Balance)
local Tempers = require(Shared.Config.Tempers)
local World = require(Shared.Config.World)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local CarryService = require(script.Parent.CarryService)
local DropService = require(script.Parent.DropService)
local IslandService = require(script.Parent.IslandService)
local KeeperService = require(script.Parent.KeeperService)
local QuestsService = require(script.Parent.QuestsService)

type Drop = DropService.Drop
type Challenge = {
	hops: number, hopAt: number, -- restless
	stones: number, lit: number, sealEnd: number, by: { [Player]: number }, -- sealed; `by` = stones touched by each player
	seen: number, -- watching: ticks in a row that somebody moved under its eye
	rest: number, -- until then it reacts to nothing: it has just moved
	extended: number,
}
-- What matters of a player during one tick. `soft`: nothing notices them.
type Walker = { player: Player, at: Vector3, speed: number, soft: boolean, first: boolean, patience: number, biomes: { [string]: boolean }, able: boolean }

local TICK = 0.1
local HEIGHT = 14 -- somebody further above or below is on another floor
local REST = 0.8 -- seconds to land after moving
local STAY, STAY_STEP = 10, 10 -- with less time left than this, a busy entity stays this much longer
local AFTER_HOLD = 10 -- seconds a won one stays for the others
local NOTICED_TICKS = 2 -- one tick of movement can be the network
local NEAREST = 3 -- it flees to one of the closest places, so the chase stays in sight
local PHASES, CHEST = 12, Vector3.new(0, 3, 0) -- ways of turning the seal stones; height at which nothing may stand between them
local HINTS = 5 -- entities won until the explanations stop

local TemperService = {}

local challenges: { [string]: Challenge } = {}
local walkers: { [Player]: Walker } = {}
local hinted: { [Player]: { [string]: boolean } } = {}
local rng = Random.new()

local function now(): number
	return workspace:GetServerTimeNow()
end

-- Distance along the ground.
local function away(a: Vector3, b: Vector3): number
	local d = a - b
	return if math.abs(d.Y) > HEIGHT then math.huge else math.sqrt(d.X * d.X + d.Z * d.Z)
end

local function may(w: Walker, drop: Drop): boolean
	return w.able and (drop.area == "lobby" or w.biomes[drop.area] == true)
end

local function stay(id: string, drop: Drop, c: Challenge, at: number)
	if drop.expires - at < STAY and c.extended < Tempers.EXTEND then
		c.extended += STAY_STEP
		DropService.extend(id, STAY_STEP)
	end
end

local function win(id: string, drop: Drop, w: Walker)
	local player = w.player
	challenges[id] = nil
	drop.won, drop.wonUntil = player.UserId, now() + Tempers.HOLD
	if drop.expires < drop.wonUntil + AFTER_HOLD then
		DropService.extend(id, drop.wonUntil + AFTER_HOLD - drop.expires)
	end
	DropService.show(id, "HopAt", 0)
	DropService.show(id, "SealEnd", 0)
	DropService.show(id, "WonUntil", drop.wonUntil)
	DropService.show(id, "Won", drop.won)
	Replicator.fx(player, "Won", { id = id, position = drop.position, temper = drop.temper, species = drop.species })
	if not drop.spilled then
		QuestsService.bump(player, "tamed", 1)
	end
end

-- Another free place of the same area within reach, close by and away from people; nil when there is none.
local function elsewhere(drop: Drop): Vector3?
	local safe: { Vector3 }, rest: { Vector3 } = {}, {}
	for _, spot in DropService.freeSpots(drop.area) do
		if (spot - drop.position).Magnitude <= Tempers.restless.reach then
			local near = false
			for _, w in walkers do
				near = near or (w.able and not w.soft and away(w.at, spot) <= Tempers.restless.notice)
			end
			table.insert(if near then rest else safe, spot)
		end
	end
	local pool = if #safe > 0 then safe else rest
	table.sort(pool, function(a: Vector3, b: Vector3)
		return (a - drop.position).Magnitude < (b - drop.position).Magnitude
	end)
	return if #pool > 0 then pool[rng:NextInteger(1, math.min(NEAREST, #pool))] else nil
end

---------------------------------------------------------------- the three of them. near = who may win it, closest first
local function restless(id: string, drop: Drop, c: Challenge, near: { Walker }, at: number)
	local rules = Tempers.restless
	local first = near[1]
	local distance = if first then away(first.at, drop.position) else math.huge
	if at < c.rest then
		return
	elseif first and distance <= (if first.soft then Tempers.watching.touch elseif c.hops == 0 then Balance.PICK_RANGE else rules.touch) then
		return win(id, drop, first)
	elseif c.hopAt > 0 and at >= c.hopAt then
		local from, to = drop.position, elsewhere(drop)
		c.hopAt = 0
		if to then
			c.hops -= 1
			c.rest = at + REST
			DropService.move(id, to)
			stay(id, drop, c, at)
			Replicator.fxAll("Hop", { id = id, from = from, to = to })
		else
			c.hops = 0 -- nowhere to go: it gives up
		end
		DropService.show(id, "Hops", c.hops)
		DropService.show(id, "HopAt", 0)
	elseif c.hopAt == 0 and c.hops > 0 then
		for _, w in near do
			if not w.soft and away(w.at, drop.position) <= rules.notice then
				c.hopAt = at + rules.wait * (1 + w.patience)
				DropService.show(id, "HopAt", c.hopAt)
				return
			end
		end
	end
end

local function sealed(id: string, drop: Drop, c: Challenge, near: { Walker }, at: number)
	local rules = Tempers.sealed
	if c.sealEnd > 0 and at >= c.sealEnd then
		c.lit, c.sealEnd, c.by = 0, 0, {}
		DropService.show(id, "Lit", 0)
		DropService.show(id, "SealEnd", 0)
		Replicator.fxAll("SealLost", { id = id })
	end
	for _, w in near do
		if w.first and away(w.at, drop.position) <= Tempers.watching.touch then
			return win(id, drop, w)
		end
	end
	for i = 1, c.stones do
		if bit32.btest(c.lit, bit32.lshift(1, i - 1)) then
			continue
		end
		local stone = Tempers.stone(drop.position, i, c.stones, drop.phase)
		for _, w in near do
			if away(w.at, stone) <= rules.touch then
				c.lit = bit32.bor(c.lit, bit32.lshift(1, i - 1))
				c.by[w.player] = (c.by[w.player] or 0) + 1
				if c.sealEnd == 0 then
					c.sealEnd = at + rules.seconds[drop.tier] * (1 + w.patience)
					DropService.show(id, "SealEnd", c.sealEnd)
				end
				DropService.show(id, "Lit", c.lit)
				Replicator.fxAll("Seal", { id = id, stone = i, lit = c.lit, stones = c.stones })
				if c.lit == bit32.lshift(1, c.stones) - 1 then
					local best = w -- whoever touched most; the last one when they tie
					for _, other in near do
						best = if (c.by[other.player] or 0) > c.by[best.player] then other else best
					end
					return win(id, drop, best)
				end
				break
			end
		end
	end
end

local function watching(id: string, drop: Drop, c: Challenge, near: { Walker }, at: number)
	local rules = Tempers.watching
	if at < c.rest then
		return
	end
	local open, left = Tempers.looking(at, drop.phase, drop.tier)
	local since = if open then rules.open[drop.tier] - left else 0
	local caught = false
	for _, w in near do
		caught = caught or (open and not w.soft and away(w.at, drop.position) <= rules.sees
			and since >= rules.blink * (1 + w.patience) and w.speed > rules.speed * (1 + w.patience))
	end
	c.seen = if caught then c.seen + 1 else 0
	if c.seen >= NOTICED_TICKS then
		local from, to = drop.position, elsewhere(drop)
		c.seen, c.rest = 0, at + REST
		if to then
			DropService.move(id, to)
		end
		stay(id, drop, c, at)
		Replicator.fxAll("Seen", { id = id, position = from })
	elseif not caught and near[1] and away(near[1].at, drop.position) <= rules.touch then
		win(id, drop, near[1])
	end
end

local STEP = { restless = restless, sealed = sealed, watching = watching }

---------------------------------------------------------------- the loop
-- `seconds` since the last look.
local function look(seconds: number)
	for _, player in Players:GetPlayers() do
		local at, profile = IslandService.characterPosition(player), Profiles.get(player)
		if not at or not profile then
			walkers[player] = nil
			continue
		end
		local w = walkers[player]
		if not w then
			w = { player = player, at = at, speed = 0, soft = false, first = false, patience = 0, biomes = profile.biomes, able = false }
			walkers[player] = w
		end
		w.speed = ((at - w.at) * Vector3.new(1, 0, 1)).Magnitude / seconds
		w.at = at
		w.first = profile.stats.placed == 0 -- the very first one comes without a challenge
		w.soft = w.first or KeeperService.veiled(player)
		w.patience = KeeperService.talent(player, "patience")
		w.able = CarryService.canTake(player, profile) == nil
	end
end

local function hint(w: Walker, temper: string)
	local mine = hinted[w.player] or {}
	hinted[w.player] = mine
	local profile = Profiles.get(w.player)
	if not mine[temper] and profile then
		mine[temper] = true
		if profile.stats.tamed < HINTS then
			Replicator.notify(w.player, "info", "temper_desc_" .. temper)
		end
	end
end

local near: { Walker } = {} -- reused: this runs for every entity, ten times a second

local function react(id: string, drop: Drop, c: Challenge, at: number)
	table.clear(near)
	for _, w in walkers do
		if may(w, drop) and away(w.at, drop.position) <= Tempers.NEAR then
			table.insert(near, w)
		end
	end
	if #near > 1 then
		table.sort(near, function(a, b)
			return away(a.at, drop.position) < away(b.at, drop.position)
		end)
	end
	-- a pending jump or a running seal goes on when everybody has left
	if #near > 0 or c.hopAt > 0 or c.sealEnd > 0 then
		if #near > 0 then
			stay(id, drop, c, at)
			hint(near[1], drop.temper)
		end
		STEP[drop.temper](id, drop, c, near, at)
	end
end

-- Turns the stones until all of them can be reached on foot. false = there is no way.
local function fits(drop: Drop, stones: number): boolean
	local floor = DropService.ground(drop.position, 3, 6)
	local start, step = rng:NextNumber() * math.pi * 2, math.pi * 2 / stones / PHASES
	for turn = 1, PHASES do
		drop.phase = (start + turn * step) % (math.pi * 2)
		local good = true
		for i = 1, stones do
			local stone = Tempers.stone(drop.position, i, stones, drop.phase)
			good = good
				and World.areaAt(World.zoneAt(stone), stone) == drop.area
				and not DropService.blocked(drop.position + CHEST, stone + CHEST)
				and (not floor or DropService.ground(stone, 4, 8) ~= nil)
		end
		if good then
			return true
		end
	end
	return false
end

local function added(id: string, drop: Drop)
	if drop.temper == "" then
		return
	end
	local stones = if drop.temper == "sealed" then Tempers.sealed.stones[drop.tier] else 0
	if stones > 0 and not fits(drop, stones) then
		drop.temper, drop.level = "", if drop.spilled then drop.level else 1
		return
	elseif drop.temper == "watching" then
		drop.phase = rng:NextNumber() * Tempers.watching.cycle
	end
	local c: Challenge = {
		hops = if drop.temper == "restless" then Tempers.restless.hops[drop.tier] else 0, hopAt = 0,
		stones = stones, lit = 0, sealEnd = 0, by = {}, seen = 0, rest = 0, extended = 0,
	}
	challenges[id] = c
	for name, value in { Hops = c.hops, HopAt = 0, Stones = stones, Lit = 0, SealEnd = 0 } :: { [string]: number } do
		DropService.show(id, name, value)
	end
end

function TemperService.init()
	table.insert(DropService.onAdd, added)
end

-- What somebody won and left behind is for the others at once.
function TemperService.onLeave(player: Player)
	walkers[player], hinted[player] = nil, nil
	for id, drop in DropService.all() :: { [string]: Drop } do
		if drop.won == player.UserId and drop.wonUntil > now() then
			drop.wonUntil = now()
			DropService.show(id, "WonUntil", drop.wonUntil)
		end
	end
end

function TemperService.start()
	local last = os.clock()
	while true do
		task.wait(TICK)
		local clock = os.clock()
		look(math.max(clock - last, TICK / 2))
		last = clock
		local at = now()
		for id, c in challenges do
			local drop = DropService.get(id)
			if not drop then
				challenges[id] = nil
			else
				local ok, err = pcall(react, id, drop, c, at)
				if not ok then
					warn(`[Temper] {drop.temper}: {err}`)
					challenges[id] = nil
					drop.temper = "" -- never leave one that cannot be won
					DropService.show(id, "Temper", "")
				end
			end
		end
	end
end

return TemperService
