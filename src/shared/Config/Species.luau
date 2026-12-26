--!strict
-- Every entity that can be found, carried, placed and stolen. `zone` = where it appears (Config/Drops has the odds)
-- and the collection it belongs to. `origin` = what it is made of (Config/Origins).
-- `event` = only that event brings it. Looks live in build/creatures.
export type Species = { id: string, rarity: string, zone: string, origin: string, event: string? }

local function group(zone: string, rows: { { any } }): { Species }
	local out = {}
	for i, r in rows do
		out[i] = { id = r[1], rarity = r[2], zone = zone, origin = r[3], event = r[4] }
	end
	return out
end

local list: { Species } = {}
for _, rows in
	{
		group("lobby", {
			{ "Cinderhusk", "Common", "infernal" },
			{ "Candlewight", "Common", "nightmare" },
			{ "Murmur", "Common", "nightmare" },
			{ "Keywarden", "Uncommon", "void" },
			{ "Tether", "Uncommon", "void" },
			{ "BellPenitent", "Rare", "ancient" },
			{ "BloodMoon", "Epic", "infernal" },
			{ "Watcher", "Legendary", "void" },
		}),
		group("forest", {
			{ "Rootshade", "Common", "ancient" },
			{ "Menhir", "Common", "ancient" },
			{ "LanternWidow", "Common", "nightmare" },
			{ "Idol", "Uncommon", "ancient" },
			{ "Weeper", "Uncommon", "nightmare" },
			{ "Thornmaw", "Rare", "nightmare" },
			{ "VeilOracle", "Rare", "celestial" },
			{ "AbyssWalker", "Epic", "void" },
			{ "HollowRegent", "Legendary", "ancient" },
		}),
		group("desert", {
			{ "Emberscribe", "Uncommon", "infernal" },
			{ "Shackle", "Uncommon", "infernal" },
			{ "FurnaceSaint", "Rare", "machine" },
			{ "ObsidianTwins", "Rare", "infernal" },
			{ "GlitchDemon", "Epic", "machine" },
			{ "PyreJudge", "Legendary", "infernal" },
			{ "FallenSeraph", "Mythic", "infernal" },
			{ "CinderThrone", "Divine", "infernal" },
		}),
		group("frost", {
			{ "HaloNovice", "Rare", "celestial" },
			{ "GlassChoir", "Rare", "celestial" },
			{ "Astrolabe", "Epic", "machine" },
			{ "StarShepherd", "Epic", "celestial" },
			{ "HollowMirror", "Epic", "nightmare" },
			{ "VoidAngel", "Legendary", "void" },
			{ "Seraph09", "Legendary", "machine" },
			{ "FateLoom", "Mythic", "nightmare" },
			{ "DawnWheel", "Divine", "celestial" },
		}),
		-- Beyond the rift (after the first rebirth)
		group("secret", {
			{ "Unmade", "Epic", "void", "invasion" },
			{ "CometHeart", "Legendary", "celestial", "meteor" },
			{ "TitanHand", "Legendary", "machine", "boss" },
			{ "ForgottenGod", "Mythic", "ancient" },
			{ "Paradox", "Mythic", "void" },
			{ "Eclipse", "Celestial", "celestial" },
			{ "CrownEngine", "Celestial", "machine" },
			{ "Nameless", "Forbidden", "nightmare" },
			{ "LastDoor", "Forbidden", "ancient" },
			{ "Zero", "Secret", "void" },
			{ "FirstDream", "Secret", "nightmare" },
		}),
	}
do
	table.move(rows, 1, #rows, #list + 1, list)
end

local byId: { [string]: Species } = {}
for _, s in list do
	byId[s.id] = s
end

return { list = list, byId = byId }
