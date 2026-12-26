--!strict
-- Robux catalogue. robloxId = 0 means "not created yet": the shop hides the buy button.
-- Fill the ids after creating them in the Creator Dashboard (docs/LAUNCH.md).
-- House rules: fixed contents only (no paid randomness), nothing that affects stealing.
local passes = {
	{ key = "vip", robloxId = 0, robux = 249 }, -- name tag, royal trail, +8 storage
	{ key = "den", robloxId = 0, robux = 149 }, -- +24 storage, not pedestals
	{ key = "themes", robloxId = 0, robux = 199 }, -- sakura, autumn, infernal and celestial island themes
	{ key = "effects", robloxId = 0, robux = 149 }, -- firefly + comet auras, storm + rift arrivals
	{ key = "decor", robloxId = 0, robux = 99 }, -- portal, statue and orrery
	{ key = "looks", robloxId = 0, robux = 299, includes = { "themes", "effects", "decor" } }, -- those three together (447 apart)
}

local products = {
	{ key = "fireworks", robloxId = 0, robux = 15, fireworks = true }, -- server-wide show, cosmetic
	-- gems only buy cosmetics (ShopService.BuyCosmetic) and are also earned by playing
	{ key = "gems1", robloxId = 0, robux = 49, gems = 150 },
	{ key = "gems2", robloxId = 0, robux = 129, gems = 450 },
	{ key = "gems3", robloxId = 0, robux = 249, gems = 1000 },
}

local passByKey, productByKey = {}, {}
for _, p in passes do
	passByKey[p.key] = p
end
for _, p in products do
	productByKey[p.key] = p
end

return { passes = passes, products = products, passByKey = passByKey, productByKey = productByKey, VIP_DEN = 8, DEN_PASS = 24 }
