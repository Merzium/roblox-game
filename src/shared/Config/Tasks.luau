--!strict
-- One small job at a time, always, right after the tutorial: done, paid on the spot, and the next one comes. Swapping is free.
-- `stat` is a lifetime counter. needs: what must be true to be offered. target: where the guidance arrow points.
export type Task = { id: string, stat: string, goals: { number }, minutes: number, needs: string?, target: string }

local list: { Task } = {
	{ id = "k_pick", stat = "picked", goals = { 4, 6, 8 }, minutes = 1.5, target = "drop" },
	{ id = "k_rare", stat = "rares", goals = { 1, 2, 3 }, minutes = 2, needs = "forest2", target = "drop" },
	{ id = "k_tame", stat = "tamed", goals = { 1, 2, 3 }, minutes = 2.5, target = "temper" },
	{ id = "k_chest", stat = "chests", goals = { 1, 2 }, minutes = 2, target = "chest" },
	{ id = "k_fragment", stat = "fragments", goals = { 1 }, minutes = 2.5, needs = "fragments", target = "fragment" },
	{ id = "k_trial", stat = "trials", goals = { 1 }, minutes = 3, target = "trial" },
	{ id = "k_level", stat = "leveled", goals = { 5, 8, 12 }, minutes = 1.5, target = "level" },
	{ id = "k_event", stat = "eventPoints", goals = { 3, 5 }, minutes = 2.5, needs = "event", target = "event" },
	{ id = "k_discover", stat = "discovered", goals = { 1 }, minutes = 3, needs = "undiscovered", target = "drop" },
}
local byId: { [string]: Task } = {}
for _, t in list do
	byId[t.id] = t
end

return {
	list = list,
	byId = byId,
	COINS = 100, -- least a task pays
	GEMS = 1,
	SWAP_COOLDOWN = 15,
	-- The gift of the day: choose one of three, all in plain sight. Nothing is lost by missing a day and there are no streaks.
	GIFTS = {
		{ id = "coins", minutes = 20, coins = 500 },
		{ id = "gems", gems = 12 },
		{ id = "charm", finds = 10, luck = 3 }, -- the next finds are 3 times as likely to be variants
	},
}
