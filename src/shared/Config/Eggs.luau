--!strict
-- Wild eggs lying in the biomes. Every player sees and picks their own, so nobody can take yours.
-- Weights per area add up to 100 and are the published odds (Codex). Eggs are free: never tie these odds to Robux.
local Rarities = require(script.Parent.Rarities)
local Species = require(script.Parent.Species)

export type Row = { id: string, weight: number }

local byArea: { [string]: { Row } } = {
	forest = { { id = "Mossbun", weight = 46 }, { id = "Pebblit", weight = 42 }, { id = "Twigfox", weight = 12 } },
	forest2 = { { id = "Pebblit", weight = 38 }, { id = "Twigfox", weight = 32 }, { id = "Puffcap", weight = 28 }, { id = "Honeyowl", weight = 2 } },
	forest3 = { { id = "Puffcap", weight = 48 }, { id = "Twigfox", weight = 43.8 }, { id = "Bramblehog", weight = 4 }, { id = "Honeyowl", weight = 4 }, { id = "Stagleaf", weight = 0.2 } },
	desert = { { id = "Cactoad", weight = 47 }, { id = "Dunepup", weight = 45 }, { id = "Scarabit", weight = 8 } },
	desert2 = { { id = "Cactoad", weight = 42 }, { id = "Dunepup", weight = 41 }, { id = "Scarabit", weight = 16 }, { id = "Lampamel", weight = 1 } },
	desert3 = { { id = "Cactoad", weight = 57 }, { id = "Scarabit", weight = 40 }, { id = "Lampamel", weight = 2.8 }, { id = "Solphinx", weight = 0.2 } },
	frost = { { id = "Frostkit", weight = 48 }, { id = "Pengleam", weight = 48 }, { id = "Yetimp", weight = 4 } },
	frost2 = { { id = "Pengleam", weight = 46 }, { id = "Frostkit", weight = 41.6 }, { id = "Yetimp", weight = 6 }, { id = "Glacielk", weight = 6 }, { id = "Auroraling", weight = 0.4 } },
	frost3 = { { id = "Frostkit", weight = 39 }, { id = "Pengleam", weight = 39 }, { id = "Glacielk", weight = 11 }, { id = "Yetimp", weight = 10 }, { id = "Auroraling", weight = 1 } },
}

local Eggs = {
	byArea = byArea,
	PER_AREA = 5, -- eggs waiting at once in each area
	RESPAWN = 45, -- seconds until a picked egg is replaced by a new one somewhere else in its area
	RANGE = 14, -- server limit; the client picks at 7
	SELL = { Common = 5, Uncommon = 15, Rare = 60, Epic = 300, Legendary = 2000 } :: { [string]: number }, -- others are not for sale
}

-- roll in [0, 1)
function Eggs.roll(area: string, roll: number): string
	local rows = byArea[area]
	local left = roll * 100
	for _, row in rows do
		left -= row.weight
		if left < 0 then
			return row.id
		end
	end
	return rows[1].id
end

function Eggs.price(species: string): number?
	return Eggs.SELL[Rarities.byId[Species.byId[species].rarity].id]
end

-- The area where a species is most common, and its odds there.
function Eggs.best(species: string): (string?, number)
	local best, weight = nil :: string?, 0
	for area, rows in byArea do
		for _, row in rows do
			if row.id == species and row.weight > weight then
				best, weight = area, row.weight
			end
		end
	end
	return best, weight
end

return Eggs
