--!strict
-- The job on the HUD: always one that can be done now, paid by itself when it is done, and the next comes at once.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Drops = require(Shared.Config.Drops)
local Economy = require(Shared.Logic.Economy)
local Keeper = require(Shared.Config.Keeper)
local Quests = require(Shared.Config.Quests)
local Tasks = require(Shared.Config.Tasks)
local World = require(Shared.Config.World)

local Server = script.Parent.Parent
local Profiles = require(Server.Profiles)
local Replicator = require(Server.Replicator)
local DropService = require(script.Parent.DropService)
local EventService = require(script.Parent.EventService)
local KeeperService = require(script.Parent.KeeperService)
local QuestsService = require(script.Parent.QuestsService)

type Profile = Profiles.Profile
local TICK = 2

local actions: { [string]: any } = {}
local TaskService = { actions = actions }
local rng = Random.new()

type Session = { done: number, recent: { string }, swapAt: number }
local sessions: { [Player]: Session } = {}

---------------------------------------------------------------- what can be done now
local function open(profile: Profile, area: string): boolean
	return area == "lobby" or profile.biomes[area] == true
end

local function openAt(profile: Profile, instance: Instance): boolean
	local position = if instance:IsA("Model") then instance:GetPivot().Position else (instance :: BasePart).Position
	local zone = World.zoneAt(position)
	return open(profile, World.areaAt(zone, position))
end

local function fragmentsLeft(profile: Profile): number
	local n = 0
	for _, part in CollectionService:GetTagged("Fragment") do
		n += if not profile.fragments[part:GetAttribute("FragmentId") :: any] and openAt(profile, part) then 1 else 0
	end
	return n
end

-- Chance in percent that the next thing that appears in the best open area is still missing in the codex.
local function newOdds(profile: Profile): number
	local best = 0
	local areas = { { id = "lobby", biome = "lobby" }, { id = "secret", biome = "secret" } }
	for _, area in World.Areas do
		table.insert(areas, { id = area.id, biome = area.biome })
	end
	for _, area in areas do
		if open(profile, area.id) then
			local sum = 0
			for _, row in Drops.odds(area.id, area.biome) do
				for _, species in row.species do
					sum += if profile.codex[species .. ":none"] then 0 else row.percent / #row.species
				end
			end
			best = math.max(best, sum)
		end
	end
	return best
end

-- Price of the `count` cheapest levels in the plot, or math.huge.
local function levelsCost(profile: Profile, count: number): number
	local thrift, sum = Keeper.talent(profile.talents, "thrift"), 0
	local objects = {}
	for _, uid in profile.slots do
		table.insert(objects, { species = profile.creatures[uid].species, level = profile.creatures[uid].level })
	end
	for _ = 1, count do
		local best, cheapest = nil, math.huge
		for _, o in objects do
			local cost = Economy.levelCost(o, thrift)
			if cost and cost < cheapest then
				best, cheapest = o, cost
			end
		end
		if not best then
			return math.huge
		end
		best.level += 1
		sum += cheapest
	end
	return sum
end

local CHECKS: { [string]: (Player, Profile, number) -> boolean } = {
	k_rare = function(_, profile)
		return profile.biomes.forest2 == true
	end,
	k_chest = function(_, profile, goal)
		local folder, n = ReplicatedStorage:FindFirstChild("Secrets"), 0
		for _, chest in if folder then folder:GetChildren() else {} do
			n += if open(profile, chest:GetAttribute("Area") :: string) then 1 else 0
		end
		return n >= goal
	end,
	k_fragment = function(_, profile, goal)
		return fragmentsLeft(profile) >= goal
	end,
	k_trial = function(_, profile)
		for _, altar in CollectionService:GetTagged("TrialAltar") do
			if openAt(profile, altar) then
				return true
			end
		end
		return false
	end,
	k_level = function(player, profile, goal)
		return levelsCost(profile, goal) <= profile.coins + (Replicator.value(player, "income") or 0) * Tasks.LEVEL_SECONDS
	end,
	k_event = function()
		return EventService.current() ~= nil
	end,
	k_discover = function(_, profile)
		return newOdds(profile) >= Tasks.DISCOVER_ODDS
	end,
}

local function fits(player: Player, profile: Profile, id: string, goal: number): boolean
	return CHECKS[id] == nil or CHECKS[id](player, profile, goal)
end

---------------------------------------------------------------- the job
local function assign(player: Player, profile: Profile, session: Session)
	local big = session.done % Tasks.BIG_EVERY == Tasks.BIG_EVERY - 1
	local last = 1 + KeeperService.level(player) // Tasks.NEW_GOAL_EVERY
	local fresh, seen, goals = {}, {}, {}
	for _, def in Tasks.list do
		local goal = def.goals[rng:NextInteger(1, math.min(#def.goals, last))] * (if big then Tasks.BIG_GOAL else 1)
		goals[def.id] = goal
		-- an event may end before a big job does
		if def.id ~= session.recent[1] and not (big and def.needs == "event") and fits(player, profile, def.id, goal) then
			local list = if table.find(session.recent, def.id) then seen else fresh
			for _ = 1, if def.needs == "event" then 3 else 1 do -- an event does not wait
				table.insert(list, def.id)
			end
		end
	end
	local from = if #fresh > 0 then fresh else seen
	-- there is always something to pick up, even when nothing else fits
	local id = if #from > 0 then from[rng:NextInteger(1, #from)] else Tasks.list[1].id
	table.insert(session.recent, 1, id)
	session.recent[Tasks.RECENT + 1] = nil
	local job = profile.task
	job.id, job.goal, job.big, job.base = id, goals[id], big, profile.stats[Tasks.byId[id].stat]
	Replicator.touch(player, "task")
	if big then
		Replicator.notify(player, "rare", "toast_task_big")
	end
end

-- By chance there is none in the first area a third of the time, for minutes: the step of the tutorial would lead nowhere.
local function oneToWin()
	for _, drop in DropService.all() do
		if drop.area == "forest" and drop.temper ~= "" and not drop.won then
			return
		end
	end
	local spot = DropService.freeSpot("forest")
	if spot then
		DropService.add("forest", spot, { temper = "restless" }) -- the easiest to understand, and it fits anywhere
	end
end

-- Gives one to whoever has none, and changes one that stopped being possible (the event ended).
local function check(player: Player, profile: Profile)
	local session, job = sessions[player], profile.task
	if not session then
		return
	elseif not QuestsService.tutorialDone(profile) then
		if Quests.tutorial[profile.quests.tutorial].target == "temper" then
			oneToWin()
		end
		return
	end
	local def = Tasks.byId[job.id]
	if not def or (def.needs and not fits(player, profile, job.id, job.goal - (profile.stats[def.stat] - job.base))) then
		assign(player, profile, session)
	end
end

local function finish(player: Player, stat: string, _: number, after: number)
	local profile, session = Profiles.get(player), sessions[player]
	local def = profile and Tasks.byId[profile.task.id]
	if not profile or not session or not def or def.stat ~= stat or after - profile.task.base < profile.task.goal then
		return
	end
	local coins, gems, xp = Tasks.reward(profile.task, Replicator.value(player, "income") or 0, KeeperService.talent(player, "haggle"))
	session.done += 1
	profile.task.count += 1
	assign(player, profile, session) -- before paying: nothing below can pay this one twice
	Profiles.earn(player, coins, "task_" .. def.id)
	Profiles.earn(player, gems, "task_" .. def.id, "gems")
	KeeperService.xp(player, "task", xp)
	Replicator.fx(player, "TaskDone", { id = def.id, coins = coins, gems = gems, xp = xp })
	QuestsService.bump(player, "tasks", 1)
end

function actions.SwapTask(player: Player, profile: Profile): (boolean, any)
	local session = sessions[player]
	if not session or not QuestsService.tutorialDone(profile) then
		return false, "err_tutorial"
	elseif os.clock() < session.swapAt then
		return false, "err_cooldown"
	end
	session.swapAt = os.clock() + Tasks.SWAP_COOLDOWN
	assign(player, profile, session)
	return true, {}
end

---------------------------------------------------------------- lifecycle
function TaskService.init()
	table.insert(QuestsService.onBump, finish)
	Replicator.observe("quests", check) -- the tutorial just ended
end

function TaskService.onLoad(player: Player, profile: Profile)
	local id = profile.task.id
	sessions[player] = { done = if profile.task.big then Tasks.BIG_EVERY - 1 else 0, recent = if id ~= "" then { id } else {}, swapAt = 0 }
end

function TaskService.onLeave(player: Player)
	sessions[player] = nil
end

function TaskService.start()
	while true do
		task.wait(TICK)
		for _, player in Players:GetPlayers() do
			local profile = Profiles.get(player)
			if profile then
				task.spawn(check, player, profile)
			end
		end
	end
end

return TaskService
