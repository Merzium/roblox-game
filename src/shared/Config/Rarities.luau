--!strict
-- Rarity ladder. `income` = coins/s at level 1, `steal` = seconds to lift one from a pedestal, `life` = seconds it stays on the map.
export type Rarity = { id: string, order: number, color: Color3, income: number, steal: number, life: number }

local list: { Rarity } = {
	{ id = "Common", order = 1, color = Color3.fromRGB(176, 190, 197), income = 1, steal = 2.5, life = 80 },
	{ id = "Uncommon", order = 2, color = Color3.fromRGB(102, 214, 94), income = 5, steal = 3, life = 90 },
	{ id = "Rare", order = 3, color = Color3.fromRGB(64, 156, 255), income = 20, steal = 3.5, life = 100 },
	{ id = "Epic", order = 4, color = Color3.fromRGB(178, 96, 255), income = 75, steal = 4, life = 110 },
	{ id = "Legendary", order = 5, color = Color3.fromRGB(255, 184, 46), income = 250, steal = 5, life = 120 },
	{ id = "Mythic", order = 6, color = Color3.fromRGB(255, 84, 112), income = 1000, steal = 6, life = 150 },
	{ id = "Secret", order = 7, color = Color3.fromRGB(92, 255, 232), income = 5000, steal = 7, life = 180 },
}

local byId: { [string]: Rarity } = {}
for _, r in list do
	byId[r.id] = r
end

return { list = list, byId = byId }
