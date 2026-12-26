-- Pacing simulation: a sensible (not perfect) free player who plays alone, never steals and skips the events, using the
-- real Economy/Drops modules. Prints the time to each milestone and fails if one drifts outside its target window.
local H = require("./harness")
H.boot()
local S = H.game:GetService("ReplicatedStorage").Shared
local function cfg(n) return H.require(S.Config[n]) end
local Economy = H.require(S.Logic.Economy)
local Balance, World, Drops, Mutations, Upgrades, Quests = cfg("Balance"), cfg("World"), cfg("Drops"), cfg("Mutations"), cfg("Upgrades"), cfg("Quests")

local TICK = 5
-- seconds for a trip: walk out, look for the best one around, carry it home and place it
local TRIP = { lobby = 32, forest = 50, forest2 = 58, forest3 = 66, desert = 50, desert2 = 58, desert3 = 66, frost = 50, frost2 = 58, frost3 = 66, secret = 55 }
local SEEN = 3 -- objects compared before taking one

local function play(seed, hours)
	local rng = H.env.Random.new(seed)
	local coins, up, open, codex, discovered, rebirths = Balance.START_COINS, {}, { forest = true }, {}, 0, 0
	for _, u in Upgrades.list do up[u.id] = 0 end
	local objects, marks, t, tripEnds, area = { { species = Balance.STARTER_SPECIES, level = 1, mutation = "none" } }, {}, 0, 0, "lobby"
	local picked, step, tutorialAt = 0, 1, { picked = 0, placed = 0, leveled = 0, expanded = 0 }
	local stats = { picked = 0, placed = 0, leveled = 0, expanded = 0, collected = 0 }
	local function mark(k) if not marks[k] then marks[k] = t end end
	local function value(o) return Economy.objectIncome(o, up.prism) end
	local function base(o) return Economy.objectIncome({ species = o.species, level = 1, mutation = o.mutation }, up.prism) end
	local function income()
		return Economy.plotIncome(objects, { tree = up.tree, prism = up.prism, rebirths = rebirths, sets = Economy.sets(codex), friend = false, event = 1 })
	end
	local function bestArea()
		local best = "lobby"
		if t > 150 then best = "forest" end -- the tutorial keeps a beginner on the plaza
		for _, a in World.Areas do if open[a.id] and best ~= "lobby" then best = a.id end end
		return if open.secret then "secret" else best
	end
	for tick = 1, hours * 3600 / TICK do
		t = tick * TICK
		local now = income()
		coins += now * TICK * Economy.upgradeValue("purse", up.purse) * 0.95 -- walks over the pad now and then
		stats.collected += 1
		if t >= tripEnds then -- 70% of the time is spent on trips; the rest goes to panels, friends, looking around
			if tripEnds > 0 then
				for _ = 1, Economy.upgradeValue("hands", up.hands) do
					local best, bestNew
					local wanted = if not open.desert then World.Biomes.desert.discoveries elseif not open.frost then World.Biomes.frost.discoveries else 0
					for _ = 1, SEEN do
						local zone = if area == "lobby" then "lobby" else World.areaById[area] and World.areaById[area].biome or area
						local o = { species = Drops.roll(area, zone, rng:NextNumber(), rng:NextNumber()), level = 1, mutation = Mutations.roll(rng:NextNumber()) }
						-- a new kind first while the next world still asks for discoveries
						local new = discovered < wanted and not codex[o.species .. ":none"]
						if not best or (if new ~= bestNew then new else value(o) > value(best)) then best, bestNew = o, new end
					end
					stats.picked += 1 stats.placed += 1
					mark("first object")
					mark("has " .. Economy.rarityOf(best.species).id)
					if not codex[best.species .. ":none"] then codex[best.species .. ":none"] = true discovered += 1 coins += 0 end
					local slots = 0
					for i = 1, Economy.SLOTS do slots += if Economy.slotOpen(i, up.land, rebirths) then 1 else 0 end
					if #objects < slots then
						table.insert(objects, best)
					else
						local weakest = 1
						for i, o in objects do if base(o) < base(objects[weakest]) then weakest = i end end
						if base(best) > base(objects[weakest]) then
							coins += Economy.sellPrice(objects[weakest])
							objects[weakest] = best
						else
							coins += Economy.sellPrice(best)
						end
					end
				end
			end
			area = bestArea()
			tripEnds = t + TRIP[area] / 0.7
		end
		local quest = Quests.tutorial[step]
		if quest and stats[quest.stat] - (tutorialAt[quest.stat] or 0) >= quest.goal then
			coins += quest.coins
			for k, v in stats do tutorialAt[k] = v end
			step += 1
			if not Quests.tutorial[step] then mark("tutorial done") end
		end
		-- the cheapest thing by payback time; a new zone when it costs under ten minutes of income
		for _ = 1, 40 do
			now = math.max(income(), 0.01)
			local best, act, cost = 900, nil, 0
			local function offer(price, gain, fn) if price and gain > 0 and price / gain < best then best, act, cost = price / gain, fn, price end end
			for i, o in objects do
				local c = Economy.levelCost(o)
				offer(c, (value({ species = o.species, level = o.level + 1, mutation = o.mutation }) - value(o)) * now / math.max(0.01, (function() local n = 0 for _, x in objects do n += value(x) end return n end)()), function() o.level += 1 stats.leveled += 1 mark("first level") if o.level == 5 then mark("first new look") end if o.level == 25 then mark("first level 25") end end)
			end
			offer(Economy.upgradeCost("tree", up.tree), now * 0.08 / Economy.upgradeValue("tree", up.tree), function() up.tree += 1 end)
			offer(Economy.upgradeCost("purse", up.purse), now * 0.06, function() up.purse += 1 end)
			if up.land < 4 and #objects >= Economy.upgradeValue("land", up.land) then
				offer(Economy.upgradeCost("land", up.land), now * 4 / #objects, function() up.land += 1 stats.expanded += 1 mark("land " .. up.land) end)
			end
			if up.hands < 3 then offer(Economy.upgradeCost("hands", up.hands), now * 0.15, function() up.hands += 1 mark("hands " .. up.hands + 1) end) end
			local zone
			for _, a in World.Areas do
				local def = World.Biomes[a.biome]
				local ready = if a.after then open[a.after] else (discovered >= def.discoveries)
				if not open[a.id] and ready and not zone then zone = { a.id, if a.after then a.cost else def.cost } end
			end
			if zone and coins >= zone[2] and zone[2] < now * 900 then
				coins -= zone[2] open[zone[1]] = true mark("zone " .. zone[1])
				continue
			end
			if not act or coins < cost then break end
			if zone and zone[2] < now * 600 and best > 300 then break end -- saving for the zone
			coins -= cost
			act()
		end
		local rebirth = Economy.rebirthCost(rebirths)
		if rebirth and coins >= rebirth then
			rebirths += 1
			mark("rebirth " .. rebirths)
			coins, up.land, up.tree, up.purse, open.secret = Balance.START_COINS, 0, 0, 0, true
			table.sort(objects, function(a, b) return base(a) > base(b) end)
			for i, o in objects do o.level = 1 end
			while #objects > 6 + math.min(rebirths, 2) do table.remove(objects) end -- to storage; the sim forgets them
		end
		for _, m in { 1, 5, 10, 20, 40, 60, 90, 120, 180, 240, 360, 480, 600 } do
			if seed == 1 and t == m * 60 then print(string.format("%4d min  income %9.1f/s  coins %11.0f  objects %2d  land %d  tree %2d  found %2d  rebirths %d  %s", m, income(), coins, #objects, up.land, up.tree, discovered, rebirths, area)) end
		end
	end
	return marks
end

local HOURS, SEEDS, all = 10, 5, {}
for seed = 1, SEEDS do
	for k, at in play(seed, HOURS) do
		all[k] = all[k] or {}
		table.insert(all[k], at / 60)
	end
end
local rows = {}
for k, list in all do
	while #list < SEEDS do table.insert(list, math.huge) end
	table.sort(list)
	table.insert(rows, { k, list[3], list[1], list[SEEDS] })
end
table.sort(rows, function(a, b) return a[2] < b[2] end)
for _, r in rows do print(string.format("%8.1f min  %-16s (%.1f to %.1f)", r[2], r[1], r[3], r[4])) end

local TARGET = { -- minutes, middle of five players: { earliest, latest }
	["first object"] = { 0, 1 }, ["first level"] = { 0, 3 }, ["zone forest2"] = { 1.5, 6 }, ["land 1"] = { 3, 9 }, ["zone forest3"] = { 5, 14 }, ["land 2"] = { 7, 18 }, ["tutorial done"] = { 4, 20 },
	["zone desert"] = { 9, 25 }, ["has Epic"] = { 10, 30 }, ["has Legendary"] = { 20, 70 }, ["zone desert3"] = { 22, 50 }, ["land 3"] = { 25, 60 }, ["zone frost"] = { 40, 90 },
	["land 4"] = { 60, 140 }, ["zone frost3"] = { 80, 160 }, ["rebirth 1"] = { 120, 240 }, ["rebirth 5"] = { 280, 480 },
}
H.test("never more than an hour without something new before the third rebirth", function()
	local last = 0
	for _, r in rows do
		if r[2] > all["rebirth 3"][3] then break end
		assert(r[2] - last < 60, `{r[1]} comes {math.floor(r[2] - last)} min after the one before`)
		last = r[2]
	end
end)
for k, w in TARGET do
	H.test(`{k} between {w[1]} and {w[2]} min`, function()
		assert(all[k], "never reached")
		local m = all[k][3]
		assert(m >= w[1] and m <= w[2], string.format("%.1f min", m))
	end)
end
H.finish()
