-- Pacing simulation: a sensible (not perfect) free player who plays alone, never steals and skips the events, using the
-- real configs and pure modules: trips, challenges, chests, memories, trials, jobs, player levels and talents, one gift. Prints the time to each milestone and fails if one drifts outside its target window.
local H = require("./harness")
H.boot()
local S = H.game:GetService("ReplicatedStorage").Shared
local function cfg(n) return H.require(S.Config[n]) end
local Economy = H.require(S.Logic.Economy)
local Balance, World, Drops, Mutations, Upgrades, Quests = cfg("Balance"), cfg("World"), cfg("Drops"), cfg("Mutations"), cfg("Upgrades"), cfg("Quests")

local Keeper, Tasks, Tempers, Secrets, Species, Trials = cfg("Keeper"), cfg("Tasks"), cfg("Tempers"), cfg("Secrets"), cfg("Species"), cfg("Trials")

local TICK = 5
-- seconds for a trip: walk out, look for the best one around, carry it home and place it
local TRIP = { lobby = 32, forest = 50, forest2 = 58, forest3 = 66, desert = 50, desert2 = 58, desert3 = 66, frost = 50, frost2 = 58, frost3 = 66, secret = 55 }
local SEEN = 3 -- objects compared before taking one
-- the other things to do: extra seconds, and chance of doing it on a trip without being asked to
local TAME, TAME_WINS = 9, 0.8
local CHEST, CHEST_ASKED, CHEST_CHANCE = 8, 22, 0.3
local MEMORY, MEMORY_ASKED, MEMORY_CHANCE = 15, 40, 0.08
local TRIAL, TRIAL_WINS = 65, 0.75
local SPARE = 1.5 -- this many times the price of a land or a zone = coins to spare
local PATIENCE = 900 -- seconds until a job is swapped for another
local TALENTS = { "yield", "insight", "thrift", "haggle", "swift", "slumber", "burden" } -- in this order, each to its top

local function play(seed, hours)
	local rng = H.env.Random.new(seed)
	local coins, up, open, codex, rebirths = Balance.START_COINS, {}, { forest = true }, {}, 0
	for _, u in Upgrades.list do up[u.id] = 0 end
	local objects, marks, t, tripEnds, area = { { species = Balance.STARTER_SPECIES, level = 1, mutation = "none" } }, {}, 0, 0, "lobby"
	local step, stats = 1, { picked = 0, placed = 0, leveled = 0, expanded = 0, collected = 0, powers = 0, chests = 0, tamed = 0, fragments = 0, trials = 0, rares = 0, discovered = 0, tasks = 0 }
	local xp, level, talents, chain, chainAt = 0, 1, {}, 0, -100
	local memories, trialAt = { lobby = 0, forest = 0, desert = 0, frost = 0 }, {}
	local job, jobAt, recent = nil, 0, {}
	-- longest wait in the first hour: for a level, area, land, rarity or pair of hands; and for those or the first of a kind
	local waits, last = { big = 0, any = 0 }, { big = 0, any = 0 }
	local function wait(list) waits[list], last[list] = math.max(waits[list], math.min(t, 3600) - last[list]), t end
	local function mark(k, new)
		if marks[k] then return end
		marks[k] = t
		if new and t <= 3600 then
			wait("any")
			if new == true then wait("big") end
		end
	end
	local function talent(id) return Keeper.talent(talents, id) end
	local function value(o) return Economy.objectIncome(o, up.prism) end
	local function base(o) return Economy.objectIncome({ species = o.species, level = 1, mutation = o.mutation }, up.prism) end
	local function income()
		local full = 0
		for zone, n in memories do full += if n == Secrets.FRAGMENTS[zone] then 1 else 0 end
		return Economy.plotIncome(objects, { tree = up.tree, prism = up.prism, rebirths = rebirths, sets = Economy.sets(codex), friend = false, event = 1, yield = talent("yield"), memories = full })
	end
	local function gain(kind, amount)
		-- a trip is split in two by what happens at each end, so half its time passes between one thing and the next
		if (t - chainAt) / 2 > Keeper.CHAIN_SECONDS then chain = 0 end
		xp += math.floor(amount * (1 + talent("insight")) * (1 + chain * Keeper.CHAIN_STEP) + 0.5)
		chain, chainAt = math.min(Keeper.CHAIN_MAX, chain + (if Keeper.CHAIN_LINKS[kind] then 1 else 0)), t
		while level < Keeper.level(xp) do
			level += 1
			mark("level " .. level, true)
			for _, id in TALENTS do
				if (talents[id] or 0) < Keeper.talentById[id].max then talents[id] = (talents[id] or 0) + 1 break end
			end
		end
	end
	local function order(species) return Economy.rarityOf(species).order end
	local function zoneOf(a) return if World.areaById[a] then World.areaById[a].biome else a end
	local function bestArea()
		local best = "lobby"
		if (Quests.tutorial[step] or { id = "t_tame" }).id == "t_tame" or step > 7 then best = "forest" end -- the first steps keep a beginner on the plaza
		for _, a in World.Areas do if open[a.id] and best ~= "lobby" then best = a.id end end
		return if open.secret then "secret" else best
	end
	local function memoriesLeft() -- a third of each biome's in each of its areas
		for _, zone in Secrets.FRAGMENT_ZONES do
			local reach = if zone == "lobby" then 3 else (if open[zone] then 1 else 0) + (if open[zone .. "2"] then 1 else 0) + (if open[zone .. "3"] then 1 else 0)
			if memories[zone] < math.floor(Secrets.FRAGMENTS[zone] * reach / 3) then return zone end
		end
		return nil
	end
	local function chest()
		local r, kind = rng:NextNumber() * 100, Secrets.chests[1]
		for _, c in Secrets.chests do
			r -= c.weight
			if r < 0 then kind = c break end
		end
		mark("chest " .. kind.id, "kind")
		coins += math.max(kind.coins, income() * 60 * kind.minutes) * (1 + talent("haggle"))
		stats.chests += 1
		gain("chest", Keeper.XP.chest[Secrets.order[kind.id]])
	end
	local function trial()
		local id = if open.frost then "frost" elseif open.desert then "desert" else "forest"
		local def, medal = Trials.byId[id], if level > 12 then 3 elseif level > 6 then 2 else 1
		if t - (trialAt[id] or -1e9) > Trials.REPEAT then
			trialAt[id] = t
			coins += math.max(def.coins, income() * 60 * def.minutes) * (1 + talent("haggle"))
		end
		stats.trials += 1
		mark("medal " .. medal, "kind")
		gain("medal", Keeper.XP.medal[medal])
	end
	local function newJob()
		local big = stats.tasks % Tasks.BIG_EVERY == Tasks.BIG_EVERY - 1
		local fresh = {}
		for _, def in Tasks.list do
			local fits = not table.find(recent, def.id) and def.id ~= "k_event" and (def.id ~= "k_rare" or open.forest2 == true)
				and (def.id ~= "k_fragment" or memoriesLeft() ~= nil) and (def.id ~= "k_discover" or stats.discovered < 25)
			if fits then table.insert(fresh, def) end
		end
		local def = fresh[rng:NextInteger(1, #fresh)]
		job = { id = def.id, stat = def.stat, base = stats[def.stat], big = big, goal = def.goals[rng:NextInteger(1, math.min(#def.goals, 1 + level // Tasks.NEW_GOAL_EVERY))] * (if big then Tasks.BIG_GOAL else 1) }
		table.insert(recent, 1, def.id)
		recent[Tasks.RECENT + 1] = nil
	end
	local function trip() -- what one trip brought; returns the extra seconds
		local wanted, extra = (Quests.tutorial[step] or job or { id = "" }).id, 0
		if open.forest and area ~= "lobby" and wanted == "k_trial" and rng:NextNumber() < TRIAL_WINS then
			extra += TRIAL
			trial()
		end
		if wanted == "t_chest" or wanted == "k_chest" then
			for _ = 1, if wanted == "k_chest" then math.min(2, job.base + job.goal - stats.chests) else 1 do
				extra += CHEST_ASKED
				chest()
			end
		elseif step > 5 and rng:NextNumber() < CHEST_CHANCE then
			extra += CHEST
			chest()
		end
		local zone = memoriesLeft()
		if zone and step > 5 and (wanted == "k_fragment" or rng:NextNumber() < MEMORY_CHANCE) then
			extra += if wanted == "k_fragment" then MEMORY_ASKED else MEMORY
			mark("memory in " .. zone, "kind")
			memories[zone] += 1 stats.fragments += 1
			gain("fragment", Keeper.XP.fragment)
		end
		for _ = 1, Economy.upgradeValue("hands", up.hands) do
			local best, bestNew
			local need = if not open.desert then World.Biomes.desert.discoveries elseif not open.frost then World.Biomes.frost.discoveries else 0
			for _ = 1, SEEN do
				local o = { species = Drops.roll(area, zoneOf(area), rng:NextNumber(), rng:NextNumber()), level = 1, mutation = Mutations.roll(rng:NextNumber()) }
				o.temper = Tempers.roll(Species.byId[o.species].origin, order(o.species), zoneOf(area), rng:NextNumber())
				-- a new kind first while the next world still asks for discoveries
				local new = stats.discovered < need and not codex[o.species .. ":none"] or (o.temper ~= "" and (wanted == "t_tame" or wanted == "k_tame"))
				if not best or (if new ~= bestNew then new else value(o) > value(best)) then best, bestNew = o, new end
			end
			if best.temper ~= "" then
				extra += TAME
				if rng:NextNumber() > TAME_WINS then continue end
				best.level = Tempers.LEVEL
				stats.tamed += 1
				mark("first challenge")
				mark("won " .. best.temper, "kind")
			end
			stats.picked += 1 stats.placed += 1
			mark("first object")
			mark("has " .. Economy.rarityOf(best.species).id, true)
			if best.mutation ~= "none" then mark("variant " .. best.mutation, "kind") end
			gain("catch", Keeper.XP.catch[order(best.species)] * (if best.temper ~= "" then Tempers.XP else 1))
			gain("place", Keeper.XP.place)
			stats.rares += if order(best.species) >= 3 then 1 else 0
			if not codex[best.species .. ":none"] then
				codex[best.species .. ":none"] = true stats.discovered += 1
				mark("found " .. best.species, "kind")
				gain("discover", Keeper.XP.catch[order(best.species)] * Keeper.XP.discover)
			end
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
		return extra
	end
	local function buyLand()
		up.land += 1 stats.expanded += 1
		mark("land " .. up.land, true)
		gain("land", Keeper.XP.land)
	end
	for tick = 1, hours * 3600 / TICK do
		t = tick * TICK
		local now = income()
		coins += now * TICK * Economy.upgradeValue("purse", up.purse) * 0.95 -- walks over the pad now and then
		if stats.placed > 0 then stats.collected += 1 end
		if t >= tripEnds then -- 70% of the time is spent on trips; the rest goes to panels, friends, looking around
			local extra = if tripEnds > 0 then trip() else 0
			area = bestArea()
			tripEnds = t + (TRIP[area] / (1 + talent("swift")) + extra) / 0.7
		end
		while Quests.tutorial[step] do
			local quest = Quests.tutorial[step]
			if quest.id == "t_dash" and Keeper.has(level, "dash") then stats.powers = 1 end
			if stats[quest.stat] < quest.goal then break end
			coins += quest.coins
			gain("tutorial", Keeper.XP.tutorial)
			step += 1
			mark("step " .. quest.id)
			if not Quests.tutorial[step] then
				mark("tutorial done")
				for _, g in Tasks.GIFTS do if g.coins then coins += math.max(g.coins, income() * 60 * g.minutes) end end
			end
		end
		if job and stats[job.stat] - job.base >= job.goal then
			local paid, _, points = Tasks.reward(job, income(), talent("haggle"))
			coins += paid
			gain("task", points)
			stats.tasks += 1
			job = nil
		end
		if not Quests.tutorial[step] and (not job or t - jobAt > PATIENCE) then newJob() jobAt = t end
		-- the cheapest thing by payback time; a new zone when it costs under ten minutes of income
		for _ = 1, 40 do
			now = math.max(income(), 0.01)
			local best, act, cost = 900, nil, 0
			local function offer(price, gains, fn) if price and gains > 0 and price / gains < best then best, act, cost = price / gains, fn, price end end
			local sum = 0
			for _, x in objects do sum += value(x) end
			for _, o in objects do
				local c = Economy.levelCost(o, talent("thrift"))
				offer(c, (value({ species = o.species, level = o.level + 1, mutation = o.mutation }) - value(o)) * now / math.max(0.01, sum), function()
					o.level += 1 stats.leveled += 1 mark("first level")
					if Economy.stage(o.level) > Economy.stage(o.level - 1) then gain("evolve", Keeper.XP.evolve) end
					if o.level == 5 then mark("first new look") end if o.level == 25 then mark("first level 25") end
				end)
			end
			offer(Economy.upgradeCost("tree", up.tree), now * 0.08 / Economy.upgradeValue("tree", up.tree), function() up.tree += 1 end)
			offer(Economy.upgradeCost("purse", up.purse), now * 0.06, function() up.purse += 1 end)
			-- with coins to spare nobody waits for the payback of the things that open something
			local land = if up.land < 4 then Economy.upgradeCost("land", up.land) else nil
			if land and coins >= land * SPARE and #objects >= Economy.upgradeValue("land", up.land) then
				best = math.huge
				offer(land, now, buyLand)
				best = 0
			elseif up.land < 4 and #objects >= Economy.upgradeValue("land", up.land) then
				offer(Economy.upgradeCost("land", up.land), now * 4 / #objects, buyLand)
			end
			if up.hands < 3 then offer(Economy.upgradeCost("hands", up.hands), now * 0.15, function() up.hands += 1 mark("hands " .. up.hands + 1, true) end) end
			local zone
			for _, a in World.Areas do
				local def = World.Biomes[a.biome]
				local ready = if a.after then open[a.after] else (stats.discovered >= def.discoveries)
				if not open[a.id] and ready and not zone then zone = { a.id, if a.after then a.cost else def.cost } end
			end
			if zone and coins >= zone[2] and (zone[2] < now * 900 or coins >= zone[2] * SPARE) then
				coins -= zone[2] open[zone[1]] = true mark("zone " .. zone[1], true)
				gain("zone", Keeper.XP.zone)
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
			mark("rebirth " .. rebirths, true)
			gain("rebirth", Keeper.XP.rebirth)
			coins, up.land, up.tree, up.purse, open.secret = Balance.START_COINS, 0, 0, 0, true
			table.sort(objects, function(a, b) return base(a) > base(b) end)
			for i, o in objects do o.level = 1 end
			while #objects > 6 + math.min(rebirths, 2) do table.remove(objects) end -- to storage; the sim forgets them
		end
		for _, m in { 1, 5, 10, 20, 40, 60, 90, 120, 180, 240, 360, 480, 600, 900, 1200, 1500 } do
			if seed == 1 and t == m * 60 then print(string.format("%4d min  level %2d  income %9.1f/s  coins %11.0f  objects %2d  land %d  tree %2d  found %2d  jobs %3d  chests %3d  tamed %3d  trials %2d  memories %2d  rebirths %d  %s", m, level, income(), coins, #objects, up.land, up.tree, stats.discovered, stats.tasks, stats.chests, stats.tamed, stats.trials, stats.fragments, rebirths, area)) end
		end
	end
	t = 3600
	wait("any") wait("big")
	return marks, waits
end

local HOURS, SEEDS, all, waits = tonumber(require("@lune/process").env.SIM_HOURS) or 24, 9, {}, { any = {}, big = {} }
local MIDDLE = (SEEDS + 1) // 2
for seed = 1, SEEDS do
	local marks, longest = play(seed, HOURS)
	for k, list in waits do table.insert(list, longest[k] / 60) end
	for k, at in marks do
		all[k] = all[k] or {}
		table.insert(all[k], at / 60)
	end
end
local rows = {}
for k, list in all do
	while #list < SEEDS do table.insert(list, math.huge) end
	table.sort(list)
	table.insert(rows, { k, list[MIDDLE], list[1], list[SEEDS] })
end
table.sort(rows, function(a, b) return a[2] < b[2] end)
for _, r in rows do if not string.match(r[1], "^found ") then print(string.format("%8.1f min  %-16s (%.1f to %.1f)", r[2], r[1], r[3], r[4])) end end

-- Minutes, middle of nine players: { earliest, latest }. Jobs, chests, trials and entities that come home at level 3 were added on
-- top of the older income, so the zones of the first hour may come sooner than before; the first rebirth may not (its price went up). Land 4 and the last area too: this player no longer
-- sits on coins that would pay for them.
local TARGET = {
	["first object"] = { 0, 1 }, ["first level"] = { 0, 3 }, ["zone forest2"] = { 1.5, 6 }, ["land 1"] = { 3, 9 }, ["zone forest3"] = { 5, 14 }, ["land 2"] = { 7, 18 }, ["tutorial done"] = { 4, 12 },
	["zone desert"] = { 6, 25 }, ["has Epic"] = { 10, 30 }, ["has Legendary"] = { 20, 70 }, ["zone desert3"] = { 18, 50 }, ["land 3"] = { 18, 60 }, ["zone frost"] = { 28, 90 },
	["land 4"] = { 40, 140 }, ["zone frost3"] = { 60, 160 }, ["rebirth 1"] = { 120, 240 }, ["rebirth 5"] = { 280, 480 },
	-- the player's own level: Dash in the first minute, then a power for each stage of the game; the last level is far away
	["step t_dash"] = { 0, 1.5 }, ["step t_chest"] = { 1, 4 }, ["first challenge"] = { 2, 8 }, ["level 2"] = { 0, 1 }, ["level 4"] = { 1, 8 }, ["level 7"] = { 12, 25 }, ["level 11"] = { 40, 70 },
	["level 16"] = { 110, 180 }, ["level 40"] = { 900, 1440 },
}
for k, w in { any = { 6, "something new (level, area, land, hands, rarity, entity, or the first variant, challenge, chest, memory or medal of a kind)" }, big = { 8.5, "a level, area, land, rarity or pair of hands" } } do
	H.test(`{w[2]} at least every {w[1]} minutes in the first hour`, function()
		table.sort(waits[k])
		print(string.format("       longest wait of each player, minutes:" .. string.rep(" %.1f", SEEDS), table.unpack(waits[k])))
		assert(waits[k][MIDDLE] <= w[1], waits[k][MIDDLE])
	end)
end
H.test("never more than an hour without something new before the third rebirth", function()
	local last = 0
	for _, r in rows do
		if r[2] > all["rebirth 3"][MIDDLE] then break end
		assert(r[2] - last < 60, `{r[1]} comes {math.floor(r[2] - last)} min after the one before`)
		last = r[2]
	end
end)
for k, w in TARGET do
	H.test(`{k} between {w[1]} and {w[2]} min`, function()
		assert(all[k], "never reached")
		local m = all[k][MIDDLE]
		assert(m >= w[1] and m <= w[2], string.format("%.1f min", m))
	end)
end
H.finish()
