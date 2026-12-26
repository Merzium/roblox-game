--!strict
-- Coin upgrades. cost(level) = floor(base * mult^level), level = current level.
-- kind = the tree it belongs to. `rebirth` = needs that many rebirths. `resets` = a rebirth takes it back to 0.
export type Upgrade = { id: string, kind: string, base: number, mult: number, max: number, value: number, step: number, resets: boolean?, rebirth: number? }

local list: { Upgrade } = {
	{ id = "land", kind = "land", base = 500, mult = 30, max = 4, value = 6, step = 4, resets = true }, -- a new piece of land with 4 pedestals
	{ id = "hands", kind = "capacity", base = 3000, mult = 50, max = 3, value = 1, step = 1 }, -- objects carried at once
	{ id = "den", kind = "capacity", base = 500, mult = 3.2, max = 8, value = 12, step = 6 }, -- stored objects
	{ id = "tree", kind = "production", base = 200, mult = 1.65, max = 50, value = 1, step = 0.08, resets = true }, -- World Tree, multiplies everything
	{ id = "purse", kind = "production", base = 1500, mult = 8, max = 5, value = 1, step = 0.06, resets = true }, -- extra when collecting
	{ id = "collector", kind = "production", base = 15000, mult = 1, max = 1, value = 0, step = 1 }, -- auto-collect coins
	{ id = "prism", kind = "production", base = 5e7, mult = 2.5, max = 10, value = 1, step = 0.1, rebirth = 1 }, -- golden, crystal... earn more
	{ id = "shield", kind = "defence", base = 400, mult = 2.6, max = 6, value = 60, step = 15 }, -- shield seconds
	{ id = "alarm", kind = "defence", base = 500, mult = 2.8, max = 6, value = 0, step = 0.5 }, -- extra seconds to lift an object
	{ id = "fence", kind = "defence", base = 1200, mult = 6, max = 3, value = 0, step = 0.08 }, -- thieves leave slower
}

local byId: { [string]: Upgrade } = {}
for _, u in list do
	byId[u.id] = u
end

return { list = list, byId = byId, KINDS = { "land", "capacity", "production", "defence" } }
