--!strict
-- The 24 Wildlings. `source` says how the seed is obtained; prices come from the rarity.
-- `ability` is a key of Config/Abilities. Looks live in build/creatures (3D lane).
export type Species = {
	id: string,
	rarity: string,
	element: string, -- leaf | sun | frost | arcane
	biome: string, -- forest | desert | frost | secret
	source: string, -- shop | event | craft | rune
	ability: string,
	craft: { [string]: number }?, -- materials, only when source == "craft"
	event: string?, -- event id, only when source == "event"
}

local list: { Species } = {
	-- Forest
	{ id = "Mossbun", rarity = "Common", element = "leaf", biome = "forest", source = "shop", ability = "Nurturer" },
	{ id = "Pebblit", rarity = "Common", element = "arcane", biome = "forest", source = "shop", ability = "Guardian" },
	{ id = "Twigfox", rarity = "Uncommon", element = "leaf", biome = "forest", source = "shop", ability = "Swift" },
	{ id = "Puffcap", rarity = "Uncommon", element = "arcane", biome = "forest", source = "shop", ability = "Harvester" },
	{ id = "Honeyowl", rarity = "Rare", element = "sun", biome = "forest", source = "shop", ability = "Merchant" },
	{ id = "Bramblehog", rarity = "Rare", element = "leaf", biome = "forest", source = "shop", ability = "Guardian" },
	{ id = "Stagleaf", rarity = "Epic", element = "leaf", biome = "forest", source = "shop", ability = "Nurturer" },
	-- Desert
	{ id = "Dunepup", rarity = "Uncommon", element = "sun", biome = "desert", source = "shop", ability = "Harvester" },
	{ id = "Cactoad", rarity = "Uncommon", element = "leaf", biome = "desert", source = "shop", ability = "Guardian" },
	{ id = "Scarabit", rarity = "Rare", element = "sun", biome = "desert", source = "shop", ability = "Merchant" },
	{ id = "Lampamel", rarity = "Epic", element = "sun", biome = "desert", source = "shop", ability = "Harvester" },
	{ id = "Solphinx", rarity = "Legendary", element = "sun", biome = "desert", source = "shop", ability = "Merchant" },
	-- Frost
	{ id = "Frostkit", rarity = "Rare", element = "frost", biome = "frost", source = "shop", ability = "Swift" },
	{ id = "Pengleam", rarity = "Rare", element = "frost", biome = "frost", source = "shop", ability = "Harvester" },
	{ id = "Yetimp", rarity = "Epic", element = "frost", biome = "frost", source = "shop", ability = "Guardian" },
	{ id = "Glacielk", rarity = "Epic", element = "frost", biome = "frost", source = "shop", ability = "Nurturer" },
	{ id = "Auroraling", rarity = "Legendary", element = "frost", biome = "frost", source = "shop", ability = "Swift" },
	-- Events
	{ id = "Runewisp", rarity = "Epic", element = "arcane", biome = "secret", source = "event", event = "invasion", ability = "Merchant" },
	{ id = "Cometail", rarity = "Legendary", element = "arcane", biome = "secret", source = "event", event = "meteor", ability = "Swift" },
	{ id = "Eggolem", rarity = "Legendary", element = "leaf", biome = "secret", source = "event", event = "boss", ability = "Guardian" },
	-- Crafted at the ancient altar
	{ id = "Worldroot", rarity = "Mythic", element = "leaf", biome = "secret", source = "craft", ability = "Nurturer", craft = { amberSap = 40, sunstone = 15, frostCore = 15, starShard = 10 } },
	{ id = "Emberwyrm", rarity = "Mythic", element = "sun", biome = "secret", source = "craft", ability = "Harvester", craft = { amberSap = 15, sunstone = 40, frostCore = 15, starShard = 10 } },
	{ id = "Nebulynx", rarity = "Mythic", element = "arcane", biome = "secret", source = "craft", ability = "Merchant", craft = { amberSap = 15, sunstone = 15, frostCore = 40, starShard = 20 } },
	-- All three runes + a fed World Tree
	{ id = "Primordia", rarity = "Secret", element = "arcane", biome = "secret", source = "rune", ability = "Nurturer" },
}

local byId: { [string]: Species } = {}
for _, s in list do
	byId[s.id] = s
end

return { list = list, byId = byId }
