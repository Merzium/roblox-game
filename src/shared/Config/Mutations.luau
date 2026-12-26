--!strict
-- Variants: rolled when an object appears on the map, never sold for Robux. The Codex shows these odds.
export type Mutation = { id: string, chance: number, income: number, color: Color3, scale: number }

local list: { Mutation } = {
	{ id = "none", chance = 0, income = 1, color = Color3.fromRGB(255, 255, 255), scale = 1 },
	{ id = "golden", chance = 0.05, income = 2, color = Color3.fromRGB(255, 208, 58), scale = 1 },
	{ id = "crystal", chance = 0.025, income = 2.5, color = Color3.fromRGB(140, 236, 255), scale = 1 },
	{ id = "electric", chance = 0.015, income = 3, color = Color3.fromRGB(110, 150, 255), scale = 1 },
	{ id = "dark", chance = 0.008, income = 4, color = Color3.fromRGB(126, 60, 190), scale = 1.05 },
	{ id = "mutant", chance = 0.005, income = 5, color = Color3.fromRGB(150, 255, 60), scale = 1.3 },
	{ id = "rainbow", chance = 0.002, income = 8, color = Color3.fromRGB(255, 130, 220), scale = 1.1 },
}

local byId: { [string]: Mutation } = {}
for _, m in list do
	byId[m.id] = m
end

-- roll in [0, 1); luck multiplies every chance (events)
local function roll(r: number, luck: number?): string
	for i = #list, 2, -1 do
		r -= list[i].chance * (luck or 1)
		if r < 0 then
			return list[i].id
		end
	end
	return "none"
end

return { list = list, byId = byId, roll = roll }
