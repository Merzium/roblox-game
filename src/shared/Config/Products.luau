--!strict
-- Robux catalogue. robloxId = 0 means "not created yet": the shop hides the buy button.
-- Fill the ids after creating them in the Creator Dashboard (docs/LAUNCH.md).
-- House rules: fixed contents only (no paid randomness), nothing that affects stealing.
local passes = {
	{ key = "vip", robloxId = 0, robux = 249 }, -- name tag, royal trail, +8 den space
	{ key = "den", robloxId = 0, robux = 149 }, -- +24 den space (storage, not active nests)
	{ key = "themes", robloxId = 0, robux = 199 }, -- sakura + autumn island themes
	{ key = "effects", robloxId = 0, robux = 149 }, -- firefly + comet auras
	{ key = "decor", robloxId = 0, robux = 99 }, -- statue + windmill
}

local products = {
	{ key = "basket_small", robloxId = 0, robux = 25, items = { berry = 40, glowcap = 15 } },
	{ key = "basket_large", robloxId = 0, robux = 79, items = { honeymelon = 30, sunfruit = 40, frostplum = 25 } },
	{ key = "sap_crate", robloxId = 0, robux = 49, items = { amberSap = 20, sunstone = 4 } },
	{ key = "fireworks", robloxId = 0, robux = 15, fireworks = true }, -- server-wide show, cosmetic
}

local passByKey, productByKey = {}, {}
for _, p in passes do
	passByKey[p.key] = p
end
for _, p in products do
	productByKey[p.key] = p
end

return { passes = passes, products = products, passByKey = passByKey, productByKey = productByKey, VIP_DEN = 8, DEN_PASS = 24 }
