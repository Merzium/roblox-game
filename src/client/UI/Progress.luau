--!strict
-- Quest, job and achievement progress as shown by the HUD and the Quests panel (rules live on the server).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Achievements = require(Shared.Config.Achievements)
local Keeper = require(Shared.Config.Keeper)
local Locale = require(Shared.Locale)
local Quests = require(Shared.Config.Quests)
local Store = require(script.Parent.Parent.Store)
local Tasks = require(Shared.Config.Tasks)

export type Row = { key: string, id: string, text: string, have: number, goal: number, done: boolean, claimed: boolean, coins: number, gems: number, stat: string, base: number, job: boolean?, big: boolean? }
local Progress = {}

local ICON: { [string]: string } = {
	picked = "basket", placed = "pedestal", collected = "coin", leveled = "evolve", expanded = "land", rares = "crystal", discovered = "book", powers = "boot", tamed = "hop", chests = "chest_old",
	fragments = "memory", trials = "ring", tasks = "flag", eventPoints = "eclipse", kudosGiven = "heart", kudosReceived = "heart", stealAttempts = "glove", stolen = "glove", defended = "shield", rebirths = "crown",
}

local byId: { [string]: any } = {}
for _, group in { Quests.tutorial, Quests.daily, Quests.weekly } :: { any } do
	for _, q in group do
		byId[q.id] = q
	end
end

local function row(q: any, base: number, claimed: boolean): Row
	local stats = Store.get("stats") or {}
	local have = math.clamp((stats[q.stat] or 0) - base, 0, q.goal)
	-- timed quests grow with the player's income, as the server pays them
	local coins = if q.minutes then math.max(q.coins, math.floor((Store.get("income") or 0) * 60 * q.minutes)) else q.coins
	return { key = q.id, id = q.id, text = Locale.t("quest_" .. q.id, { goal = q.goal }), have = have, goal = q.goal, done = have >= q.goal, claimed = claimed, coins = coins, gems = q.gems, stat = q.stat, base = base }
end

function Progress.tutorial(): Row?
	local state = Store.get("quests")
	local q = state and Quests.tutorial[state.tutorial]
	return if q then row(q, state.tutorialBase or 0, false) else nil
end

-- What to draw for a row: its counter says what it is about.
function Progress.icon(q: { read stat: string }): string
	return ICON[q.stat] or "scroll"
end

-- which: "daily" | "weekly"
function Progress.list(which: string): { Row }
	local state, out = Store.get("quests"), {}
	for _, entry in if state then state[which].list else {} do
		if byId[entry.id] then
			table.insert(out, row(byId[entry.id], entry.base, entry.claimed))
		end
	end
	return out
end

function Progress.achievements(): { Row & { tier: number, tiers: number } }
	local claimed, stats, out = Store.get("achievements") or {}, Store.get("stats") or {}, {}
	for _, a in Achievements do
		local taken = claimed[a.id] or 0
		local tier = math.min(taken + 1, #a.tiers)
		local goal, have = a.tiers[tier], stats[a.stat] or 0
		table.insert(out, {
			key = a.id, id = a.id, text = Locale.t("achievement_desc_" .. a.id, { goal = goal }), have = math.min(have, goal), goal = goal, stat = a.stat, base = 0,
			done = have >= goal, claimed = taken >= #a.tiers, coins = 0, gems = a.gems[tier], tier = taken, tiers = #a.tiers,
		})
	end
	return out
end

-- The one thing on the HUD: the tutorial step, then the running job.
function Progress.current(): Row?
	local step = Progress.tutorial()
	if step then
		return step
	end
	local job = Store.get("task")
	local def = job and Tasks.byId[job.id]
	if not def then
		return nil
	end
	local have = math.clamp(((Store.get("stats") or {})[def.stat] or 0) - job.base, 0, job.goal)
	local coins, gems = Tasks.reward(job, Store.get("income") or 0, Keeper.talent(Store.get("talents"), "haggle"))
	return {
		key = job.id, id = job.id, text = Locale.t("quest_" .. job.id, { goal = job.goal }), have = have, goal = job.goal, done = have >= job.goal, claimed = false,
		coins = coins, gems = gems, stat = def.stat, base = job.base, job = true, big = job.big == true,
	}
end

-- The gift of the day is waiting: after the first steps, once per day.
function Progress.gift(): boolean
	local last = Store.get("gift")
	return last ~= nil and Store.get("quests") ~= nil and not Progress.tutorial() and last < workspace:GetServerTimeNow() // 86400
end

function Progress.claimable(): number
	local n = if Progress.gift() then 1 else 0
	for _, list in { Progress.list("daily"), Progress.list("weekly"), Progress.achievements() :: any } do
		for _, q in list do
			if q.done and not q.claimed then
				n += 1
			end
		end
	end
	return n
end

return Progress
