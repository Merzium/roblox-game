--!strict
-- Rarity ladder. `income` = coins/s at level 1, `steal` = seconds to lift one from a pedestal, `life` = seconds it stays on the map.
-- `color` = text, light and effects; `deep` = the dark end of its cards.
export type Rarity = { id: string, order: number, color: Color3, deep: Color3, income: number, steal: number, life: number }

local rgb = Color3.fromRGB
local list: { Rarity } = {
	{ id = "Common", order = 1, color = rgb(184, 188, 206), deep = rgb(58, 56, 78), income = 1, steal = 2.5, life = 80 },
	{ id = "Uncommon", order = 2, color = rgb(94, 214, 150), deep = rgb(20, 74, 66), income = 5, steal = 3, life = 90 },
	{ id = "Rare", order = 3, color = rgb(84, 160, 255), deep = rgb(26, 50, 122), income = 20, steal = 3.5, life = 100 },
	{ id = "Epic", order = 4, color = rgb(184, 112, 255), deep = rgb(66, 28, 122), income = 75, steal = 4, life = 110 },
	{ id = "Legendary", order = 5, color = rgb(255, 168, 44), deep = rgb(132, 54, 12), income = 250, steal = 5, life = 120 },
	{ id = "Mythic", order = 6, color = rgb(255, 98, 176), deep = rgb(118, 16, 84), income = 1000, steal = 6, life = 150 },
	{ id = "Divine", order = 7, color = rgb(255, 238, 176), deep = rgb(150, 104, 40), income = 2500, steal = 6.5, life = 160 },
	{ id = "Celestial", order = 8, color = rgb(118, 236, 255), deep = rgb(18, 62, 128), income = 5000, steal = 7, life = 170 },
	{ id = "Forbidden", order = 9, color = rgb(255, 48, 60), deep = rgb(48, 4, 16), income = 10000, steal = 7.5, life = 180 },
	{ id = "Secret", order = 10, color = rgb(244, 240, 255), deep = rgb(8, 6, 18), income = 25000, steal = 8, life = 200 },
}

local byId: { [string]: Rarity } = {}
for _, r in list do
	byId[r.id] = r
end

return { list = list, byId = byId }
