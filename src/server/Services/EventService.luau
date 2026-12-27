--!strict
-- Rotating world events: schedule, targets, contribution and rewards. What happens inside each one is in Server/Events/<id>.
-- Event(state).endsAt is the end of the current phase: the warning first, then the event itself.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage").Shared
local Drops = require(Shared.Config.Drops)
local Events = require(Shared.Config.Events)
local Species = require(Shared.Config.Species)
local World = require(Shared.Config.World)
local Format = require(Shared.Format)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local CarryService = require(script.Parent.CarryService)
local CreatureService = require(script.Parent.CreatureService)
local DropService = require(script.Parent.DropService)
local IslandService = require(script.Parent.IslandService)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
export type Target = {
	position: Vector3,
	kind: string,
	hits: number, -- hits left
	range: number?, -- studs, HIT_RANGE when nil
	landsAt: number?, -- server time from which it can be hit
}
export type Run = {
	id: string,
	zone: string,
	phase: "warning" | "active",
	endsAt: number,
	targets: { [string]: Target },
	points: { [Player]: number }, -- contribution, shown to its owner and used to scale the reward
	hp: number?,
	maxHp: number?,
	success: boolean?, -- a module sets it to end the event early
	nextAt: number, -- free timer for the module
	-- helpers for the modules
	add: (Run, string, Vector3, number, number?) -> string,
	freeSpot: (Run) -> Vector3?,
	count: (Run) -> number,
	touch: (Run) -> (), -- after moving a target by hand
	leave: (Run, odds: string, position: Vector3, life: number?) -> string, -- an object on the ground under `position`
}
export type Module = {
	failsOnTimeout: boolean?,
	start: ((Run) -> ())?,
	tick: ((Run, now: number) -> ())?,
	stop: (() -> ())?, -- always runs, also after an error
	hit: ((Run, Player, Profile, id: string, Target) -> (number, string?))?, -- points, or 0 and an error
	pick: ((Run, Player, DropService.Drop) -> number)?, -- someone picked an object from the map: points
}

-- Coins for taking part, by contribution and never below MIN_SHARE. The objects are the ones lying around.
local REWARDS: { [string]: { minutes: number, coins: number } } = {
	rain = { minutes = 1, coins = 50 },
	apparition = { minutes = 3, coins = 100 },
	double = { minutes = 1, coins = 50 },
	hunt = { minutes = 6, coins = 150 },
	meteor = { minutes = 4, coins = 100 },
	invasion = { minutes = 4, coins = 100 },
	boss = { minutes = 6, coins = 150 },
}
local MIN_SHARE = 0.4
local FAIL_SHARE = 0.35 -- consolation
local TICK = 0.25
local HIT_RANGE = 18
local HIT_INTERVAL = 0.2
local GROUND_BELOW = 12 -- event spots float a little, objects lie on the ground

local actions: { [string]: any } = {}
local EventService = { actions = actions }

local modules: { [string]: Module } = {}
local rng = Random.new()
local run: Run?
local module: Module?
local nextAt = 0
local lastId: string?
local dirty = false
local serial = 0
local hitAt: { [Player]: number } = {}
local speciesOf: { [string]: string } = {}
for _, s in Species.list do
	if s.event then
		speciesOf[s.event] = s.id
	end
end

local function spotsOf(zone: string): { Vector3 }
	local out = {}
	for _, spot in CollectionService:GetTagged("EventSpot") do
		-- only where nobody needs to open a wall first
		if spot:IsA("BasePart") and spot:GetAttribute("Zone") == zone and (not World.Biomes[zone] or World.areaAt(zone, spot.Position) == zone) then
			table.insert(out, spot.Position)
		end
	end
	if #out == 0 then
		warn(`[Event] no EventSpot for {zone}; using a ring around its centre`)
		local center = if World.Biomes[zone] then World.Biomes[zone].center else World.LOBBY_SPAWN
		for i = 1, 12 do
			table.insert(out, center + Vector3.new(math.cos(i / 6 * math.pi) * 40, 3, math.sin(i / 6 * math.pi) * 40))
		end
	end
	return out
end

local function newRun(row: Events.WorldEvent): Run
	local spots = if row.zone == "home" then {} else spotsOf(row.zone)
	local self = { id = row.id, zone = row.zone, phase = "warning", endsAt = CreatureService.now() + Events.WARNING, targets = {}, points = {}, nextAt = 0 } :: any
	function self.add(_, kind: string, position: Vector3, hits: number, landsAt: number?): string
		serial += 1
		local id = `{kind}{serial}`
		self.targets[id] = { position = position, kind = kind, hits = hits, landsAt = landsAt }
		dirty = true
		return id
	end
	function self.freeSpot(_): Vector3?
		local free: { Vector3 } = {}
		for _, spot in spots do
			local taken = false
			for _, target in self.targets do
				taken = taken or target.position == spot
			end
			if not taken then
				table.insert(free, spot)
			end
		end
		return if #free > 0 then free[rng:NextInteger(1, #free)] else nil
	end
	function self.count(_): number
		local n = 0
		for _ in self.targets do
			n += 1
		end
		return n
	end
	function self.touch(_)
		dirty = true
	end
	function self.leave(_, odds: string, position: Vector3, life: number?): string
		local ground = Workspace:Raycast(position, Vector3.new(0, -GROUND_BELOW, 0))
		local own = if rng:NextNumber() < Drops.EVENT_SPECIES then speciesOf[row.id] else nil
		return DropService.add(odds, if ground then ground.Position else position, { event = row.id, species = own, life = life })
	end
	return self
end

---------------------------------------------------------------- broadcast
local function send(player: Player)
	local r = run
	if not r then
		Replicator.eventState(nil, player)
		return
	end
	local targets = {}
	for id, t in r.targets do
		targets[id] = { position = t.position, kind = t.kind, range = t.range, landsAt = t.landsAt }
	end
	Replicator.eventState({
		id = r.id, endsAt = r.endsAt, zone = r.zone, phase = r.phase, targets = targets,
		hp = r.hp, maxHp = r.maxHp, points = r.points[player] or 0,
	}, player)
end

local function flush()
	if dirty then
		dirty = false
		for _, player in Players:GetPlayers() do
			send(player)
		end
	end
end

---------------------------------------------------------------- rewards
local function reward(player: Player, profile: Profile, id: string, share: number, success: boolean)
	local r = REWARDS[id]
	local coins = math.ceil((r.coins + CreatureService.income(player, profile) * 60 * r.minutes) * share)
	Profiles.earn(player, coins, "event_" .. id)
	Replicator.notify(player, "good", if success then "toast_event_reward" else "toast_event_failed", { coins = Format.number(coins) })
end

local function clear()
	local stop = module and module.stop
	run, module, nextAt, dirty = nil, nil, CreatureService.now() + Events.INTERVAL, true
	if stop then
		stop()
	end
end

local function finish(r: Run, success: boolean)
	clear()
	flush()
	local best = 0
	for _, points in r.points do
		best = math.max(best, points)
	end
	for player, points in r.points do
		local profile = Profiles.get(player)
		if profile and points > 0 then
			local share = math.max(MIN_SHARE, points / best) * (if success then 1 else FAIL_SHARE)
			task.spawn(reward, player, profile, r.id, share, success) -- one failure must not cost the others their prize
		end
	end
	if success and next(r.points) then
		Replicator.fxAll("Fireworks")
	end
end

---------------------------------------------------------------- schedule
-- The event going on, warning included, or nil.
function EventService.current(): Run?
	return run
end

-- Starts the warning of an event now. Also meant for live operations from the server console.
function EventService.begin(id: string): boolean
	for _, row in Events.list do
		if row.id == id and modules[id] and not run then
			run, module, lastId, dirty = newRun(row), modules[id], id, true
			Replicator.notifyAll("info", "toast_event_soon", { event = "event_" .. id, zone = "biome_" .. row.zone })
			return true
		end
	end
	return false
end

local function pick(): string?
	local pool, total = {}, 0
	for _, row in Events.list do
		if modules[row.id] and row.id ~= lastId and #Players:GetPlayers() >= row.minPlayers then
			table.insert(pool, row)
			total += row.weight
		end
	end
	local roll = rng:NextNumber() * total
	for _, row in pool do
		roll -= row.weight
		if roll < 0 then
			return row.id
		end
	end
	return nil
end

local function step()
	local now, r, m = CreatureService.now(), run, module
	if not r or not m then
		local id = if now >= nextAt then pick() else nil
		if id then
			EventService.begin(id)
		end
	elseif r.phase == "warning" then
		if now >= r.endsAt then
			r.phase = "active"
			for _, row in Events.list do
				if row.id == r.id then
					r.endsAt = now + row.duration
				end
			end
			dirty = true
			if m.start then
				m.start(r)
			end
		end
	elseif r.success ~= nil then
		finish(r, r.success)
	elseif now >= r.endsAt then
		finish(r, not m.failsOnTimeout)
	elseif m.tick then
		m.tick(r, now)
	end
	flush()
end

local function score(r: Run, player: Player, points: number)
	r.points[player] = (r.points[player] or 0) + points
	dirty = true
	QuestsService.bump(player, "eventPoints", 1)
end

function actions.EventAction(player: Player, profile: Profile, id: string): (boolean, any)
	local r, m, now = run, module, os.clock()
	local target = if r then r.targets[id] else nil
	if not r or not m or not m.hit or r.phase ~= "active" or r.success ~= nil then
		return false, "err_event_over"
	elseif not target or target.hits <= 0 then
		return false, "err_not_found"
	elseif now < (hitAt[player] or 0) then
		return false, "err_rate"
	elseif target.landsAt and target.landsAt > CreatureService.now() then
		return false, "err_cooldown"
	elseif not IslandService.near(player, target.position, target.range or HIT_RANGE) then
		return false, "err_too_far"
	end
	local position = target.position
	local points, err = m.hit(r, player, profile, id, target)
	if err then
		return false, err
	end
	hitAt[player] = now + HIT_INTERVAL
	target.hits -= 1
	if target.hits <= 0 then
		r.targets[id] = nil
	end
	score(r, player, points)
	Replicator.fxAll("EventHit", { id = id, position = position })
	return true, { points = r.points[player] }
end

function EventService.onLoad(player: Player)
	if run then
		send(player)
	end
end

function EventService.onLeave(player: Player)
	hitAt[player] = nil
	if run then
		run.points[player] = nil
	end
end

function EventService.init()
	table.insert(CarryService.onPick, function(player, drop)
		local r, m = run, module
		if r and m and m.pick and r.phase == "active" and r.success == nil then
			local points = m.pick(r, player, drop)
			if points > 0 then
				score(r, player, points)
			end
		end
	end)
	for _, row in Events.list do
		local source = Server.Events:FindFirstChild(row.id)
		if source and REWARDS[row.id] then
			modules[row.id] = (require :: any)(source)
		else
			warn(`[Event] {row.id} needs a module in Server/Events and a row in REWARDS`)
		end
	end
end

function EventService.start()
	nextAt = CreatureService.now() + Events.FIRST_DELAY
	while true do
		task.wait(TICK)
		local ok, err = pcall(step)
		if not ok then
			warn(`[Event] {err}`)
			clear()
		end
	end
end

return EventService
