--!strict
-- Rolled once when a seed is planted, never sold for Robux. The Codex UI shows these odds.
export type Mutation = { id: string, chance: number, income: number, color: Color3, scale: number }

local list: { Mutation } = {
	{ id = "none", chance = 0, income = 1, color = Color3.fromRGB(255, 255, 255), scale = 1 },
	{ id = "giant", chance = 0.03, income = 1.4, color = Color3.fromRGB(255, 160, 90), scale = 1.35 },
	{ id = "golden", chance = 0.015, income = 2, color = Color3.fromRGB(255, 208, 58), scale = 1 },
	{ id = "storm", chance = 0.008, income = 2.5, color = Color3.fromRGB(110, 150, 255), scale = 1 },
	{ id = "starlit", chance = 0.003, income = 4, color = Color3.fromRGB(220, 130, 255), scale = 1.1 },
}

local byId: { [string]: Mutation } = {}
for _, m in list do
	byId[m.id] = m
end

return { list = list, byId = byId }
