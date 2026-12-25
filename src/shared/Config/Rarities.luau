--!strict
-- Rarity ladder. `income` = coins/s of an adult, `growth` = growth points per stage step.
export type Rarity = { id: string, order: number, color: Color3, income: number, growth: number, seedPrice: number, steal: number }

local list: { Rarity } = {
	{ id = "Common", order = 1, color = Color3.fromRGB(176, 190, 197), income = 1, growth = 40, seedPrice = 40, steal = 2.5 },
	{ id = "Uncommon", order = 2, color = Color3.fromRGB(102, 214, 94), income = 3, growth = 150, seedPrice = 350, steal = 3 },
	{ id = "Rare", order = 3, color = Color3.fromRGB(64, 156, 255), income = 9, growth = 520, seedPrice = 4000, steal = 3.5 },
	{ id = "Epic", order = 4, color = Color3.fromRGB(178, 96, 255), income = 26, growth = 2200, seedPrice = 50000, steal = 4 },
	{ id = "Legendary", order = 5, color = Color3.fromRGB(255, 184, 46), income = 80, growth = 11000, seedPrice = 1200000, steal = 5 },
	{ id = "Mythic", order = 6, color = Color3.fromRGB(255, 84, 112), income = 240, growth = 24000, seedPrice = 0, steal = 6 },
	{ id = "Secret", order = 7, color = Color3.fromRGB(92, 255, 232), income = 600, growth = 60000, seedPrice = 0, steal = 7 },
}

local byId: { [string]: Rarity } = {}
for _, r in list do
	byId[r.id] = r
end

return { list = list, byId = byId }
