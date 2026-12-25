--!strict
-- Quest and achievement progress as shown by the HUD and the Quests panel (rules live on the server).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Achievements = require(Shared.Config.Achievements)
local Locale = require(Shared.Locale)
local Quests = require(Shared.Config.Quests)
local Store = require(script.Parent.Parent.Store)

export type Row = { key: string, id: string, text: string, have: number, goal: number, done: boolean, claimed: boolean, coins: number, gems: number }
local Progress = {}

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
	return { key = q.id, id = q.id, text = Locale.t("quest_" .. q.id, { goal = q.goal }), have = have, goal = q.goal, done = have >= q.goal, claimed = claimed, coins = coins, gems = q.gems }
end

function Progress.tutorial(): Row?
	local state = Store.get("quests")
	local q = state and Quests.tutorial[state.tutorial]
	return if q then row(q, state.tutorialBase or 0, false) else nil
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
			key = a.id, id = a.id, text = Locale.t("achievement_desc_" .. a.id, { goal = goal }), have = math.min(have, goal), goal = goal,
			done = have >= goal, claimed = taken >= #a.tiers, coins = 0, gems = a.gems[tier], tier = taken, tiers = #a.tiers,
		})
	end
	return out
end

function Progress.current(): Row?
	local step = Progress.tutorial()
	if step then
		return step
	end
	local best: Row? = nil
	for _, which in { "daily", "weekly" } do
		for _, q in Progress.list(which) do
			if not q.claimed and (not best or q.have / q.goal > best.have / best.goal) then
				best = q
			end
		end
	end
	return best
end

function Progress.claimable(): number
	local n = 0
	local step = Progress.tutorial()
	for _, list in { if step then { step } else {}, Progress.list("daily"), Progress.list("weekly"), Progress.achievements() :: any } do
		for _, q in list do
			if q.done and not q.claimed then
				n += 1
			end
		end
	end
	return n
end

return Progress
