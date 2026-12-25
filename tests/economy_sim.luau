-- Pacing simulation: a sensible (not perfect) free player, using the real Growth/Economy modules.
-- Prints the time to each milestone and fails if one drifts outside its target window.
local H = require("./harness")
H.boot()
local S = H.game:GetService("ReplicatedStorage").Shared
local function cfg(n) return H.require(S.Config[n]) end
local Growth, Economy = H.require(S.Logic.Growth), H.require(S.Logic.Economy)
local Species, Rarities, Balance, Items, Nodes, World, Quests = cfg("Species"), cfg("Rarities"), cfg("Balance"), cfg("Items"), cfg("Nodes"), cfg("World"), cfg("Quests")

local rng = H.env.Random.new(7)
local STATS = { vigor = 5, heart = 5, guile = 5 }
local coins, items, up = Balance.START_COINS, table.clone(Balance.START_ITEMS), {}
for _, u in cfg("Upgrades").list do up[u.id] = 0 end
local nest, biomes, discovered, codex = {}, { forest = true }, 0, {}
local marks, t, gathers = {}, 0, 0
local function mark(k) if not marks[k] then marks[k] = t end end
local function discover(c) local k = c.species .. ":" .. c.form if not codex[k] then codex[k] = true discovered += 1 end end
local function spawnSeed(id) table.insert(nest, Growth.new("u", id, STATS, "none")) end
spawnSeed(Balance.STARTER_SPECIES)

-- eggs: one every ~20 s of gathering, from the last area opened; the bag keeps the best ones
local Eggs, bag = cfg("Eggs"), {}
local function order(id) return Rarities.byId[Species.byId[id].rarity].order end
local function area() local best for _, a in World.Areas do if biomes[a.id] then best = a.id end end return best end
local TICK, HOURS = 5, 40
local passive = 0
for step = 1, HOURS * 3600 / TICK do
	t = step * TICK
	local income = Economy.islandIncome(nest, up.tree, false)
	coins += income * TICK
	passive = income
	-- 60% of the time the player is out gathering one node every ~5 s in the best open biome
	local zone = if biomes.frost then "frost" elseif biomes.desert then "desert" else "forest"
	if step % 5 < 3 then
		local pool = { forest = { "berryBush", "glowcapPatch", "honeyTree" }, desert = { "sunfruitPalm", "emberVent", "honeyTree" }, frost = { "frostplumTree", "iceGeode", "emberVent" } }
		local node = Nodes.byId[pool[zone][rng:NextInteger(1, 3)]]
		for _, l in node.loot do
			if rng:NextNumber() < l.chance then
				local n = math.floor(rng:NextInteger(l.min, l.max) * Economy.upgradeValue("gloves", up.gloves))
				items[l.item] = math.min((items[l.item] or 0) + n, 400)
			end
		end
		gathers += 1
		if gathers % 4 == 0 then
			table.insert(bag, Eggs.roll(area(), rng:NextNumber()))
			table.sort(bag, function(a, b) return order(a) > order(b) end)
			if #bag > 6 then coins += Eggs.price(table.remove(bag)) or 0 end
			mark("first egg")
		end
	end
	if biomes.frost and step % 36 == 0 then items.starShard = (items.starShard or 0) + 1 end -- events
	-- feed the least grown
	for _, c in nest do
		local ups = Growth.add(c, Growth.passivePerSecond(c, 0) * TICK)
		if c.stage < 3 then
			for _, i in Items.list do
				if i.kind == "food" and (items[i.id] or 0) > 0 and c.stage < 3 then
					local n = math.min(items[i.id], 6)
					items[i.id] -= n
					for _ = 1, n do ups += (select(2, Growth.feed(c, i.id))) end
				end
			end
		end
		if c.stage >= 3 then mark("first adult") discover(c) mark("adult " .. Species.byId[c.species].rarity) end
		if c.stage == 3 then
			local cost, mats = Growth.evolveCost(c.species)
			local ok = coins >= cost
			for m, n in mats do ok = ok and (items[m] or 0) >= n end
			if ok then
				coins -= cost
				for m, n in mats do items[m] -= n end
				Growth.evolve(c) discover(c) mark("first evolution") mark("evolved " .. Species.byId[c.species].rarity)
			end
		end
	end
	for _, b in { "desert", "frost" } do
		local def = World.Biomes[b]
		if not biomes[b] and discovered >= def.discoveries and coins >= def.cost then coins -= def.cost biomes[b] = true mark("biome " .. b) end
	end
	for _, a in World.Areas do
		if a.after and biomes[a.after] and not biomes[a.id] and coins >= a.cost then coins -= a.cost biomes[a.id] = true mark("area " .. a.id) end
	end
	-- fill nests, replace the weakest adult when a better egg waits, then upgrades
	local cap = Economy.upgradeValue("slots", up.slots)
	if bag[1] and #nest < cap then
		spawnSeed(table.remove(bag, 1))
	elseif bag[1] then
		local weakest, wi = 1e18, 1
		for i, c in nest do local v = order(c.species) if c.stage >= 3 and v < weakest then weakest, wi = v, i end end
		if order(bag[1]) > weakest and weakest < 1e18 then
			table.remove(nest, wi)
			spawnSeed(table.remove(bag, 1))
		end
	end
	local savings = if not biomes.desert then World.Biomes.desert.cost elseif not biomes.frost then World.Biomes.frost.cost else 0
	for _, id in { "slots", "tree", "gloves" } do
		local c = Economy.upgradeCost(id, up[id])
		if c and coins >= c and (c < income * 400 + 200 or savings == 0) then coins -= c up[id] += 1 mark("first upgrade") if up[id] == 10 and id == "tree" then mark("tree 10") end end
	end
	if up.slots == 8 then mark("12 nests") end
	if up.tree >= 50 then mark("tree 50") end
	if t % 3600 == 0 and table.find({ 1, 2, 4, 8, 16, 24, 40 }, t / 3600) then
		print(string.format("%2dh income %8.0f/s coins %10.0f tree %d nests %d/%d discoveries %d", t / 3600, income, coins, up.tree, #nest, cap, discovered))
	end
end
local rows = {}
for k, v in marks do table.insert(rows, { k, v }) end
table.sort(rows, function(a, b) return a[2] < b[2] end)
for _, r in rows do print(string.format("%8.1f min  %s", r[2] / 60, r[1])) end

local TARGET = { -- minutes: { earliest, latest }
	["first egg"] = { 0, 1 }, ["area forest2"] = { 1, 12 }, ["area forest3"] = { 5, 40 }, ["first adult"] = { 0.3, 5 }, ["first evolution"] = { 2, 15 }, ["biome desert"] = { 15, 60 },
	["adult Epic"] = { 15, 180 }, ["biome frost"] = { 90, 300 }, ["adult Legendary"] = { 150, 600 }, ["12 nests"] = { 240, 1700 },
}
for k, w in TARGET do
	H.test(`{k} between {w[1]} and {w[2]} min`, function()
		assert(marks[k], "never reached")
		local m = marks[k] / 60
		assert(m >= w[1] and m <= w[2], string.format("%.1f min", m))
	end)
end
H.finish()
