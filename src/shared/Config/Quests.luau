--!strict
-- `stat` is a lifetime counter in profile.stats; progress is measured from the value at assignment.
export type Quest = { id: string, stat: string, goal: number, coins: number, gems: number }

-- Shown one after another to new players. `target` drives the guidance arrow.
local tutorial = {
	{ id = "t_feed", stat = "fed", goal = 5, coins = 20, gems = 0, target = "slot" },
	{ id = "t_collect", stat = "collected", goal = 1, coins = 30, gems = 0, target = "collect" },
	{ id = "t_plant", stat = "planted", goal = 1, coins = 40, gems = 0, target = "seedshop" },
	{ id = "t_gather", stat = "gathered", goal = 10, coins = 60, gems = 0, target = "portal_forest" },
	{ id = "t_adult", stat = "adults", goal = 1, coins = 100, gems = 5, target = "slot" },
	{ id = "t_evolve", stat = "evolved", goal = 1, coins = 250, gems = 10, target = "slot" },
}

-- coins scale with the player's income: reward = max(coins, income * 60 * minutes)
local daily: { Quest & { minutes: number } } = {
	{ id = "d_feed", stat = "fed", goal = 40, coins = 150, gems = 3, minutes = 4 },
	{ id = "d_gather", stat = "gathered", goal = 60, coins = 200, gems = 3, minutes = 5 },
	{ id = "d_stage", stat = "stageUps", goal = 4, coins = 200, gems = 3, minutes = 5 },
	{ id = "d_kudos", stat = "kudosGiven", goal = 2, coins = 100, gems = 3, minutes = 3 },
	{ id = "d_event", stat = "eventPoints", goal = 5, coins = 250, gems = 4, minutes = 6 },
	{ id = "d_steal", stat = "stealAttempts", goal = 1, coins = 150, gems = 3, minutes = 4 },
}

local weekly: { Quest & { minutes: number } } = {
	{ id = "w_evolve", stat = "evolved", goal = 3, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_discover", stat = "discovered", goal = 4, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_event", stat = "eventPoints", goal = 40, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_gather", stat = "gathered", goal = 500, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_defend", stat = "defended", goal = 3, coins = 1500, gems = 15, minutes = 25 },
}

return { tutorial = tutorial, daily = daily, weekly = weekly, DAILY_COUNT = 3, WEEKLY_COUNT = 2 }
