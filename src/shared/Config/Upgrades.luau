--!strict
-- Coin upgrades. cost(level) = floor(base * mult^level), level = current level.
export type Upgrade = { id: string, base: number, mult: number, max: number, value: number, step: number }

local list: { Upgrade } = {
	{ id = "slots", base = 200, mult = 7, max = 8, value = 4, step = 1 }, -- active nests
	{ id = "tree", base = 150, mult = 1.55, max = 50, value = 1, step = 0.08 }, -- World Tree, income multiplier
	{ id = "backpack", base = 80, mult = 2.4, max = 10, value = 60, step = 40 }, -- item capacity (total)
	{ id = "gloves", base = 400, mult = 5, max = 8, value = 1, step = 0.25 }, -- items per gather
	{ id = "den", base = 1000, mult = 3.5, max = 6, value = 24, step = 8 }, -- stored Wildlings
	{ id = "shield", base = 400, mult = 2.6, max = 6, value = 60, step = 15 }, -- shield seconds
	{ id = "alarm", base = 500, mult = 2.8, max = 6, value = 0, step = 0.5 }, -- extra steal seconds
	{ id = "collector", base = 6000, mult = 1, max = 1, value = 0, step = 1 }, -- auto-collect coins
	{ id = "feeder", base = 20000, mult = 6, max = 3, value = 0, step = 1 }, -- auto-feed, N nests per tick
}

local byId: { [string]: Upgrade } = {}
for _, u in list do
	byId[u.id] = u
end

return { list = list, byId = byId }
