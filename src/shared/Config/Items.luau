--!strict
-- Foods (growth + diet affinity) and evolution materials. Both live in profile.items.
export type Item = { id: string, kind: string, element: string?, growth: number?, biome: string, rarity: string, sell: number, color: Color3 }

local list: { Item } = {
	{ id = "berry", kind = "food", element = "leaf", growth = 6, biome = "forest", rarity = "Common", sell = 2, color = Color3.fromRGB(232, 62, 88) },
	{ id = "glowcap", kind = "food", element = "arcane", growth = 10, biome = "forest", rarity = "Uncommon", sell = 5, color = Color3.fromRGB(162, 98, 255) },
	{ id = "honeymelon", kind = "food", element = "leaf", growth = 24, biome = "forest", rarity = "Rare", sell = 14, color = Color3.fromRGB(150, 224, 72) },
	{ id = "sunfruit", kind = "food", element = "sun", growth = 18, biome = "desert", rarity = "Common", sell = 9, color = Color3.fromRGB(255, 176, 38) },
	{ id = "emberpepper", kind = "food", element = "sun", growth = 45, biome = "desert", rarity = "Rare", sell = 28, color = Color3.fromRGB(255, 92, 40) },
	{ id = "frostplum", kind = "food", element = "frost", growth = 40, biome = "frost", rarity = "Common", sell = 24, color = Color3.fromRGB(98, 178, 255) },
	{ id = "icelily", kind = "food", element = "frost", growth = 90, biome = "frost", rarity = "Rare", sell = 60, color = Color3.fromRGB(190, 244, 255) },
	{ id = "starfruit", kind = "food", element = "arcane", growth = 150, biome = "secret", rarity = "Epic", sell = 110, color = Color3.fromRGB(255, 122, 230) },

	{ id = "amberSap", kind = "material", biome = "forest", rarity = "Uncommon", sell = 12, color = Color3.fromRGB(255, 170, 60) },
	{ id = "sunstone", kind = "material", biome = "desert", rarity = "Rare", sell = 60, color = Color3.fromRGB(255, 214, 82) },
	{ id = "frostCore", kind = "material", biome = "frost", rarity = "Rare", sell = 160, color = Color3.fromRGB(116, 220, 255) },
	{ id = "starShard", kind = "material", biome = "secret", rarity = "Epic", sell = 300, color = Color3.fromRGB(204, 130, 255) },
}

local byId: { [string]: Item } = {}
for _, i in list do
	byId[i.id] = i
end

return { list = list, byId = byId }
