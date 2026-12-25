--!strict
-- Gatherable nodes placed in the map (tag "ResourceNode", attribute Kind). Cooldown is per player.
export type Node = { id: string, cooldown: number, loot: { { item: string, min: number, max: number, chance: number } } }

local byId: { [string]: Node } = {
	berryBush = { id = "berryBush", cooldown = 25, loot = { { item = "berry", min = 2, max = 4, chance = 1 }, { item = "amberSap", min = 1, max = 1, chance = 0.2 } } },
	glowcapPatch = { id = "glowcapPatch", cooldown = 35, loot = { { item = "glowcap", min = 1, max = 3, chance = 1 }, { item = "amberSap", min = 1, max = 1, chance = 0.25 } } },
	honeyTree = { id = "honeyTree", cooldown = 60, loot = { { item = "honeymelon", min = 1, max = 2, chance = 1 }, { item = "amberSap", min = 1, max = 3, chance = 0.7 } } },
	sunfruitPalm = { id = "sunfruitPalm", cooldown = 30, loot = { { item = "sunfruit", min = 1, max = 3, chance = 1 }, { item = "sunstone", min = 1, max = 1, chance = 0.15 } } },
	emberVent = { id = "emberVent", cooldown = 60, loot = { { item = "emberpepper", min = 1, max = 2, chance = 1 }, { item = "sunstone", min = 1, max = 2, chance = 0.5 } } },
	frostplumTree = { id = "frostplumTree", cooldown = 35, loot = { { item = "frostplum", min = 1, max = 3, chance = 1 }, { item = "frostCore", min = 1, max = 1, chance = 0.15 } } },
	iceGeode = { id = "iceGeode", cooldown = 70, loot = { { item = "icelily", min = 1, max = 2, chance = 1 }, { item = "frostCore", min = 1, max = 2, chance = 0.5 } } },
	starCrystal = { id = "starCrystal", cooldown = 90, loot = { { item = "starfruit", min = 1, max = 2, chance = 1 }, { item = "starShard", min = 1, max = 1, chance = 0.35 } } },
}

-- Chance that gathering also turns up a wild seed (free, so random is fine). Rarity by biome.
local WILD_SEED_CHANCE = 0.02

return { byId = byId, WILD_SEED_CHANCE = WILD_SEED_CHANCE }
