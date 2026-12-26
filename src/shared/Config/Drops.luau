--!strict
-- Objects appearing on the shared map. The rows are the published odds in percent (they add up to 100): never tie them to Robux.
-- A rarity is rolled first, then any object of that rarity from the zone; when the zone has none, from the whole map.
local Species = require(script.Parent.Species)
local Rarities = require(script.Parent.Rarities)

export type Odds = { [string]: number }

local byArea: { [string]: Odds } = {
	lobby = { Common = 74, Uncommon = 22, Rare = 3.5, Epic = 0.45, Legendary = 0.05 },
	forest = { Common = 54, Uncommon = 39, Rare = 6.6, Epic = 0.4 },
	forest2 = { Common = 25, Uncommon = 58, Rare = 15.6, Epic = 1.4 },
	forest3 = { Uncommon = 65, Rare = 31, Epic = 3.9, Legendary = 0.1 },
	desert = { Uncommon = 34, Rare = 58, Epic = 7.7, Legendary = 0.3 },
	desert2 = { Rare = 80, Epic = 19, Legendary = 1 },
	desert3 = { Rare = 56, Epic = 39.9, Legendary = 3.9, Mythic = 0.18, Divine = 0.02 },
	frost = { Rare = 34, Epic = 60, Legendary = 5.8, Mythic = 0.2 },
	frost2 = { Epic = 82, Legendary = 17.4, Mythic = 0.6 },
	frost3 = { Epic = 60, Legendary = 36, Mythic = 3.4, Divine = 0.5, Celestial = 0.08, Forbidden = 0.015, Secret = 0.005 },
	secret = { Legendary = 70, Mythic = 24, Divine = 4.5, Celestial = 1.2, Forbidden = 0.25, Secret = 0.05 },
	-- what events leave behind
	rain = { Uncommon = 60, Rare = 33, Epic = 6.5, Legendary = 0.5 },
	meteor = { Rare = 70, Epic = 27, Legendary = 3 },
	invasion = { Uncommon = 45, Rare = 45, Epic = 9.5, Legendary = 0.5 },
	boss = { Rare = 54.5, Epic = 38, Legendary = 6.9, Mythic = 0.5, Divine = 0.1 },
	apparition = { Legendary = 84, Mythic = 13, Divine = 2.3, Celestial = 0.55, Forbidden = 0.1, Secret = 0.05 },
}

local Drops = {
	byArea = byArea,
	PER_AREA = 6, -- objects waiting at once
	IN_LOBBY = 14,
	EVERY = 3, -- seconds between two appearances in one area
	EVENT_SPECIES = 0.12, -- chance that an event drop is the event's own object
	BROADCAST = 5, -- from this rarity order on, the whole server is told
}

local function pool(rarity: string, zone: string?): { string }
	local out = {}
	for _, s in Species.list do
		if s.rarity == rarity and not s.event and (not zone or s.zone == zone) then
			table.insert(out, s.id)
		end
	end
	return out
end

-- Everything one area can bring, commonest first: the rarity, its chance in percent and the objects that share it.
function Drops.odds(area: string, zone: string): { { rarity: string, percent: number, species: { string } } }
	local out = {}
	for _, r in Rarities.list do
		local percent = byArea[area][r.id]
		if percent then
			local own = pool(r.id, zone)
			table.insert(out, { rarity = r.id, percent = percent, species = if #own > 0 then own else pool(r.id) })
		end
	end
	return out
end

-- a and b in [0, 1)
function Drops.roll(area: string, zone: string, a: number, b: number): string
	local left, rarity = a * 100, nil :: string?
	for _, r in Rarities.list do
		left -= byArea[area][r.id] or 0
		if left < 0 and not rarity then
			rarity = r.id
		end
	end
	local found = pool(rarity or "Common", zone)
	if #found == 0 then
		found = pool(rarity or "Common")
	end
	return found[math.floor(b * #found) + 1]
end

return Drops
