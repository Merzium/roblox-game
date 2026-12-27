--!strict
-- Races against the clock: from the altar through every ring in order. The server measures them from the positions it sees.
local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage").Shared
local Keeper = require(Shared.Config.Keeper)
local Trials = require(Shared.Config.Trials)
local World = require(Shared.Config.World)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local CarryService = require(script.Parent.CarryService)
local CreatureService = require(script.Parent.CreatureService)
local IslandService = require(script.Parent.IslandService)
local KeeperService = require(script.Parent.KeeperService)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
type Run = {
	def: Trials.Trial,
	rings: { Vector3 },
	from: Vector3, -- where the player waited for the start
	next: number, -- ring to go through now
	starts: number, -- server time
	length: number, -- studs in a straight line through the rings done so far
	at: Vector3,
	character: Model,
	floor: number, -- below this they have fallen off
}

local actions: { [string]: any } = {}
local TrialService = { actions = actions }

local TICK = 0.1
local ALTAR_REACH = 18 -- to start; and nobody gets further than this before the clock runs
local TIMEOUT = 1.5 -- times the bronze time
local FALL = 60 -- studs under the lowest ring
local TELEPORT_STUDS = 60 -- per tick
-- Nobody can go faster than this on average, dashes and falls included. HEAD_START forgives the reach of the rings and the network.
local MAX_SPEED, HEAD_START = 45, 40

local runs: { [Player]: Run } = {}

local function show(player: Player, id: string, ring: number, starts: number)
	player:SetAttribute("TrialRing", ring)
	player:SetAttribute("TrialStart", starts)
	player:SetAttribute("Trial", id)
end

-- Ends the run without a result. Safe to call at any time.
function TrialService.cancel(player: Player)
	local run = runs[player]
	if run then
		runs[player] = nil
		show(player, "", 0, 0)
		if player.Parent then
			Replicator.fx(player, "TrialLost", { id = run.def.id })
		end
	end
end

local function ringsOf(id: string): { BasePart }
	local out = {}
	for _, part in CollectionService:GetTagged("TrialRing") do
		if part:IsA("BasePart") and part:GetAttribute("TrialId") == id then
			table.insert(out, part)
		end
	end
	table.sort(out, function(a, b)
		return (a:GetAttribute("Order") :: number) < (b:GetAttribute("Order") :: number)
	end)
	return out
end

local function altarOf(id: string): Vector3?
	for _, altar in CollectionService:GetTagged("TrialAltar") do
		if altar:GetAttribute("TrialId") == id then
			return if altar:IsA("Model") then altar:GetPivot().Position else (altar :: BasePart).Position
		end
	end
	return nil
end

local function open(profile: Profile, position: Vector3): boolean
	local area = World.areaAt(World.zoneAt(position), position)
	return area == "lobby" or profile.biomes[area] == true
end

function actions.StartTrial(player: Player, profile: Profile, id: string): (boolean, any)
	local def, altar = Trials.byId[id], altarOf(id)
	local parts = ringsOf(id)
	local at = IslandService.characterPosition(player)
	if not def or not altar or #parts == 0 then
		return false, "err_not_found"
	elseif not open(profile, altar) then
		return false, "err_locked"
	elseif not at or not IslandService.near(player, altar, ALTAR_REACH) then
		return false, "err_too_far"
	elseif CarryService.isStealing(player) then
		return false, "err_carrying"
	elseif CarryService.isCarrying(player) then
		return false, "err_trial_hands"
	end
	local rings, floor = {}, altar.Y
	for i, part in parts do
		if not open(profile, part.Position) then
			return false, "err_trial_area"
		end
		rings[i] = part.Position
		floor = math.min(floor, part.Position.Y)
	end
	local starts = workspace:GetServerTimeNow() + Trials.COUNTDOWN
	runs[player] = {
		def = def, rings = rings, from = at, next = 0, starts = starts, length = 0, at = at,
		character = player.Character :: Model, floor = floor - FALL,
	}
	show(player, id, 0, starts)
	return true, { starts = starts, rings = #rings }
end

function actions.LeaveTrial(player: Player): (boolean, any)
	TrialService.cancel(player)
	return true, {}
end

local function finish(player: Player, profile: Profile, run: Run, seconds: number)
	local def, row = run.def, profile.trials[run.def.id]
	runs[player] = nil
	show(player, "", 0, 0)
	local medal = 0
	for i, limit in def.times do
		medal = if seconds <= limit then i else medal
	end
	local first = row.best == 0
	local gems, coins = 0, 0
	for i = row.medal + 1, medal do -- a gold straight away also pays the two below it
		gems += Trials.GEMS[i]
		KeeperService.xp(player, "medal", Keeper.XP.medal[i], run.at)
	end
	if gems > 0 then
		Profiles.earn(player, gems, "trial_" .. def.id, "gems")
	end
	local now = os.time()
	if now - row.paid >= Trials.REPEAT then
		row.paid = now
		coins = math.max(def.coins, CreatureService.income(player, profile) * 60 * def.minutes)
		coins = math.ceil(coins * (1 + KeeperService.talent(player, "haggle")))
		Profiles.earn(player, coins, "trial_" .. def.id)
	end
	row.best = if first then seconds else math.min(row.best, seconds)
	row.medal = math.max(row.medal, medal)
	Replicator.touch(player, "trials")
	QuestsService.bump(player, "trials", 1)
	Replicator.fx(player, "TrialDone", { id = def.id, time = seconds, medal = medal, best = row.best, first = first, coins = coins, gems = gems })
end

-- Closest a straight step from a to b came to `point`: a dash may cross a ring between two looks.
local function passed(a: Vector3, b: Vector3, point: Vector3): number
	local step = b - a
	local t = if step.Magnitude > 0.01 then math.clamp((point - a):Dot(step) / step:Dot(step), 0, 1) else 0
	return (a + step * t - point).Magnitude
end

local function watch(player: Player, run: Run)
	local profile, at, now = Profiles.get(player), IslandService.characterPosition(player), workspace:GetServerTimeNow()
	if not profile or not at or player.Character ~= run.character or at.Y < run.floor or (at - run.at).Magnitude > TELEPORT_STUDS then
		return TrialService.cancel(player)
	end
	local before, seconds = run.at, now - run.starts
	run.at = at
	if seconds < 0 then
		if (at - run.from).Magnitude > ALTAR_REACH then -- too eager: back to the line
			IslandService.moveCharacter(player, CFrame.new(run.from))
			run.at = IslandService.characterPosition(player) or at
		end
		return
	elseif run.next == 0 then
		run.next = 1
		player:SetAttribute("TrialRing", 1)
	end
	while run.rings[run.next] and passed(before, at, run.rings[run.next]) <= Trials.RING_REACH do
		run.length += (run.rings[run.next] - (if run.next == 1 then run.from else run.rings[run.next - 1])).Magnitude
		if run.length > seconds * MAX_SPEED + HEAD_START then
			Replicator.notify(player, "bad", "toast_trial_fast")
			return TrialService.cancel(player)
		end
		Replicator.fx(player, "TrialRing", { id = run.def.id, ring = run.next, rings = #run.rings })
		run.next += 1
	end
	if run.next > #run.rings then
		finish(player, profile, run, seconds)
	elseif seconds > run.def.times[1] * TIMEOUT then
		TrialService.cancel(player)
	elseif run.next ~= player:GetAttribute("TrialRing") then
		player:SetAttribute("TrialRing", run.next)
	end
end

function TrialService.onLoad(player: Player)
	show(player, "", 0, 0)
end

function TrialService.onLeave(player: Player)
	TrialService.cancel(player)
end

function TrialService.start()
	while true do
		task.wait(TICK)
		for player, run in table.clone(runs) do
			local ok, err = pcall(watch, player, run)
			if not ok then
				warn(`[Trial] {err}`)
				TrialService.cancel(player)
			end
		end
	end
end

return TrialService
