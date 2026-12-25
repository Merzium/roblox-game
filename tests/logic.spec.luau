-- Pure rules: growth, diet -> form, economy maths, locale coverage, config integrity.
local H = require("./harness")
H.boot()
local S = H.game:GetService("ReplicatedStorage").Shared
local Growth, Economy = H.require(S.Logic.Growth), H.require(S.Logic.Economy)
local Species, Items, Rarities, Mutations = H.require(S.Config.Species), H.require(S.Config.Items), H.require(S.Config.Rarities), H.require(S.Config.Mutations)
local Nodes, Balance, Format, Locale = H.require(S.Config.Nodes), H.require(S.Config.Balance), H.require(S.Format), H.require(S.Locale)
local base = { vigor = 5, heart = 5, guile = 5 }
local function adult(id)
	local c = Growth.new("u", id, base, "none")
	Growth.add(c, 1e9)
	return c
end

H.test("growth goes baby -> young -> adult and stops", function()
	local c = Growth.new("u", "Mossbun", base, "none")
	H.eq(Growth.add(c, Growth.needed("Mossbun", 1) - 1), 0)
	H.eq(Growth.add(c, 1), 1)
	H.eq(c.stage, 2)
	H.eq(Growth.add(c, 1e6), 1)
	H.eq(c.stage, 3)
	H.eq(c.growth, 0)
end)
H.test("negative or NaN-ish growth never removes progress", function()
	local c = Growth.new("u", "Mossbun", base, "none")
	Growth.add(c, 10)
	Growth.add(c, -50)
	H.eq(c.growth, 10)
end)
H.test("diet decides the evolved form", function()
	local own = adult("Mossbun")
	for _ = 1, 10 do Growth.feed(own, "berry") end
	H.eq(Growth.resolveForm(own), "prime")
	local sun = adult("Mossbun")
	for _ = 1, 10 do Growth.feed(sun, "sunfruit") end
	Growth.evolve(sun)
	H.eq(sun.form, "solar")
	H.eq(sun.stage, 4)
	local all = adult("Mossbun")
	for e in all.diet do all.diet[e] = 25 end
	H.eq(Growth.resolveForm(all), "prismatic")
end)
H.test("only adults evolve, and evolved ones stop eating", function()
	local c = Growth.new("u", "Mossbun", base, "none")
	H.eq(Growth.evolve(c), false)
	Growth.add(c, 1e9)
	H.eq(Growth.evolve(c), true)
	H.eq((Growth.feed(c, "berry")), false)
	H.eq((Growth.feed(adult("Mossbun"), "amberSap")), false)
end)
H.test("mutation odds match the published table", function()
	local n, hits = 200000, {}
	for i = 0, n - 1 do
		local m = Growth.rollMutation(i / n)
		hits[m] = (hits[m] or 0) + 1
	end
	for _, m in Mutations.list do
		if m.id ~= "none" then
			assert(math.abs(hits[m.id] / n - m.chance) < 1e-4, m.id)
		end
	end
end)
H.test("ability bonuses are capped", function()
	local many = {}
	for i = 1, 200 do many[i] = adult("Solphinx") end
	H.eq(Economy.bonuses(many).income, 0.25)
end)
H.test("upgrade costs rise and end", function()
	assert(Economy.upgradeCost("tree", 1) > Economy.upgradeCost("tree", 0))
	H.eq(Economy.upgradeCost("collector", 1), nil)
	H.eq(Economy.upgradeValue("slots", 99), 12)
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
	for _, s in Species.list do
		assert(Rarities.byId[s.rarity], s.id)
		assert(({ leaf = 1, sun = 1, frost = 1, arcane = 1 })[s.element], s.id)
		for m in s.craft or {} do assert(Items.byId[m], m) end
	end
	for _, row in Balance.EVOLVE_MATERIALS do
		for m in row do assert(Items.byId[m], m) end
	end
	for _, n in Nodes.byId do
		for _, l in n.loot do assert(Items.byId[l.item], l.item) end
	end
	H.eq(#Balance.EVOLVE_MATERIALS, #Rarities.list)
end)
H.test("every config id has a name in both languages", function()
	for _, lang in { "es", "en" } do
		Locale.setLanguage(lang)
		for _, s in Species.list do assert(Locale.t("species_" .. s.id) ~= "species_" .. s.id, s.id) end
		for _, i in Items.list do assert(Locale.t("item_" .. i.id) ~= "item_" .. i.id, i.id) end
	end
	H.eq(Locale.t("nope"), "nope")
end)
H.finish()
