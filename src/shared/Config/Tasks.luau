--!strict
-- One small job at a time, always, right after the tutorial: done, paid on the spot, and the next one comes. Swapping is free.
-- `stat` is a lifetime counter. goals: the later ones come with the player's level. minutes: income paid for the first goal. needs: what must be true to be offered. target: where the guidance arrow points.
local Keeper = require(script.Parent.Keeper)

export type Task = { id: string, stat: string, goals: { number }, minutes: number, needs: string?, target: string }

local list: { Task } = {
	{ id = "k_pick", stat = "picked", goals = { 3, 4, 6 }, minutes = 1, target = "drop" },
	{ id = "k_rare", stat = "rares", goals = { 1, 2, 3 }, minutes = 1.2, needs = "forest2", target = "drop" },
	{ id = "k_tame", stat = "tamed", goals = { 1, 2, 3 }, minutes = 1.5, target = "temper" },
	{ id = "k_chest", stat = "chests", goals = { 1, 2 }, minutes = 1, target = "chest" },
	{ id = "k_fragment", stat = "fragments", goals = { 1 }, minutes = 1.5, needs = "fragments", target = "fragment" },
	{ id = "k_trial", stat = "trials", goals = { 1 }, minutes = 1.5, target = "trial" },
	{ id = "k_level", stat = "leveled", goals = { 4, 6, 8 }, minutes = 1, target = "level" },
	{ id = "k_event", stat = "eventPoints", goals = { 3, 5 }, minutes = 1.5, needs = "event", target = "event" },
	{ id = "k_discover", stat = "discovered", goals = { 1 }, minutes = 2, needs = "undiscovered", target = "drop" },
}
local byId: { [string]: Task } = {}
for _, t in list do
	byId[t.id] = t
end

local COINS = 100 -- least a task pays
local GEMS = 1
local BIG_GOAL, BIG_REWARD = 2, 3

-- What the running job (profile.task) pays with this income and `haggle` talent. The UI shows exactly this.
local function reward(job: { id: string, goal: number, big: boolean }, income: number, haggle: number): (number, number, number)
	local def = byId[job.id]
	local size = job.goal / def.goals[1] * (if job.big then BIG_REWARD / BIG_GOAL else 1)
	return math.floor(math.max(COINS, income * 60 * def.minutes) * size * (1 + haggle)),
		if job.big then GEMS * BIG_REWARD else GEMS,
		math.floor(Keeper.XP.task * size)
end

return {
	list = list,
	byId = byId,
	reward = reward,
	BIG_EVERY = 5, -- every 5th job finished in a session is a big one
	BIG_GOAL = BIG_GOAL,
	SWAP_COOLDOWN = 15,
	NEW_GOAL_EVERY = 6, -- player levels until the next of `goals` may come up
	RECENT = 3, -- jobs that do not come back until this many others were given
	DISCOVER_ODDS = 12, -- k_discover needs an open area where this % of what appears is still new
	LEVEL_SECONDS = 240, -- k_level is offered when this much income pays for it
	EVENTS = { rain = true, hunt = true, meteor = true, invasion = true, boss = true } :: { [string]: boolean }, -- the ones that give points to everybody
	-- The gift of the day: choose one of three, all in plain sight. Nothing is lost by missing a day and there are no streaks.
	GIFTS = {
		{ id = "coins", minutes = 10, coins = 500 },
		{ id = "gems", gems = 12 },
		{ id = "charm", finds = 10, luck = 3 }, -- the next finds are 3 times as likely to be variants
	},
}
