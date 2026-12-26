--!strict
-- `stat` is a lifetime counter in profile.stats; progress is measured from the value at assignment.
export type Quest = { id: string, stat: string, goal: number, coins: number, gems: number }

-- Shown one after another to new players: the whole loop in the first minute. `target` drives the guidance arrow.
local tutorial = {
	{ id = "t_pick", stat = "picked", goal = 1, coins = 10, gems = 0, target = "drop" },
	{ id = "t_place", stat = "placed", goal = 1, coins = 25, gems = 0, target = "drop" },
	{ id = "t_collect", stat = "collected", goal = 1, coins = 25, gems = 0, target = "collect" },
	{ id = "t_level", stat = "leveled", goal = 1, coins = 40, gems = 0, target = "level" },
	{ id = "t_fill", stat = "placed", goal = 5, coins = 150, gems = 5, target = "drop" },
	{ id = "t_land", stat = "expanded", goal = 1, coins = 200, gems = 10, target = "board" },
}

-- coins scale with the player's income: reward = max(coins, income * 60 * minutes)
local daily: { Quest & { minutes: number } } = {
	{ id = "d_pick", stat = "picked", goal = 15, coins = 150, gems = 3, minutes = 4 },
	{ id = "d_level", stat = "leveled", goal = 10, coins = 200, gems = 3, minutes = 5 },
	{ id = "d_rare", stat = "rares", goal = 3, coins = 200, gems = 3, minutes = 5 },
	{ id = "d_kudos", stat = "kudosGiven", goal = 2, coins = 100, gems = 3, minutes = 3 },
	{ id = "d_event", stat = "eventPoints", goal = 5, coins = 250, gems = 4, minutes = 6 },
	{ id = "d_steal", stat = "stealAttempts", goal = 1, coins = 150, gems = 3, minutes = 4 },
}

local weekly: { Quest & { minutes: number } } = {
	{ id = "w_pick", stat = "picked", goal = 120, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_discover", stat = "discovered", goal = 4, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_event", stat = "eventPoints", goal = 40, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_level", stat = "leveled", goal = 80, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_defend", stat = "defended", goal = 3, coins = 1500, gems = 15, minutes = 25 },
}

return { tutorial = tutorial, daily = daily, weekly = weekly, DAILY_COUNT = 3, WEEKLY_COUNT = 2 }
