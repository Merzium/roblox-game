-- Pure rules: income, levels, upgrades, rebirth, locale coverage, config integrity.
local H = require("./harness")
H.boot()
local S = H.game:GetService("ReplicatedStorage").Shared
local function cfg(n) return H.require(S.Config[n]) end
local Economy, Format, Locale = H.require(S.Logic.Economy), H.require(S.Format), H.require(S.Locale)
local Species, Rarities, Mutations, Balance, World = cfg("Species"), cfg("Rarities"), cfg("Mutations"), cfg("Balance"), cfg("World")
local function object(species, level, mutation, echo) return { uid = "u", species = species, level = level or 1, mutation = mutation or "none", locked = false, echo = echo == true } end
local NONE = { tree = 0, prism = 0, rebirths = 0, sets = 0, friend = false, event = 1 }
local function with(change) local b = table.clone(NONE) for k, v in change do b[k] = v end return b end
local function near(a, b, msg) if math.abs(a - b) > 1e-9 * math.max(1, math.abs(b)) then error(`{msg or "near"}: expected {b}, got {a}`, 2) end end

H.test("income per rarity is the one of the design", function()
	local want = { Common = 1, Uncommon = 5, Rare = 20, Epic = 75, Legendary = 250, Mythic = 1000, Divine = 2500, Celestial = 5000, Forbidden = 10000, Secret = 25000 }
	local seen = {}
	for _, s in Species.list do
		H.eq(Economy.objectIncome(object(s.id)), want[s.rarity], s.id)
		seen[s.rarity] = true
	end
	for rarity in want do assert(seen[rarity], "nothing is " .. rarity) end
end)
H.test("levels, variants, echoes and boosts multiply", function()
	near(Economy.objectIncome(object("Rootshade", 25)), 1 + 24 * Balance.LEVEL_INCOME)
	near(Economy.objectIncome(object("Rootshade", 1, "rainbow")), 8)
	near(Economy.objectIncome(object("Rootshade", 1, "rainbow"), 5), 8 * 1.5)
	near(Economy.objectIncome(object("Rootshade"), 5), 1, "the prism only helps variants")
	near(Economy.objectIncome(object("Rootshade", 1, "none", true)), Balance.ECHO_INCOME)
	local list = { object("Rootshade"), object("Thornmaw") }
	near(Economy.plotIncome(list, NONE), 21)
	near(Economy.plotIncome(list, with({ tree = 50 })), 21 * 5)
	near(Economy.plotIncome(list, with({ rebirths = 2, event = 2 })), 21 * 2 * 2)
	near(Economy.plotIncome(list, with({ sets = 1, friend = true })), 21 * 1.2)
	H.eq(Economy.plotIncome({}, NONE), 0)
end)
H.test("a level always costs more than the last and always pays back", function()
	for _, s in Species.list do
		local last = 0
		for level = 1, Balance.LEVEL_MAX - 1 do
			local cost = Economy.levelCost(object(s.id, level))
			assert(cost > last, s.id) last = cost
		end
		H.eq(Economy.levelCost(object(s.id, Balance.LEVEL_MAX)), nil)
	end
	H.eq(Economy.stage(1), 1) H.eq(Economy.stage(4), 1) H.eq(Economy.stage(5), 2) H.eq(Economy.stage(24), 3) H.eq(Economy.stage(25), 4)
end)
H.test("pedestals open with land and rebirths", function()
	local function open(land, rebirths) local n = 0 for i = 0, Economy.SLOTS + 1 do n += if Economy.slotOpen(i, land, rebirths) then 1 else 0 end return n end
	H.eq(open(0, 0), 6) H.eq(open(1, 0), 10) H.eq(open(4, 0), 22) H.eq(open(4, 1), 23) H.eq(open(4, 9), 24) H.eq(Economy.SLOTS, 24)
	assert(not Economy.slotOpen(24, 4, 1))
end)
H.test("collection sets", function()
	local codex = {}
	H.eq((Economy.set(codex, "lobby")), 0)
	for _, s in Species.list do if s.zone == "lobby" then codex[s.id .. ":none"] = true end end
	local found, total = Economy.set(codex, "lobby")
	H.eq(found, total) H.eq(Economy.sets(codex), 1)
	local sum = 0
	for _, zone in Economy.ZONES do sum += select(2, Economy.set(codex, zone)) end
	H.eq(sum, #Species.list, "every object belongs to a set")
end)
H.test("upgrade and rebirth costs rise and end", function()
	assert(Economy.upgradeCost("tree", 1) > Economy.upgradeCost("tree", 0))
	H.eq(Economy.upgradeCost("collector", 1), nil)
	H.eq(Economy.upgradeValue("land", 99), 22)
	assert(Economy.rebirthCost(1) > Economy.rebirthCost(0))
	H.eq(Economy.rebirthCost(Balance.REBIRTH_MAX), nil)
	assert(Balance.STEAL_CARRY_SPEED - Economy.upgradeValue("fence", 99) > 0.4, "a thief can always walk")
	assert(Economy.carrySpeed({ "Zero" }) >= 0.75)
end)
H.test("number format truncates", function()
	H.eq(Format.number(999.9), "999")
	H.eq(Format.number(1239), "1.23K")
	H.eq(Format.number(1000), "1.00K")
	H.eq(Format.number(999999), "999K")
	H.eq(Format.number(1e6), "1.00M")
	H.eq(Format.time(3661), "1:01:01")
end)
H.test("configs reference things that exist", function()
	local rarest = {}
	for _, s in Species.list do
		assert(Rarities.byId[s.rarity], s.id)
		assert(table.find(Economy.ZONES, s.zone), s.id)
		rarest[s.zone] = math.max(rarest[s.zone] or 0, Rarities.byId[s.rarity].order)
	end
	H.eq(#Species.list, 45)
	assert(Species.byId[Balance.STARTER_SPECIES])
	H.eq(#Balance.STAGE_LEVELS, #Balance.STAGE_SCALE)
	local Schema = H.require(H.game:GetService("ServerScriptService").Server.ProfileSchema)
	for _, group in { cfg("Quests").tutorial, cfg("Quests").daily, cfg("Quests").weekly, cfg("Achievements") } do
		for _, q in group do assert(table.find(Schema.STATS, q.stat), q.id) end
	end
	for _, b in World.BiomeOrder do assert(World.Biomes[b], b) end
	for id in cfg("Drops").byArea do assert(id == "lobby" or World.areaById[id] or id == "secret" or not World.Biomes[id], id) end
end)
H.test("every config id has a name in both languages", function()
	for _, lang in { "es", "en" } do
		Locale.setLanguage(lang)
		for _, s in Species.list do assert(Locale.t("species_" .. s.id) ~= "species_" .. s.id, s.id) end
		for _, m in Mutations.list do assert(m.id == "none" or Locale.t("mutation_" .. m.id) ~= "mutation_" .. m.id, m.id) end
		for _, r in Rarities.list do assert(Locale.t("rarity_" .. r.id) ~= "rarity_" .. r.id, r.id) end
	end
	H.eq(Locale.t("nope"), "nope")
end)
H.finish()
