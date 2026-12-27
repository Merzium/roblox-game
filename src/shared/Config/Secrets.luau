--!strict
-- Things hidden around the map: chests that everybody can find (they move after being opened), and memories: fixed places,
-- found once per player and for ever.
export type Chest = { id: string, minutes: number, coins: number, gems: number, weight: number, mesh: string }

local chests: { Chest } = {
	-- pays max(coins, `minutes` of the finder's income); what is inside is always the same: no luck involved
	{ id = "old", minutes = 1.5, coins = 120, gems = 0, weight = 70, mesh = "ChestOld" },
	{ id = "gilded", minutes = 4, coins = 600, gems = 2, weight = 25, mesh = "ChestGilded" },
	{ id = "ancient", minutes = 10, coins = 3000, gems = 8, weight = 5, mesh = "ChestAncient" },
}
local byId: { [string]: Chest } = {}
local order: { [string]: number } = {}
for i, c in chests do
	byId[c.id] = c
	order[c.id] = i
end

return {
	chests = chests,
	byId = byId,
	order = order,
	PER_ZONE = 3, -- chests waiting at once in each zone
	EVERY = 40, -- seconds until an opened one appears somewhere else in the zone
	REACH = 12,
	-- memories: attribute FragmentId = "<zone><1..n>" on parts tagged Fragment
	FRAGMENTS = { lobby = 5, forest = 6, desert = 6, frost = 6 } :: { [string]: number },
	FRAGMENT_ZONES = { "lobby", "forest", "desert", "frost" },
	FRAGMENT_BONUS = 0.05, -- plot income for each zone with every memory found
	FRAGMENT_GEMS = 5,
	SET_GEMS = 40,
}
