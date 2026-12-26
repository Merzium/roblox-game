--!strict
-- Names used by every system. Object names are the same in both languages.
local out: { [string]: { es: string, en: string } } = {
	rarity_Common = { es = "Común", en = "Common" },
	rarity_Uncommon = { es = "Poco común", en = "Uncommon" },
	rarity_Rare = { es = "Raro", en = "Rare" },
	rarity_Epic = { es = "Épico", en = "Epic" },
	rarity_Legendary = { es = "Legendario", en = "Legendary" },
	rarity_Mythic = { es = "Mítico", en = "Mythic" },
	rarity_Secret = { es = "Secreto", en = "Secret" },
	mutation_none = { es = "Normal", en = "Plain" },
	mutation_golden = { es = "Dorado", en = "Golden" },
	mutation_crystal = { es = "Cristalino", en = "Crystal" },
	mutation_electric = { es = "Eléctrico", en = "Electric" },
	mutation_dark = { es = "Oscuro", en = "Dark" },
	mutation_mutant = { es = "Mutado", en = "Mutant" },
	mutation_rainbow = { es = "Arcoíris", en = "Rainbow" },
	biome_lobby = { es = "Plaza Central", en = "Central Plaza" },
	biome_home = { es = "Mi parcela", en = "My plot" },
	biome_forest = { es = "Bosque Susurrante", en = "Whispering Woods" },
	biome_forest2 = { es = "Claro de las Setas", en = "Mushroom Glade" },
	biome_forest3 = { es = "Bosque Profundo", en = "Deep Woods" },
	biome_desert2 = { es = "Dunas Altas", en = "High Dunes" },
	biome_desert3 = { es = "Templo del Sol", en = "Sun Temple" },
	biome_frost2 = { es = "Lago Helado", en = "Frozen Lake" },
	biome_frost3 = { es = "Pico Nevado", en = "Snowy Peak" },
	biome_desert = { es = "Ruinas del Sol", en = "Sun Ruins" },
	biome_frost = { es = "Cumbres de Cristal", en = "Crystal Peaks" },
	biome_arena = { es = "Círculo Astral", en = "Astral Circle" },
	biome_secret = { es = "Santuario Olvidado", en = "Forgotten Sanctuary" },
}

for _, s in require(script.Parent.Parent.Config.Species).list do
	out["species_" .. s.id] = { es = s.id, en = s.id }
end

return out
