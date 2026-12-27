--!strict
-- `stat` is a lifetime counter in profile.stats; progress is measured from the value at assignment.
export type Quest = { id: string, stat: string, goal: number, coins: number, gems: number }

-- Shown one after another to new players; each pays by itself when done. The first five fit in the first minute (level 2 and Dash
-- come with them), then the things there are to do besides carrying. `target` drives the guidance arrow, nil = nowhere to go.
-- Saved profiles hold the position in this list: a change of order needs a migration in ProfileSchema.
local tutorial: { Quest & { target: string? } } = {
	{ id = "t_pick", stat = "picked", goal = 1, coins = 10, gems = 0, target = "drop" },
	{ id = "t_place", stat = "placed", goal = 1, coins = 25, gems = 0, target = "drop" },
	{ id = "t_collect", stat = "collected", goal = 1, coins = 25, gems = 0, target = "collect" },
	{ id = "t_level", stat = "leveled", goal = 1, coins = 40, gems = 0, target = "level" },
	{ id = "t_dash", stat = "powers", goal = 1, coins = 40, gems = 0 },
	{ id = "t_chest", stat = "chests", goal = 1, coins = 60, gems = 2, target = "chest" },
	{ id = "t_tame", stat = "tamed", goal = 1, coins = 150, gems = 3, target = "temper" },
	{ id = "t_land", stat = "expanded", goal = 1, coins = 200, gems = 10, target = "board" },
}

-- coins scale with the player's income: reward = max(coins, income * 60 * minutes)
-- retired = no longer handed out, kept so that whoever still has one can finish it
type Timed = Quest & { minutes: number, retired: boolean? }
local daily: { Timed } = {
	{ id = "d_tame", stat = "tamed", goal = 4, coins = 200, gems = 4, minutes = 5 },
	{ id = "d_chest", stat = "chests", goal = 5, coins = 200, gems = 4, minutes = 5 },
	{ id = "d_trial", stat = "trials", goal = 2, coins = 200, gems = 4, minutes = 5 },
	{ id = "d_task", stat = "tasks", goal = 6, coins = 250, gems = 4, minutes = 6 },
	{ id = "d_level", stat = "leveled", goal = 10, coins = 200, gems = 3, minutes = 5 },
	{ id = "d_rare", stat = "rares", goal = 3, coins = 200, gems = 3, minutes = 5 },
	{ id = "d_kudos", stat = "kudosGiven", goal = 2, coins = 100, gems = 3, minutes = 3 },
	{ id = "d_event", stat = "eventPoints", goal = 5, coins = 250, gems = 4, minutes = 6 },
	{ id = "d_steal", stat = "stealAttempts", goal = 1, coins = 150, gems = 3, minutes = 4 },
	{ id = "d_pick", stat = "picked", goal = 15, coins = 150, gems = 3, minutes = 4, retired = true },
}

local weekly: { Timed } = {
	{ id = "w_tame", stat = "tamed", goal = 25, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_chest", stat = "chests", goal = 25, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_trial", stat = "trials", goal = 8, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_task", stat = "tasks", goal = 30, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_event", stat = "eventPoints", goal = 40, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_level", stat = "leveled", goal = 80, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_defend", stat = "defended", goal = 3, coins = 1500, gems = 15, minutes = 25 },
	{ id = "w_pick", stat = "picked", goal = 120, coins = 1500, gems = 15, minutes = 25, retired = true },
	{ id = "w_discover", stat = "discovered", goal = 4, coins = 1500, gems = 15, minutes = 25, retired = true },
}

return { tutorial = tutorial, daily = daily, weekly = weekly, DAILY_COUNT = 3, WEEKLY_COUNT = 2 }
