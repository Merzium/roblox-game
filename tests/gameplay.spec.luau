-- Gameplay services on the real server code: islands, Wildlings, gathering, biomes, stealing and events.
local fs = require("@lune/fs")
local H = require("./harness")
local V3, CF = H.roblox.Vector3, H.roblox.CFrame

local S, World, Balance, Economy, Growth, Species, Locale
local Profiles, Creatures, Events, Islands

---------------------------------------------------------------- a minimal world that follows docs/CONTRACTS.md
local new = H.env.Instance.new
local function part(name, parent, at, attributes, tag)
	local p = new("Part")
	p.Name, p.Anchored, p.CFrame = name, true, if typeof(at) == "CFrame" then at else CF.new(at)
	for k, v in attributes or {} do p:SetAttribute(k, v) end
	if tag then p:AddTag(tag) end
	p.Parent = parent
	return p
end
local function group(class, name, parent)
	local g = new(class)
	g.Name = name
	g.Parent = parent
	return g
end
local function buildWorld()
	local assets = H.game:GetService("ServerStorage").Assets
	local t = group("Model", "IslandTemplate", assets)
	t.PrimaryPart = part("Origin", t, V3.new(0, 0, 0))
	local slots, nests, decor = group("Folder", "Slots", t), group("Folder", "Nests", t), group("Folder", "Decor", t)
	for i = 1, 12 do
		local at = V3.new((i - 6.5) * 6, 2, 10)
		part("Slot" .. i, slots, at)
		part("Pad", group("Model", "Nest" .. i, nests), at)
	end
	for i = 1, 6 do part("Decor" .. i, decor, V3.new(i * 4, 0, 30)) end
	for name, at in { TreeSpot = V3.new(0, 0, 35), Gate = V3.new(0, 4, -44), CollectPad = V3.new(-20, 0, -20), SpawnPad = V3.new(0, 1, -10), Shield = V3.new(0, 0, 0) } do
		part(name, t, at)
	end
	group("TextLabel", "Label", group("SurfaceGui", "Gui", part("NameSign", t, V3.new(0, 10, -40))))
	for i = 1, 5 do
		local tree = group("Model", "WorldTree" .. i, assets)
		tree.PrimaryPart = part("Trunk", tree, V3.new(0, 0, 0))
		tree:SetAttribute("Tier", i)
	end
	part("Base", group("Model", "decor_lantern", group("Folder", "Decor", assets)), V3.new(0, 0, 0))

	local map = group("Folder", "Map", H.game:GetService("Workspace"))
	for _, row in { { "forest", "berryBush" }, { "desert", "sunfruitPalm" }, { "secret", "starCrystal" } } do
		for i = 1, 3 do
			local node = group("Model", row[1] .. i, map)
			node.PrimaryPart = part("Base", node, World.Biomes[row[1]].center + V3.new(30 * i, 0, 90))
			node:SetAttribute("NodeId", row[1] .. i)
			node:SetAttribute("Kind", row[2])
			node:AddTag("ResourceNode")
		end
	end
	local deep = group("Model", "Deep", map)
	deep.PrimaryPart = part("Base", deep, World.Biomes.forest.center + V3.new(30, 0, 0))
	deep:SetAttribute("NodeId", "forest_deep") deep:SetAttribute("Kind", "berryBush") deep:AddTag("ResourceNode")
	for _, id in { "forest", "desert", "frost" } do
		for i = 1, 24 do
			local spot = group("Attachment", id .. "_egg" .. i, part("EggSpots", map, World.Biomes[id].center + V3.new(-60 + i * 5, 0, ({ 110, 0, -90 })[i % 3 + 1])))
			spot:AddTag("EggSpot")
		end
		part("Rune", map, World.Biomes[id].center + V3.new(0, 0, 100), { RuneId = id }, "Rune")
		part("Return", map, World.Biomes[id].center + V3.new(0, 6, 40), { To = "lobby" }, "Portal")
	end
	part("Altar", map, World.Biomes.secret.center, { Panel = "altar" }, "Stand")
	part("Boss", map, World.Biomes.arena.center, nil, "BossSpot")
	for zone, center in { lobby = V3.new(0, 3, 0), forest = World.Biomes.forest.center + V3.new(0, 0, 115), arena = World.Biomes.arena.center } do
		for i = 1, 24 do
			part("Spot", map, center + V3.new(math.cos(i / 12 * math.pi) * 50, 3, math.sin(i / 12 * math.pi) * 50), { Zone = zone }, "EventSpot")
		end
	end
end

local function start(opts)
	H.boot(opts)
	S = H.game:GetService("ReplicatedStorage").Shared
	World, Balance = H.require(S.Config.World), H.require(S.Config.Balance)
	Economy, Growth, Species, Locale = H.require(S.Logic.Economy), H.require(S.Logic.Growth), H.require(S.Config.Species), H.require(S.Locale)
	if not (opts and opts.assets) then buildWorld() end
	H.game:GetService("StarterPlayer").CharacterWalkSpeed = 18 -- default.project.json
	H.startServer()
	local server = H.game:GetService("ServerScriptService").Server
	Profiles, Creatures = H.require(server.Profiles), H.require(server.Services.CreatureService)
	Events, Islands = H.require(server.Services.EventService), H.require(server.Services.IslandService)
end

---------------------------------------------------------------- helpers
local nextId = 100
local function join(name, veteran)
	nextId += 1
	local p = H.addPlayer(nextId, name)
	H.step(1.5)
	local profile = assert(Profiles.get(p), "profile not loaded")
	if veteran then
		profile.stats.playtime = 5000
		profile.shield["until"] = 0
	end
	return p, profile
end
local function ok(reply, msg)
	if not reply.ok then error(`{msg or "call"} failed: {reply.err}`, 2) end
	return reply.data
end
local function refused(reply, err)
	if reply.ok then error("expected " .. err .. " but it was accepted", 2) end
	if reply.err ~= err then error(`expected {err}, got {reply.err}`, 2) end
	assert(Locale.t(reply.err) ~= reply.err, reply.err .. " has no text")
end
local function latest(player, key)
	local value
	for _, r in H.remoteLog[player] or {} do if r.name == "State" and r.args[1] == key then value = r.args[2] end end
	return value
end
local function got(player, event, name)
	local found
	for _, r in H.remoteLog[player] or {} do
		if r.name == event and (r.args[1] == name or r.args[2] == name) then found = r.args end
	end
	return found
end
local function lastState(player, key)
	local found
	for _, r in H.remoteLog[player] do
		if r.name == "State" and r.args[1] == key then found = r.args[2] end
	end
	return found
end
local function slotAt(p, i) return Islands.slot(p, i) end
local function count(t) local n = 0 for _ in t do n += 1 end return n end
local function adult(p, profile, slot, species, stage)
	local uid = profile.slots[tostring(slot)] or ("made" .. p.UserId .. "_" .. slot)
	local c = Growth.new(uid, species, { vigor = 5, heart = 5, guile = 5 }, "none")
	c.stage = stage or 3
	profile.creatures[uid], profile.slots[tostring(slot)] = c, uid
	Creatures.refreshSlot(p, profile, slot)
	return c
end
local function root(p) return p.Character.HumanoidRootPart end
-- Walks in a straight line like a real client: no jump is bigger than the speed allows.
local function walk(p, to, speed)
	while (root(p).Position - to).Magnitude > 1 do
		local d = to - root(p).Position
		H.moveTo(p, root(p).Position + d.Unit * math.min(d.Magnitude, speed * 0.25))
		H.step(0.25, 0.05)
	end
end
local function clean(p) -- nothing of a theft is left on the thief
	H.eq(p:GetAttribute("Carrying"), "")
	H.eq(p.Character.Humanoid.WalkSpeed, H.game:GetService("StarterPlayer").CharacterWalkSpeed, "walk speed")
end
local function quiet() -- run at the end of every scenario
	H.eq(#H.warnings, 0, "warnings: " .. table.concat(H.warnings, " | "))
	H.eq(#H.errors, 0, "errors: " .. table.concat(H.errors, " | "))
end
local function theft(opts)
	start()
	local thief, tp = join("Thief", true)
	local victim, vp = join("Victim", true)
	adult(victim, vp, 1, "Frostkit") -- Rare: 9 coins/s, 3.5 s to lift
	H.moveTo(thief, slotAt(victim, 1).Position)
	local s = { thief = thief, tp = tp, victim = victim, vp = vp, before = count(vp.creatures) }
	if not (opts and opts.idle) then
		s.seconds = ok(H.call(thief, "StealBegin", victim, 1)).seconds
		if not (opts and opts.lift) then
			H.step(s.seconds)
			ok(H.call(thief, "StealFinish"))
		end
	end
	return s
end
local function backHome(s)
	H.eq(slotAt(s.victim, 1):GetAttribute("Status"), "home")
	H.eq(count(s.vp.creatures), s.before, "creatures of the victim")
	H.eq(count(s.vp.away), 0)
	H.eq(count(s.tp.seeds), 0)
	H.eq(count(s.tp.creatures), 1)
	quiet()
end

---------------------------------------------------------------- islands
H.test("an island is assigned, dressed and freed", function()
	start()
	H.eq(#H.game:GetService("Workspace").Islands:GetChildren(), 8)
	local a, ap = join("Ana")
	local b = join("Bea")
	local model = Islands.model(a)
	H.eq(model:GetAttribute("OwnerId"), a.UserId)
	H.eq(model.NameSign.Gui.Label.Text, "Ana")
	assert(a:GetAttribute("Island") ~= b:GetAttribute("Island"))
	H.eq(#model.Nests:GetChildren(), 4)
	H.eq(model.WorldTree:GetAttribute("Tier"), 1)
	assert((root(a).Position - model.SpawnPad.Position).Magnitude < 6, "spawns at home")
	H.eq(a:GetAttribute("Protected"), true)
	ap.coins = 1e6
	ap.upgrades.tree = 19
	ok(H.call(a, "BuyUpgrade", "tree"))
	ok(H.call(a, "BuyUpgrade", "slots"))
	ap.cosmetics.owned.decor_lantern = true
	ok(H.call(a, "PlaceDecor", 2, "decor_lantern"))
	H.step(0.5)
	H.eq(#model.Nests:GetChildren(), 5)
	H.eq(model.WorldTree:GetAttribute("Tier"), 3)
	assert(model:FindFirstChild("DecorItem2"), "decor placed")
	a:LoadCharacter()
	H.step(0.5)
	assert((root(a).Position - model.SpawnPad.Position).Magnitude < 6, "respawns at home")
	H.removePlayer(a)
	H.step(1)
	H.eq(model:GetAttribute("OwnerId"), 0)
	H.eq(model:FindFirstChild("DecorItem2"), nil)
	H.eq(#model.Nests:GetChildren(), 4)
	H.eq(model.Slots.Slot1:GetAttribute("Uid"), "")
	local c = join("Cloe")
	H.eq(Islands.model(c), model, "freed island is reused")
	quiet()
end)
H.test("a template with missing pieces only warns once", function()
	H.boot()
	World = H.require(H.game:GetService("ReplicatedStorage").Shared.Config.World)
	buildWorld()
	H.game:GetService("ServerStorage").Assets.IslandTemplate.TreeSpot:Destroy()
	H.startServer()
	H.addPlayer(1, "Ana")
	H.step(2)
	H.eq(#H.warnings, 1, table.concat(H.warnings, "|"))
	H.eq(#H.errors, 0)
end)

---------------------------------------------------------------- Wildlings
H.test("from seed to evolution in real time", function()
	start()
	local p, pr = join("Ana")
	ok(H.call(p, "Feed", 1, "berry", 5))
	H.eq(pr.stats.fed, 5)
	H.eq(pr.items.berry, 3)
	H.eq(slotAt(p, 1):GetAttribute("Stage"), 2)
	H.step(240)
	H.eq(slotAt(p, 1):GetAttribute("Stage"), 3, "passive growth finishes the job")
	H.eq(pr.stats.adults, 1)
	H.eq(pr.codex["Mossbun:base"], true)
	H.eq(pr.gems, 2)
	refused(H.call(p, "Evolve", 1), "err_no_items")
	pr.items.amberSap = 3
	pr.coins = 249
	refused(H.call(p, "Evolve", 1), "err_no_coins")
	H.eq(pr.items.amberSap, 3, "materials survive a refusal")
	pr.coins = 250
	H.eq(ok(H.call(p, "Evolve", 1)).form, "prime")
	H.eq(pr.items.amberSap, nil)
	H.eq(pr.codex["Mossbun:prime"], true)
	assert(got(p, "Fx", "Evolve"))
	refused(H.call(p, "Evolve", 1), "err_evolved")
	refused(H.call(p, "Feed", 1, "berry", 1), "err_evolved")
	quiet()
end)
H.test("a hidden mutation never leaves the server before the reveal", function()
	start()
	local p, pr = join("Ana")
	Profiles.addSeed(p, "Mossbun")
	local uid = next(pr.seeds)
	ok(H.call(p, "Plant", uid, 2))
	H.eq(count(pr.seeds), 0)
	local c = pr.creatures[uid]
	c.mutation = "golden"
	Creatures.changed(p, pr, 2)
	H.step(6)
	H.eq(slotAt(p, 2):GetAttribute("Mutation"), "none")
	H.eq(lastState(p, "creatures")[uid].mutation, "none")
	local plain = Economy.islandIncome({ pr.creatures[pr.slots["1"]], Creatures.publicCopy(c) }, 0, false)
	assert(math.abs(lastState(p, "income") - plain) < 1e-9, "the income does not give it away")
	Growth.add(c, 39.9 - c.growth)
	H.step(6)
	H.eq(c.stage, 2)
	H.eq(slotAt(p, 2):GetAttribute("Mutation"), "golden")
	H.eq(lastState(p, "creatures")[uid].mutation, "golden")
	H.eq(pr.codex["mutation:golden"], true)
	assert(got(p, "Fx", "Mutation"))
	quiet()
end)
H.test("nest and den rules", function()
	start()
	local p, pr = join("Ana")
	local first = pr.slots["1"]
	Profiles.addSeed(p, "Pebblit")
	local seed = next(pr.seeds)
	refused(H.call(p, "Plant", seed, 1), "err_nest_taken")
	refused(H.call(p, "Plant", seed, 9), "err_nest_locked")
	refused(H.call(p, "Plant", "nope", 2), "err_not_found")
	ok(H.call(p, "Store", 1))
	H.eq(slotAt(p, 1):GetAttribute("Uid"), "")
	ok(H.call(p, "Plant", seed, 1))
	ok(H.call(p, "Place", first, 1), "swap")
	H.eq(pr.slots["1"], first)
	refused(H.call(p, "Place", first, 2), "err_not_in_den")
	refused(H.call(p, "Release", first), "err_not_in_den")
	ok(H.call(p, "SetLocked", seed, true))
	refused(H.call(p, "Release", seed), "err_favorite")
	ok(H.call(p, "SetLocked", seed, false))
	local coins = pr.coins
	ok(H.call(p, "Release", seed))
	assert(pr.coins > coins and pr.coins - coins < 40, "release pays less than a seed costs")
	for i = 1, 24 do pr.creatures["d" .. i] = Growth.new("d" .. i, "Mossbun", { vigor = 5, heart = 5, guile = 5 }, "none") end
	refused(H.call(p, "Store", 1), "err_den_full")
	quiet()
end)
H.test("income fills the pot up to its cap, and collecting needs the pad", function()
	start()
	local p, pr = join("Ana")
	adult(p, pr, 1, "Solphinx", 4)
	pr.pot = 0
	H.step(10)
	local income = Creatures.income(p, pr)
	assert(math.abs(pr.pot - income * 10) < income * 1.6, `pot {pr.pot} income {income}`)
	H.step(1000)
	assert(math.abs(pr.pot - income * Balance.POT_SECONDS) < 1e-6, "pot is capped")
	H.moveTo(p, V3.new(0, 5, 0))
	refused(H.call(p, "Collect"), "err_too_far")
	H.moveTo(p, Islands.position(p, "CollectPad"))
	local coins = pr.coins
	local amount = ok(H.call(p, "Collect")).amount
	H.eq(pr.coins, coins + amount)
	refused(H.call(p, "Collect"), "err_pot_empty")
	H.moveTo(p, V3.new(0, 5, 0))
	pr.upgrades.collector = 1
	coins = pr.coins
	H.step(6)
	assert(pr.coins > coins, "the collector works alone")
	quiet()
end)
H.test("the feeder feeds the least grown, loved food first", function()
	start()
	local p, pr = join("Ana")
	local ahead, behind = adult(p, pr, 1, "Honeyowl", 2), adult(p, pr, 2, "Honeyowl", 1)
	pr.items = { sunfruit = 2, berry = 50 }
	pr.upgrades.feeder = 1
	H.step(5.5)
	H.eq(pr.items.sunfruit, nil, "loved food first")
	H.step(5)
	H.eq(pr.items.berry, 47, "then the most plentiful")
	assert(behind.diet.sun == 36 and behind.diet.leaf == 18, "both meals went to the baby")
	H.eq(ahead.diet.leaf, 0)
	quiet()
end)
H.test("offline earnings, growth and a stolen Wildling that came back meanwhile", function()
	start()
	local p, pr = join("Ana", true)
	local id = p.UserId
	adult(p, pr, 1, "Frostkit", 3)
	local young = adult(p, pr, 2, "Stagleaf", 1)
	pr.away[pr.slots["1"]] = H.epoch + H.now + 60
	local coins = pr.coins
	H.removePlayer(p)
	H.step(3600)
	H.warnings = {}
	p = H.addPlayer(id, "Ana")
	H.step(1.2)
	pr = Profiles.get(p)
	assert(got(p, "Notify", "toast_welcome_back"), "welcome toast")
	assert(got(p, "Notify", "toast_homecoming"), "homecoming toast")
	H.eq(count(pr.away), 0)
	local home = math.ceil(9 * Balance.STEAL_AWAY_SECONDS * Balance.STEAL_HOMECOMING)
	local offline = pr.coins - coins - home
	assert(math.abs(offline - (9 + 26 * 0.2) * 1.0 * 3600 * 0.5) < 60, "offline " .. offline)
	young = pr.creatures[young.uid]
	assert(math.abs(young.growth - 0.4 * 3600 * 0.5) < 5, "offline growth " .. young.growth)
	quiet()
end)

---------------------------------------------------------------- gathering and biomes
H.test("gathering checks distance, cooldown, biome and capacity", function()
	start()
	local p, pr = join("Ana")
	refused(H.call(p, "Gather", "forest1"), "err_too_far")
	refused(H.call(p, "Gather", "nope"), "err_not_found")
	H.moveTo(p, World.Biomes.forest.center + V3.new(35, 3, 90))
	local before = pr.items.berry
	local data = ok(H.call(p, "Gather", "forest1"))
	assert(data.items.berry >= 2 and pr.items.berry == before + data.items.berry)
	assert(pr.stats.gathered >= 2)
	refused(H.call(p, "Gather", "forest1"), "err_cooldown")
	H.step(data.cooldown)
	pr.items = { berry = 59 }
	H.eq(ok(H.call(p, "Gather", "forest1")).items.berry, 1, "only what fits")
	H.step(data.cooldown)
	refused(H.call(p, "Gather", "forest1"), "err_full")
	H.moveTo(p, World.Biomes.desert.center + V3.new(30, 3, 90))
	refused(H.call(p, "Gather", "desert1"), "err_locked")
	quiet()
end)
H.test("wild seeds follow the biome and stay common", function()
	start()
	local gather = H.require(H.game:GetService("ServerScriptService").Server.Services.GatherService)
	local hits = {}
	for _ = 1, 4000 do
		local id = gather.rollSpecies("forest")
		H.eq(Species.byId[id].biome, "forest")
		hits[id] = (hits[id] or 0) + 1
	end
	assert(hits.Mossbun > 1000 and (hits.Stagleaf or 0) < 80, "low rarity wins")
	for _, biome in { "secret", "arena" } do H.eq(Species.byId[gather.rollSpecies(biome)].source, "egg") end
	quiet()
end)
H.test("areas open in order, for coins, and guard their plants", function()
	start()
	local p, pr = join("Ana")
	H.moveTo(p, World.Biomes.forest.center + V3.new(35, 3, 0))
	refused(H.call(p, "Gather", "forest_deep"), "err_locked")
	refused(H.call(p, "UnlockBiome", "forest3"), "err_locked")
	pr.coins = 249
	H.step(1)
	refused(H.call(p, "UnlockBiome", "forest2"), "err_no_coins")
	pr.coins = 251
	H.step(1)
	ok(H.call(p, "UnlockBiome", "forest2"))
	H.eq(pr.coins, 1)
	H.step(1)
	refused(H.call(p, "UnlockBiome", "forest2"), "err_owned")
	pr.coins = 1e9
	H.step(1)
	refused(H.call(p, "UnlockBiome", "desert2"), "err_locked")
	ok(H.call(p, "Gather", "forest_deep"))
	quiet()
end)
H.test("wild eggs: own eggs, distance, walls, full bag and a new one later", function()
	start()
	local Eggs = H.require(S.Config.Eggs)
	local p, pr = join("Ana")
	local function mine(area)
		H.step(0.5)
		local list = {}
		for id, egg in latest(p, "eggs") do if egg.area == area then table.insert(list, { id = id, egg = egg }) end end
		return list
	end
	H.eq(#mine("forest"), Eggs.PER_AREA) H.eq(#mine("forest3"), Eggs.PER_AREA) H.eq(#mine("desert"), 0, "a closed biome sends nothing")
	local first, deep = mine("forest")[1], mine("forest2")[1]
	H.eq(first.egg.species, nil, "the species stays secret")
	refused(H.call(p, "PickEgg", first.id), "err_too_far")
	refused(H.call(p, "PickEgg", "nope"), "err_not_found")
	H.moveTo(p, deep.egg.position)
	refused(H.call(p, "PickEgg", deep.id), "err_locked")
	H.moveTo(p, first.egg.position)
	local species = ok(H.call(p, "PickEgg", first.id)).species
	H.eq(Species.byId[species].rarity, first.egg.rarity)
	H.eq(count(pr.seeds), 1)
	refused(H.call(p, "PickEgg", first.id), "err_not_found")
	H.eq(#mine("forest"), Eggs.PER_AREA - 1)
	H.step(Eggs.RESPAWN + 2)
	H.eq(#mine("forest"), Eggs.PER_AREA)
	local P = H.require(H.game:GetService("ServerScriptService").Server.Profiles)
	while P.addSeed(p, "Mossbun") do end
	local full = mine("forest")[1]
	H.moveTo(p, full.egg.position)
	refused(H.call(p, "PickEgg", full.id), "err_seeds_full")
	H.eq(#mine("forest"), Eggs.PER_AREA, "a refused egg stays")
	quiet()
end)
H.test("published egg odds add up to 100 and are what the roll uses", function()
	start()
	local Eggs = H.require(S.Config.Eggs)
	for _, area in World.Areas do
		local sum, hits = 0, {}
		for _, row in Eggs.byArea[area.id] do
			sum += row.weight
			assert(Species.byId[row.id].source == "egg" and Species.byId[row.id].biome == area.biome, row.id)
		end
		assert(math.abs(sum - 100) < 1e-6, area.id .. " adds up to " .. sum)
		for i = 0, 9999 do local id = Eggs.roll(area.id, i / 10000) hits[id] = (hits[id] or 0) + 1 end
		for _, row in Eggs.byArea[area.id] do assert(math.abs(hits[row.id] / 100 - row.weight) < 0.02, area.id .. " " .. row.id) end
	end
end)
H.test("travel, biome gates, runes and the altar", function()
	start()
	local p, pr = join("Ana")
	ok(H.call(p, "Travel", "forest"))
	assert((root(p).Position - (World.Biomes.forest.center + V3.new(0, 4, 26))).Magnitude < 1, "arrives in front of the way back")
	H.step(1)
	refused(H.call(p, "Travel", "home"), "err_cooldown")
	H.step(3)
	refused(H.call(p, "Travel", "desert"), "err_locked")
	refused(H.call(p, "Travel", "moon"), "err_not_found")
	refused(H.call(p, "UnlockBiome", "desert"), "err_need_discoveries")
	pr.stats.discovered = 12
	H.step(1)
	refused(H.call(p, "UnlockBiome", "desert"), "err_no_coins")
	pr.coins = 6001
	H.step(1)
	ok(H.call(p, "UnlockBiome", "desert"))
	H.eq(pr.coins, 1)
	H.step(1)
	refused(H.call(p, "UnlockBiome", "secret"), "err_need_runes")
	pr.biomes.frost = true
	refused(H.call(p, "TouchRune", "desert"), "err_too_far")
	for i, id in { "forest", "desert", "frost" } do
		H.moveTo(p, World.Biomes[id].center + V3.new(0, 3, 98))
		H.eq(ok(H.call(p, "TouchRune", id)).count, i)
		H.step(1)
	end
	H.eq(pr.biomes.secret, true)
	refused(H.call(p, "Craft", "Worldroot"), "err_too_far")
	H.moveTo(p, World.Biomes.secret.center + V3.new(0, 3, 5))
	H.step(1)
	refused(H.call(p, "Craft", "Worldroot"), "err_no_items")
	pr.items = { amberSap = 41, sunstone = 15, frostCore = 15, starShard = 10 }
	H.step(1)
	ok(H.call(p, "Craft", "Worldroot"))
	H.eq(pr.items.amberSap, 1)
	H.eq(pr.items.starShard, nil)
	H.step(1)
	refused(H.call(p, "Craft", "Primordia"), "err_primordia")
	pr.upgrades.tree = 20
	H.step(1)
	ok(H.call(p, "Craft", "Primordia"))
	H.step(1)
	refused(H.call(p, "Craft", "Primordia"), "err_owned")
	H.step(1)
	refused(H.call(p, "Craft", "Mossbun"), "err_not_found")
	H.eq(count(pr.seeds), 2)
	H.step(3)
	local host = join("Bea")
	ok(H.call(p, "Visit", host))
	assert((root(p).Position - Islands.position(host, "Gate")).Magnitude < 6, "visits arrive at the gate")
	quiet()
end)

---------------------------------------------------------------- stealing
H.test("a full theft: echo seed, bounty, away, homecoming", function()
	local s = theft()
	H.eq(slotAt(s.victim, 1):GetAttribute("Status"), "away")
	H.eq(s.thief:GetAttribute("Carrying"), "Frostkit|3|base|none")
	assert(s.thief.Character.Humanoid.WalkSpeed < 14, "slower while carrying")
	assert(got(s.victim, "Notify", "toast_steal_alarm") and got(s.victim, "Fx", "StealStart"))
	refused(H.call(s.thief, "Travel", "home"), "err_carrying")
	refused(H.call(s.victim, "Store", 1), "err_away")
	refused(H.call(s.victim, "RaiseShield"), "err_steal_active")
	local coins, theirs = s.tp.coins, s.vp.coins
	local cap = math.ceil(Creatures.income(s.thief, s.tp) * 600 + 500)
	assert(cap < 9 * Balance.STEAL_COIN_SECONDS)
	walk(s.thief, Islands.position(s.thief, "Gate"), 12)
	H.step(0.5)
	clean(s.thief)
	H.eq(s.tp.stats.stolen, 1)
	H.eq(s.tp.coins, coins + cap, "bounty is capped by the thief's own income")
	local _, seed = next(s.tp.seeds)
	H.eq(seed.species, "Frostkit")
	H.eq(seed.wild, true)
	for _, v in seed.stats do assert(v >= 3 and v <= 7) end
	H.eq(count(s.vp.creatures), s.before, "the victim still owns it")
	H.eq(count(s.tp.creatures), 1, "and the thief does not")
	H.eq(count(s.vp.away), 1)
	H.eq(slotAt(s.victim, 1):GetAttribute("Status"), "away")
	assert(s.vp.shield["until"] > H.epoch + H.now + 170, "automatic shield")
	H.eq(Creatures.income(s.victim, s.vp), 0)
	refused(H.call(s.victim, "Feed", 1, "berry", 1), "err_away")
	H.step(Balance.STEAL_AWAY_SECONDS + 1)
	H.eq(slotAt(s.victim, 1):GetAttribute("Status"), "home")
	H.eq(s.vp.coins, theirs + 9 * 180 * 1.5, "compensation")
	quiet()
end)
H.test("the owner tags the thief", function()
	local s = theft()
	H.moveTo(s.victim, root(s.thief).Position + V3.new(20, 0, 0))
	refused(H.call(s.victim, "TagThief", s.thief), "err_too_far")
	H.moveTo(s.victim, root(s.thief).Position + V3.new(5, 0, 0))
	local coins = s.vp.coins
	ok(H.call(s.victim, "TagThief", s.thief))
	assert(s.vp.coins > coins)
	H.eq(s.vp.stats.defended, 1)
	assert(got(s.thief, "Fx", "Recovered") and got(s.victim, "Fx", "Recovered"))
	clean(s.thief)
	backHome(s)
	refused(H.call(s.victim, "TagThief", s.thief), "err_not_stealing")
end)
H.test("a friend can tag, a stranger cannot", function()
	local s = theft()
	local pal, palProfile = join("Pal")
	local stranger = join("Stranger")
	H.friends(pal, s.victim)
	for _, p in { pal, stranger } do H.moveTo(p, root(s.thief).Position) end
	refused(H.call(stranger, "TagThief", s.thief), "err_not_friend")
	refused(H.call(s.thief, "TagThief", s.thief), "err_not_stealing")
	assert(s.thief:GetAttribute("Carrying") ~= "")
	ok(H.call(pal, "TagThief", s.thief))
	H.eq(palProfile.stats.defended, 1)
	assert(got(s.victim, "Notify", "toast_friend_defended"))
	clean(s.thief)
	backHome(s)
end)
H.test("carrying for too long loses the Wildling", function()
	local s = theft()
	H.step(Balance.STEAL_CARRY_SECONDS + 0.5)
	clean(s.thief)
	backHome(s)
end)
H.test("the thief leaves, dies or respawns", function()
	local s = theft()
	H.removePlayer(s.thief)
	backHome(s)
	s = theft()
	s.thief.Character.Humanoid.Health = 0
	H.step(0.3)
	backHome(s)
	s = theft()
	s.thief:LoadCharacter()
	H.step(0.3)
	clean(s.thief)
	backHome(s)
end)
H.test("teleporting or racing to the gate does not pay", function()
	local s = theft()
	H.moveTo(s.thief, Islands.position(s.thief, "Gate"))
	H.step(0.5)
	clean(s.thief)
	backHome(s)
	s = theft()
	walk(s.thief, Islands.position(s.thief, "Gate"), 150) -- under the teleport limit, far above any legal speed
	H.step(0.3)
	assert(s.thief:GetAttribute("Carrying") ~= "" and s.tp.stats.stolen == 0, "arriving impossibly early is not a win yet")
	quiet()
end)
H.test("the lift must be held, in range, and claimed in time", function()
	local s = theft({ lift = true })
	H.eq(slotAt(s.victim, 1):GetAttribute("Status"), "held")
	refused(H.call(s.thief, "StealFinish"), "err_too_soon")
	H.moveTo(s.thief, slotAt(s.victim, 1).Position + V3.new(0, 0, 30))
	H.step(0.3)
	backHome(s)
	refused(H.call(s.thief, "StealFinish"), "err_not_stealing")
	refused(H.call(s.thief, "StealBegin", s.victim, 1), "err_too_far")
	H.moveTo(s.thief, slotAt(s.victim, 1).Position)
	refused(H.call(s.thief, "StealBegin", s.victim, 1), "err_cooldown")
	H.step(10)
	ok(H.call(s.thief, "StealBegin", s.victim, 1))
	ok(H.call(s.thief, "StealCancel"))
	backHome(s)
	H.step(10)
	ok(H.call(s.thief, "StealBegin", s.victim, 1))
	H.step(20)
	backHome(s)
end)
H.test("travelling away while lifting drops it", function()
	local s = theft({ lift = true })
	ok(H.call(s.thief, "Travel", "home"))
	backHome(s)
end)
H.test("who and what can be robbed", function()
	local s = theft({ idle = true })
	refused(H.call(s.thief, "StealBegin", s.thief, 1), "err_self")
	refused(H.call(s.thief, "StealBegin", s.victim, 3), "err_nest_empty")
	s.tp.stats.playtime = 10
	H.step(1)
	refused(H.call(s.thief, "StealBegin", s.victim, 1), "err_steal_new")
	s.tp.stats.playtime, s.vp.stats.playtime = 5000, 10
	refused(H.call(s.thief, "StealBegin", s.victim, 1), "err_protected")
	H.step(6)
	H.eq(s.victim:GetAttribute("Protected"), true)
	s.vp.stats.playtime = 5000
	H.step(6)
	H.eq(s.victim:GetAttribute("Protected"), false)
	local c = adult(s.victim, s.vp, 1, "Frostkit", 1)
	refused(H.call(s.thief, "StealBegin", s.victim, 1), "err_too_young")
	c.stage = 3
	c.locked = true -- a trade lock is not an anti-theft device
	H.step(1)
	s.seconds = ok(H.call(s.thief, "StealBegin", s.victim, 1)).seconds
	assert(math.abs(s.seconds - 3.5) < 1e-6, "steal time " .. s.seconds)
	local other, op = join("Other", true)
	H.moveTo(other, slotAt(s.victim, 1).Position)
	refused(H.call(other, "StealBegin", s.victim, 1), "err_steal_taken")
	H.eq(op.stats.stealAttempts, 0)
	quiet()
end)
H.test("cooldowns per thief and per pair", function()
	local s = theft()
	H.moveTo(s.victim, root(s.thief).Position)
	ok(H.call(s.victim, "TagThief", s.thief))
	local other, op = join("Other", true)
	adult(other, op, 1, "Frostkit")
	H.moveTo(s.thief, slotAt(other, 1).Position)
	refused(H.call(s.thief, "StealBegin", other, 1), "err_cooldown")
	H.step(Balance.STEAL_COOLDOWN)
	ok(H.call(s.thief, "StealBegin", other, 1))
	ok(H.call(s.thief, "StealCancel"))
	H.step(15)
	H.moveTo(s.thief, slotAt(s.victim, 1).Position)
	refused(H.call(s.thief, "StealBegin", s.victim, 1), "err_cooldown")
	H.step(Balance.STEAL_VICTIM_COOLDOWN)
	ok(H.call(s.thief, "StealBegin", s.victim, 1))
	quiet()
end)
H.test("shields: on join, raised, cooling down, and dropped by raiding", function()
	start()
	local v, vp = join("Victim")
	vp.stats.playtime = 5000
	assert(vp.shield["until"] > H.epoch + H.now + 80, "shield on join")
	H.eq(Islands.model(v):GetAttribute("ShieldUntil"), vp.shield["until"])
	local t = join("Thief", true)
	adult(v, vp, 1, "Frostkit")
	H.moveTo(t, slotAt(v, 1).Position)
	refused(H.call(t, "StealBegin", v, 1), "err_shielded")
	H.step(Balance.JOIN_SHIELD)
	local ends = ok(H.call(v, "RaiseShield"))["until"]
	assert(math.abs(ends - (H.epoch + H.now + 60)) < 1)
	refused(H.call(t, "StealBegin", v, 1), "err_shielded")
	H.step(61)
	refused(H.call(v, "RaiseShield"), "err_cooldown")
	H.step(Balance.SHIELD_COOLDOWN)
	ok(H.call(v, "RaiseShield"))
	local tp = Profiles.get(t)
	adult(t, tp, 1, "Frostkit")
	tp.shield["until"] = 0
	H.moveTo(v, slotAt(t, 1).Position)
	ok(H.call(v, "StealBegin", t, 1))
	assert(vp.shield["until"] <= H.epoch + H.now, "raiding drops the shield")
	ok(H.call(t, "StealBegin", v, 1), "and the raider can be raided")
	quiet()
end)
H.test("the owner leaves mid-theft and rejoins with everything", function()
	local s = theft()
	local id, uid = s.victim.UserId, s.vp.slots["1"]
	H.removePlayer(s.victim)
	H.step(0.5)
	clean(s.thief)
	H.eq(count(s.tp.seeds), 0)
	local again = H.addPlayer(id, "Victim")
	H.step(1.5)
	local profile = Profiles.get(again)
	assert(profile.creatures[uid], "still owned")
	H.eq(slotAt(again, 1):GetAttribute("Status"), "home")
	quiet()
end)
H.test("an away Wildling survives a rejoin", function()
	local s = theft()
	walk(s.thief, Islands.position(s.thief, "Gate"), 12)
	H.step(0.5)
	local id = s.victim.UserId
	H.removePlayer(s.victim)
	H.step(5)
	local again = H.addPlayer(id, "Victim")
	H.step(1.5)
	H.eq(slotAt(again, 1):GetAttribute("Status"), "away")
	H.step(Balance.STEAL_AWAY_SECONDS)
	H.eq(slotAt(again, 1):GetAttribute("Status"), "home")
	H.eq(count(Profiles.get(again).creatures), s.before)
	quiet()
end)
H.test("random raids never create or destroy a Wildling", function()
	start()
	local rng, everyone = H.env.Random.new(11), {}
	for i = 1, 4 do
		local p, pr = join("R" .. i, true)
		for slot = 1, 3 do adult(p, pr, slot, "Frostkit") end
		everyone[i] = { p = p, pr = pr }
	end
	local wins, falls = 0, 0
	for _ = 1, 40 do
		local a, b = everyone[rng:NextInteger(1, 4)], everyone[rng:NextInteger(1, 4)]
		b.pr.shield["until"] = 0
		local slot = rng:NextInteger(1, 3)
		H.moveTo(a.p, slotAt(b.p, slot).Position)
		local r = H.call(a.p, "StealBegin", b.p, slot)
		if r.ok then
			H.step(r.data.seconds)
			H.call(a.p, "StealFinish")
			local fate = rng:NextInteger(1, 4)
			if fate == 1 then
				a.p:LoadCharacter()
			elseif fate == 2 then
				H.moveTo(b.p, root(a.p).Position)
				H.call(b.p, "TagThief", a.p)
			else
				walk(a.p, Islands.position(a.p, "Gate"), 12)
			end
			H.step(0.5)
		end
		H.step(rng:NextInteger(5, 60))
	end
	for _, e in everyone do
		H.eq(count(e.pr.creatures), 3)
		H.eq(count(e.pr.seeds), e.pr.stats.stolen, "one echo per successful theft")
		wins += e.pr.stats.stolen
		falls += e.pr.stats.stealAttempts - e.pr.stats.stolen
	end
	assert(wins >= 3 and falls >= 3, `both outcomes happened ({wins}/{falls})`)
	quiet()
end)

---------------------------------------------------------------- events
local function runEvent(id, play)
	start()
	local a, ap = join("Ana")
	local b, bp = join("Bea")
	local idle = join("Idle")
	assert(Events.begin(id))
	H.step(0.5)
	local first
	for _, r in H.remoteLog[a] do if r.name == "Event" then first = first or r.args[1] end end
	H.eq(first.phase, "warning")
	H.eq(first.id, id)
	refused(H.call(a, "EventAction", "x"), "err_event_over")
	H.step(20.5)
	local function state(p)
		local last
		for _, r in H.remoteLog[p] do if r.name == "Event" then last = r.args[1] end end
		return last
	end
	H.eq(state(a).phase, "active")
	local before = { a = ap.coins, b = bp.coins, idle = Profiles.get(idle).coins }
	play({ a = a, ap = ap, b = b, bp = bp, state = state })
	return { a = a, ap = ap, b = b, bp = bp, idle = idle, before = before, state = state }
end
local function hitSome(p, state, n, foreign)
	local hits = 0
	for _ = 1, 400 do
		local current = state(p)
		if hits >= n or not current then break end
		for id, t in current.targets do
			if hits < n and (t.landsAt or 0) <= H.epoch + H.now then
				H.moveTo(p, if foreign then t.position + V3.new(40, 0, 0) else t.position + V3.new(0, 0, 10))
				local r = H.call(p, "EventAction", id)
				if foreign then refused(r, "err_too_far") return end
				hits += if r.ok then 1 else 0
			end
			H.step(0.25)
		end
		H.step(0.25)
	end
	H.eq(hits, n, "hits landed")
end
local function rewarded(e, shards)
	H.eq(e.state(e.a), nil, "event over")
	assert(e.ap.coins > e.before.a and e.bp.coins > e.before.b, "everyone who scored is paid")
	assert(e.ap.coins - e.before.a >= e.bp.coins - e.before.b, "more work, more coins")
	assert((e.ap.items.starShard or 0) >= shards, "shards")
	H.eq(Profiles.get(e.idle).coins, e.before.idle, "watching is not taking part")
	quiet()
end
for _, id in { "seedrain", "meteor", "invasion" } do
	H.test(`event {id} from warning to rewards`, function()
		local e = runEvent(id, function(s)
			hitSome(s.a, s.state, 1, true)
			hitSome(s.a, s.state, 12)
			hitSome(s.b, s.state, 3)
			H.eq(s.ap.stats.eventPoints, 12)
			H.eq(s.state(s.a).points, 12)
			H.step(100)
		end)
		rewarded(e, 1)
	end)
end
H.test("event boss: calmed with food", function()
	local e = runEvent("boss", function(s)
		for _, p in { s.a, s.b } do H.moveTo(p, World.Biomes.arena.center + V3.new(20, 0, 0)) end
		s.ap.items, s.bp.items = { berry = 5 }, {}
		local id = next(s.state(s.a).targets)
		refused(H.call(s.b, "EventAction", id), "err_no_food")
		s.bp.items = { honeymelon = 60 }
		s.ap.items = { emberpepper = 60 }
		ok(H.call(s.a, "EventAction", id))
		H.eq(s.ap.items.emberpepper, 59)
		for _ = 1, 200 do
			if not s.state(s.a) then break end
			H.step(0.25)
			H.call(s.a, "EventAction", id)
			if s.bp.stats.eventPoints < 3 then H.call(s.b, "EventAction", id) end
		end
	end)
	rewarded(e, 1)
	assert(got(e.idle, "Fx", "Fireworks"))
end)
H.test("event boss: failing still pays a little", function()
	local e = runEvent("boss", function(s)
		H.moveTo(s.a, World.Biomes.arena.center)
		H.moveTo(s.b, World.Biomes.arena.center)
		local id = next(s.state(s.a).targets)
		ok(H.call(s.a, "EventAction", id))
		ok(H.call(s.b, "EventAction", id))
		H.step(151)
	end)
	rewarded(e, 1)
	assert(got(e.a, "Notify", "toast_event_failed"))
	H.eq(count(e.ap.seeds), 0)
end)
H.test("the schedule starts alone and never repeats an event back to back", function()
	start()
	local p = join("Ana")
	local order = {}
	for _ = 1, 60 do
		H.step(60, 0.25)
		for _, r in H.remoteLog[p] do
			if r.name == "Notify" and r.args[2] == "toast_event_soon" then table.insert(order, r.args[3].event) end
		end
		H.remoteLog[p] = {}
	end
	assert(#order >= 5, "events in an hour: " .. #order)
	for i = 2, #order do assert(order[i] ~= order[i - 1], "repeated " .. order[i]) end
	quiet()
end)
H.test("a player joining mid-event sees it", function()
	start()
	join("Ana")
	Events.begin("seedrain")
	H.step(25)
	local late = join("Late")
	local seen
	for _, r in H.remoteLog[late] do if r.name == "Event" then seen = r.args[1] end end
	H.eq(seen.phase, "active")
	quiet()
end)

---------------------------------------------------------------- texts and the built map
H.test("every key sent by gameplay has a text", function()
	local dir = "src/server/"
	for _, folder in { "Services/", "Events/" } do
		for _, file in fs.readDir(dir .. folder) do
			for key in string.gmatch(fs.readFile(dir .. folder .. file), '"((%l+)_[%l_]+)"') do
				if string.match(key, "^err_") or string.match(key, "^toast_") then
					assert(Locale.t(key) ~= key, `{file}: {key}`)
				end
			end
		end
	end
end)
if fs.isFile("assets/Map.rbxm") and fs.isFile("assets/ServerAssets.rbxm") then
	H.test("the built map works with the services", function()
		start({ assets = true })
		local p, pr = join("Ana")
		quiet()
		for i = 1, 12 do assert(slotAt(p, i), "Slot" .. i) end
		for _, name in { "Gate", "CollectPad", "SpawnPad", "TreeSpot" } do
			assert(Islands.model(p):FindFirstChild(name), name)
		end
		for id in World.Biomes do pr.biomes[id] = true end
		for id in World.areaById do pr.biomes[id] = true end
		local nodes = 0
		for _, node in H.game:GetService("CollectionService"):GetTagged("ResourceNode") do
			nodes += 1
			if nodes % 10 == 1 then
				pr.items = {}
				H.moveTo(p, node:GetPivot().Position + V3.new(0, 3, 4))
				ok(H.call(p, "Gather", node:GetAttribute("NodeId")), node:GetAttribute("NodeId"))
				H.step(0.3)
			end
		end
		assert(nodes >= 40, "nodes " .. nodes)
		for id, b in World.Biomes do
			H.step(3.5)
			ok(H.call(p, "Travel", id))
			assert((root(p).Position - b.center).Magnitude < 330, id)
		end
		quiet()
	end)
end
H.finish()
