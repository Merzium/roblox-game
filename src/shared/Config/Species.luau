--!strict
-- Every object that can be found, carried, placed and stolen. `zone` = where it appears (Config/Drops has the odds)
-- and the collection set it belongs to. `event` = only that event brings it. Looks live in build/creatures.
export type Species = { id: string, rarity: string, zone: string, event: string? }

local list: { Species } = {
	-- Plaza
	{ id = "Kettlebub", rarity = "Common", zone = "lobby" },
	{ id = "Bootsprout", rarity = "Common", zone = "lobby" },
	{ id = "Toastle", rarity = "Common", zone = "lobby" },
	{ id = "Coinkle", rarity = "Uncommon", zone = "lobby" },
	{ id = "Drumbug", rarity = "Uncommon", zone = "lobby" },
	{ id = "Gumglobe", rarity = "Rare", zone = "lobby" },
	{ id = "Clockodile", rarity = "Epic", zone = "lobby" },
	{ id = "Quackrown", rarity = "Legendary", zone = "lobby" },
	-- Forest
	{ id = "Mossbun", rarity = "Common", zone = "forest" },
	{ id = "Pebblit", rarity = "Common", zone = "forest" },
	{ id = "Lanternip", rarity = "Common", zone = "forest" },
	{ id = "Twigfox", rarity = "Uncommon", zone = "forest" },
	{ id = "Puffcap", rarity = "Uncommon", zone = "forest" },
	{ id = "Honeyowl", rarity = "Rare", zone = "forest" },
	{ id = "Bramblehog", rarity = "Rare", zone = "forest" },
	{ id = "Stagleaf", rarity = "Epic", zone = "forest" },
	-- Desert
	{ id = "Dunepup", rarity = "Uncommon", zone = "desert" },
	{ id = "Cactoad", rarity = "Uncommon", zone = "desert" },
	{ id = "Scarabit", rarity = "Rare", zone = "desert" },
	{ id = "Lampamel", rarity = "Epic", zone = "desert" },
	{ id = "Solphinx", rarity = "Legendary", zone = "desert" },
	{ id = "Magmuffin", rarity = "Mythic", zone = "desert" },
	-- Frost
	{ id = "Frostkit", rarity = "Rare", zone = "frost" },
	{ id = "Pengleam", rarity = "Rare", zone = "frost" },
	{ id = "Yetimp", rarity = "Epic", zone = "frost" },
	{ id = "Glacielk", rarity = "Epic", zone = "frost" },
	{ id = "Moonjar", rarity = "Epic", zone = "frost" },
	{ id = "Auroraling", rarity = "Legendary", zone = "frost" },
	{ id = "Nebulynx", rarity = "Mythic", zone = "frost" },
	-- Secret sanctuary (after the first rebirth)
	{ id = "Runewisp", rarity = "Epic", zone = "secret", event = "invasion" },
	{ id = "Cometail", rarity = "Legendary", zone = "secret", event = "meteor" },
	{ id = "Eggolem", rarity = "Legendary", zone = "secret", event = "boss" },
	{ id = "Worldroot", rarity = "Mythic", zone = "secret" },
	{ id = "Emberwyrm", rarity = "Mythic", zone = "secret" },
	{ id = "Voidonut", rarity = "Secret", zone = "secret" },
	{ id = "Primordia", rarity = "Secret", zone = "secret" },
}

local byId: { [string]: Species } = {}
for _, s in list do
	byId[s.id] = s
end

return { list = list, byId = byId }
