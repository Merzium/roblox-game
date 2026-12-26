-- Gameplay services on the real server code: objects on the map, carrying, plots, money, stealing and events.
local fs = require("@lune/fs")
local H = require("./harness")
local V3, CF = H.roblox.Vector3, H.roblox.CFrame

local S, World, Balance, Economy, Drops, Species, Locale
local Profiles, Creatures, Events, Islands, DropService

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
	local folders = {}
	for _, name in { "Slots", "Nests", "Decor", "Lands", "Fences", "Alarms" } do folders[name] = group("Folder", name, t) end
	for i = 1, 24 do
		local at = V3.new((i - 12.5) * 6, 2, 10)
		part("Slot" .. i, folders.Slots, at)
		part("Pad", group("Model", "Nest" .. i, folders.Nests), at)
	end
	for name, n in { Lands = 4, Fences = 3, Alarms = 3 } do
		for i = 1, n do part("Piece", group("Model", string.sub(name, 1, -2) .. i, folders[name]), V3.new(i * 5, 0, 60)) end
	end
	for i = 1, 6 do part("Decor" .. i, folders.Decor, V3.new(i * 4, 0, 30)) end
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
	local function drops(center, zs, n)
		for _, z in zs do
			for i = 1, n do group("Attachment", "Spot", part("DropSpots", map, center + V3.new(-60 + i * 6, 0, z))):AddTag("DropSpot") end
		end
	end
	drops(V3.new(0, 0, 0), { 0 }, 20)
	drops(World.Biomes.secret.center, { 20 }, 10)
	for _, id in { "forest", "desert", "frost" } do
		drops(World.Biomes[id].center, { 110, 0, -90 }, 8)
		part("Rune", map, World.Biomes[id].center + V3.new(0, 0, 100), { RuneId = id }, "Rune")
		part("Return", map, World.Biomes[id].center + V3.new(0, 6, 40), { To = "lobby" }, "Portal")
	end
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
	Economy, Drops, Species, Locale = H.require(S.Logic.Economy), H.require(S.Config.Drops), H.require(S.Config.Species), H.require(S.Locale)
	if not (opts and opts.assets) then buildWorld() end
	H.game:GetService("StarterPlayer").CharacterWalkSpeed = 18 -- default.project.json
	H.startServer()
	local server = H.game:GetService("ServerScriptService").Server
	Profiles, Creatures = H.require(server.Profiles), H.require(server.Services.CreatureService)
	Events, Islands, DropService = H.require(server.Services.EventService), H.require(server.Services.IslandService), H.require(server.Services.DropService)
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
local function got(player, event, name)
	local found
	for _, r in H.remoteLog[player] or {} do
		if r.name == event and (r.args[1] == name or r.args[2] == name) then found = r.args end
	end
	return found
end
local function slotAt(p, i) return Islands.slot(p, i) end
local function count(t) local n = 0 for _ in t do n += 1 end return n end
local function object(p, profile, slot, species, level, mutation) -- on a pedestal, in place of whatever was there
	local uid = profile.slots[tostring(slot)] or ("made" .. p.UserId .. "_" .. slot)
	local o = { uid = uid, species = species, level = level or 1, mutation = mutation or "none", locked = false, echo = false }
	profile.creatures[uid], profile.slots[tostring(slot)] = o, uid
	Creatures.refreshSlot(p, profile, slot)
	return o
end
local function root(p) return p.Character.HumanoidRootPart end
local UP = V3.new(0, 3, 0)
local function dropAt(species, position, options)
	options = options or {}
	options.species, options.mutation = species, options.mutation or "none"
	return H.asServer(DropService.add, "lobby", position, options)
end
-- Something in the hands of p, found at `position` (default: the plaza).
local function hold(p, species, position)
	position = position or V3.new(0, 0, 30)
	H.moveTo(p, position + UP)
	H.step(0.3)
	return ok(H.call(p, "PickUp", dropAt(species, position)), "PickUp")
end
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
	object(victim, vp, 1, "HaloNovice") -- Rare: 20 coins/s, 3.5 s to lift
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
	H.eq(#model.Nests:GetChildren(), 6)
	H.eq(model.WorldTree:GetAttribute("Tier"), 1)
	assert((root(a).Position - model.SpawnPad.Position).Magnitude < 6, "spawns at home")
	H.eq(a:GetAttribute("Protected"), true)
	ap.coins = 1e9
	ap.upgrades.tree = 19
	ok(H.call(a, "BuyUpgrade", "tree"))
	ok(H.call(a, "BuyUpgrade", "land"))
	ok(H.call(a, "BuyUpgrade", "fence"))
	ok(H.call(a, "BuyUpgrade", "alarm"))
	ap.cosmetics.owned.decor_lantern = true
	ok(H.call(a, "PlaceDecor", 2, "decor_lantern"))
	H.step(0.5)
	H.eq(#model.Nests:GetChildren(), 10)
	H.eq(#model.Lands:GetChildren(), 1)
	H.eq(#model.Fences:GetChildren(), 1)
	H.eq(#model.Alarms:GetChildren(), 1)
	assert(got(a, "Fx", "Expand"))
	H.eq(model.WorldTree:GetAttribute("Tier"), 3)
	assert(model:FindFirstChild("DecorItem2"), "decor placed")
	a:LoadCharacter()
	H.step(0.5)
	assert((root(a).Position - model.SpawnPad.Position).Magnitude < 6, "respawns at home")
	H.removePlayer(a)
	H.step(1)
	H.eq(model:GetAttribute("OwnerId"), 0)
	H.eq(model:FindFirstChild("DecorItem2"), nil)
	H.eq(#model.Nests:GetChildren(), 6)
	H.eq(#model.Lands:GetChildren() + #model.Fences:GetChildren() + #model.Alarms:GetChildren(), 0)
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

---------------------------------------------------------------- the loop
H.test("find, carry, place, earn and level up: the first minute", function()
	start()
	local p, pr = join("Ana")
	local position = V3.new(10, 0, 20)
	local id = dropAt("Keywarden", position)
	refused(H.call(p, "PickUp", id), "err_too_far")
	refused(H.call(p, "PickUp", "nope"), "err_taken")
	refused(H.call(p, "StoreCarried"), "err_hands_empty")
	refused(H.call(p, "PlaceCarried", 2), "err_hands_empty")
	H.moveTo(p, position + UP)
	H.eq(ok(H.call(p, "PickUp", id)).species, "Keywarden")
	H.eq(DropService.get(id), nil)
	H.eq(H.game:GetService("ReplicatedStorage").Drops:FindFirstChild(id), nil)
	H.eq(p:GetAttribute("Carrying"), "Keywarden|1|none")
	assert(p.Character.Humanoid.WalkSpeed < 18, "a little slower")
	H.eq(pr.stats.picked, 1)
	H.eq(count(pr.creatures), 1, "not mine until it is placed")
	refused(H.call(p, "StoreCarried"), "err_not_home")
	refused(H.call(p, "PlaceCarried", 2), "err_too_far")
	walk(p, slotAt(p, 2).Position + UP, 18)
	refused(H.call(p, "PlaceCarried", 7), "err_nest_locked")
	ok(H.call(p, "PlaceCarried", 2))
	clean(p)
	H.eq(slotAt(p, 2):GetAttribute("Species"), "Keywarden")
	H.eq(pr.codex["Keywarden:none"], true)
	H.eq(pr.stats.placed, 1)
	assert(got(p, "Fx", "Discover") and got(p, "Fx", "Placed"))
	H.eq(Creatures.income(p, pr), 6, "Common 1 + Uncommon 5")
	pr.pot = 0
	H.step(10)
	assert(pr.pot >= 54 and pr.pot <= 66, "pot " .. pr.pot)
	H.moveTo(p, Islands.position(p, "CollectPad"))
	ok(H.call(p, "Collect"))
	pr.coins = 720
	local uid = pr.slots["2"]
	H.eq(ok(H.call(p, "LevelUp", uid, 9)).level, 3, "as many as the coins allow: 300 + 405")
	H.eq(pr.coins, 15)
	refused(H.call(p, "LevelUp", uid, 1), "err_no_coins")
	assert(math.abs(Creatures.income(p, pr) - 8) < 1e-9, "level 3 earns 40 % more")
	H.eq(slotAt(p, 2):GetAttribute("Level"), 3)
	quiet()
end)
H.test("the map starts full, refills, expires and respects closed areas", function()
	start()
	local p, pr = join("Ana")
	local function inArea(area)
		local list = {}
		for _, node in H.game:GetService("ReplicatedStorage").Drops:GetChildren() do if node:GetAttribute("Area") == area then table.insert(list, node) end end
		return list
	end
	local function full(area, cap) -- some may have expired together: each place takes Drops.EVERY to fill again
		local waited = 0
		while #inArea(area) < cap and waited < cap * Drops.EVERY do H.step(0.5) waited += 0.5 end
		H.eq(#inArea(area), cap, area)
	end
	H.eq(#inArea("lobby"), Drops.IN_LOBBY)
	for _, area in World.Areas do H.eq(#inArea(area.id), Drops.PER_AREA, area.id) end
	H.eq(#inArea("secret"), Drops.PER_AREA)
	for _, node in inArea("lobby") do H.asServer(DropService.remove, node.Name) end
	H.step(Drops.EVERY * Drops.IN_LOBBY + 2)
	full("lobby", Drops.IN_LOBBY)
	local old = inArea("forest")[1].Name
	H.step(130)
	H.eq(DropService.get(old), nil, "nothing waits for ever")
	full("forest", Drops.PER_AREA)
	for area, err in { forest2 = "err_locked", desert = "err_locked", secret = "err_locked" } do
		local node = inArea(area)[1]
		H.moveTo(p, node:GetAttribute("Position"))
		refused(H.call(p, "PickUp", node.Name), err)
	end
	pr.biomes.forest2 = true
	local node = inArea("forest2")[1]
	H.moveTo(p, node:GetAttribute("Position"))
	H.step(0.5)
	ok(H.call(p, "PickUp", node.Name))
	quiet()
end)
H.test("published odds add up to 100 and are what the roll uses", function()
	start()
	local zones = { lobby = "lobby", secret = "secret", rain = "lobby", apparition = "lobby", meteor = "arena", boss = "arena", invasion = "forest" }
	for _, area in World.Areas do zones[area.id] = area.biome end
	for area in Drops.byArea do
		local zone, sum, hits = assert(zones[area], area), 0, {}
		for i = 0, 9999 do
			local id = Drops.roll(area, zone, i / 10000, i * 7 % 100 / 100)
			local rarity = Species.byId[id].rarity
			assert(not Species.byId[id].event, id .. " only comes with its event")
			hits[rarity] = (hits[rarity] or 0) + 1
		end
		for _, row in Drops.odds(area, zone) do
			sum += row.percent
			assert(#row.species > 0)
			assert(math.abs((hits[row.rarity] or 0) / 100 - row.percent) < 0.02, area .. " " .. row.rarity)
		end
		assert(math.abs(sum - 100) < 1e-6, area .. " adds up to " .. sum)
	end
	local Mutations = H.require(S.Config.Mutations)
	local hits = {}
	for i = 0, 99999 do local id = Mutations.roll(i / 100000) hits[id] = (hits[id] or 0) + 1 end
	for _, m in Mutations.list do if m.id ~= "none" then assert(math.abs(hits[m.id] / 100000 - m.chance) < 2e-5, m.id) end end
end)
H.test("hands: capacity, best first, and what falls goes back to the map", function()
	start()
	local p, pr = join("Ana")
	hold(p, "Murmur")
	local extra = dropAt("Keywarden", V3.new(3, 0, 30))
	refused(H.call(p, "PickUp", extra), "err_hands_full")
	pr.upgrades.hands = 1
	ok(H.call(p, "PickUp", extra))
	H.eq(p:GetAttribute("Carrying"), "Murmur|1|none;Keywarden|1|none")
	walk(p, slotAt(p, 2).Position + UP, 18)
	H.eq(ok(H.call(p, "PlaceCarried", 2)).species, "Keywarden", "the best goes first")
	local r = ok(H.call(p, "StoreCarried"))
	H.eq(r.placed, 1) H.eq(r.stored, 0)
	H.eq(slotAt(p, 3):GetAttribute("Species"), "Murmur")
	clean(p)
	for _, how in { "teleport", "death", "respawn", "leave" } do
		hold(p, "Watcher", V3.new(20, 0, 30))
		local mine = count(pr.creatures)
		if how == "teleport" then H.moveTo(p, slotAt(p, 2).Position + UP)
		elseif how == "death" then p.Character.Humanoid.Health = 0
		elseif how == "respawn" then p:LoadCharacter()
		else H.removePlayer(p) end
		H.step(0.5)
		local back = 0
		for _, node in H.game:GetService("ReplicatedStorage").Drops:GetChildren() do
			if node:GetAttribute("Species") == "Watcher" and node:GetAttribute("Position") == V3.new(20, 0, 30) then back += 1 H.asServer(DropService.remove, node.Name) end
		end
		H.eq(back, 1, how)
		H.eq(count(pr.creatures), mine, how)
		if how ~= "leave" then
			H.eq(p:GetAttribute("Carrying"), "")
			assert(got(p, "Notify", "toast_spilled"))
			if how == "death" then p:LoadCharacter() H.step(0.5) end
			clean(p)
		end
	end
	quiet()
end)
H.test("pedestals and storage: swap, store, lock, sell and their limits", function()
	start()
	local p, pr = join("Ana")
	local first = pr.slots["1"]
	ok(H.call(p, "Store", 1))
	H.eq(slotAt(p, 1):GetAttribute("Uid"), "")
	refused(H.call(p, "Store", 1), "err_nest_empty")
	local other = object(p, pr, 1, "HaloNovice").uid
	ok(H.call(p, "Place", first, 1), "swap")
	H.eq(pr.slots["1"], first)
	refused(H.call(p, "Place", first, 2), "err_not_in_den")
	refused(H.call(p, "Place", other, 9), "err_nest_locked")
	refused(H.call(p, "Place", other, 23), "err_nest_locked")
	refused(H.call(p, "Place", "nope", 2), "err_not_found")
	refused(H.call(p, "Sell", first), "err_not_in_den")
	ok(H.call(p, "SetLocked", other, true))
	refused(H.call(p, "Sell", other), "err_favorite")
	ok(H.call(p, "SetLocked", other, false))
	local coins = pr.coins
	H.eq(ok(H.call(p, "Sell", other)).coins, 20 * Balance.SELL_SECONDS)
	H.eq(pr.coins, coins + 1200)
	refused(H.call(p, "Sell", other), "err_not_found")
	hold(p, "Murmur")
	walk(p, slotAt(p, 1).Position + UP, 18)
	for i = 1, 11 do pr.creatures["d" .. i] = { uid = "d" .. i, species = "Rootshade", level = 1, mutation = "none", locked = false, echo = false } end
	ok(H.call(p, "PlaceCarried", 1), "a taken pedestal: the old one goes to storage")
	H.eq(Profiles.denCount(pr), 12)
	refused(H.call(p, "Store", 1), "err_den_full")
	hold(p, "Murmur")
	walk(p, slotAt(p, 1).Position + UP, 18)
	refused(H.call(p, "PlaceCarried", 1), "err_den_full")
	for slot = 2, 6 do object(p, pr, slot, "Rootshade") end
	refused(H.call(p, "StoreCarried"), "err_den_full")
	assert(p:GetAttribute("Carrying") ~= "", "still in the hands")
	quiet()
end)
H.test("income fills the pot up to its cap, and collecting needs the pad", function()
	start()
	local p, pr = join("Ana")
	object(p, pr, 1, "PyreJudge", 5, "golden")
	H.eq(Creatures.income(p, pr), 250 * 2 * 1.8)
	pr.upgrades.tree, pr.upgrades.prism = 10, 1
	local income = Creatures.income(p, pr)
	assert(math.abs(income - 250 * 2 * 1.1 * 1.8 * 1.8) < 1e-6, "income " .. income)
	pr.pot = 0
	H.step(10)
	assert(math.abs(pr.pot - income * 10) < income * 1.6, `pot {pr.pot} income {income}`)
	pr.pot = income * (Balance.POT_SECONDS - 5)
	H.step(10)
	assert(math.abs(pr.pot - income * Balance.POT_SECONDS) < 1e-6, "pot is capped")
	H.moveTo(p, V3.new(0, 5, 0))
	refused(H.call(p, "Collect"), "err_too_far")
	H.moveTo(p, Islands.position(p, "CollectPad"))
	local coins = pr.coins
	pr.upgrades.purse = 1
	local amount = ok(H.call(p, "Collect")).amount
	H.eq(pr.coins, coins + amount)
	assert(amount > income * Balance.POT_SECONDS * 1.05, "the purse adds its share")
	refused(H.call(p, "Collect"), "err_pot_empty")
	H.moveTo(p, V3.new(0, 5, 0))
	pr.upgrades.collector = 1
	coins = pr.coins
	H.step(6)
	assert(pr.coins > coins, "the collector works alone")
	quiet()
end)
H.test("rebirth: what goes, what stays and what it opens", function()
	start()
	local p, pr = join("Ana")
	pr.upgrades.land, pr.upgrades.tree, pr.upgrades.hands, pr.upgrades.fence = 2, 7, 1, 1
	local a, b = object(p, pr, 1, "HaloNovice", 9), object(p, pr, 12, "PyreJudge", 5, "dark")
	pr.coins = Balance.REBIRTH_COST - 1
	refused(H.call(p, "Rebirth"), "err_no_coins")
	H.step(1)
	pr.coins = Balance.REBIRTH_COST + 12345
	local gems = pr.gems
	H.eq(ok(H.call(p, "Rebirth")).rebirths, 1)
	H.step(0.5)
	H.eq(pr.coins, Balance.START_COINS) H.eq(pr.gems, gems + Balance.REBIRTH_GEMS)
	H.eq(pr.upgrades.land, 0) H.eq(pr.upgrades.tree, 0) H.eq(pr.upgrades.hands, 1) H.eq(pr.upgrades.fence, 1)
	H.eq(a.level, 1) H.eq(b.level, 1) H.eq(b.mutation, "dark")
	assert(pr.creatures[b.uid] == b and pr.slots["12"] == nil and pr.slots["1"] == a.uid, "the one on closed land waits in storage")
	H.eq(Creatures.income(p, pr), 20 * (1 + Balance.REBIRTH_INCOME))
	H.eq(pr.biomes.secret, true)
	H.eq(#Islands.model(p).Nests:GetChildren(), 7, "a pedestal of honour")
	ok(H.call(p, "Place", b.uid, 23))
	pr.coins = 5e7
	ok(H.call(p, "BuyUpgrade", "prism"))
	H.step(1)
	refused(H.call(p, "Rebirth"), "err_no_coins")
	assert(got(p, "Notify", "toast_rebirth") and got(p, "Notify", "toast_secret_open"))
	quiet()
end)
H.test("offline earnings and a stolen object that came back meanwhile", function()
	start()
	local p, pr = join("Ana", true)
	local id = p.UserId
	object(p, pr, 1, "HaloNovice")
	object(p, pr, 2, "AbyssWalker")
	pr.away[pr.slots["1"]] = H.epoch + H.now + 60
	local coins = pr.coins
	H.removePlayer(p)
	H.step(3600)
	p = H.addPlayer(id, "Ana")
	H.step(1.2)
	pr = Profiles.get(p)
	assert(got(p, "Notify", "toast_welcome_back"), "welcome toast")
	assert(got(p, "Notify", "toast_homecoming"), "homecoming toast")
	H.eq(count(pr.away), 0)
	local home = 20 * Balance.STEAL_AWAY_SECONDS * Balance.STEAL_HOMECOMING
	local offline = pr.coins - coins - home
	assert(math.abs(offline - 95 * 3600 * Balance.OFFLINE_RATE) < 500, "offline " .. offline)
	quiet()
end)

---------------------------------------------------------------- zones
H.test("areas open in order and for coins", function()
	start()
	local p, pr = join("Ana")
	refused(H.call(p, "UnlockBiome", "forest3"), "err_locked")
	pr.coins = 499
	H.step(1)
	refused(H.call(p, "UnlockBiome", "forest2"), "err_no_coins")
	pr.coins = 501
	H.step(1)
	ok(H.call(p, "UnlockBiome", "forest2"))
	H.eq(pr.coins, 1)
	H.step(1)
	refused(H.call(p, "UnlockBiome", "forest2"), "err_owned")
	pr.coins = 1e9
	H.step(1)
	refused(H.call(p, "UnlockBiome", "desert2"), "err_locked")
	quiet()
end)
H.test("travel, zone gates and runes", function()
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
	pr.coins = 50001
	H.step(1)
	ok(H.call(p, "UnlockBiome", "desert"))
	H.eq(pr.coins, 1)
	H.step(1)
	refused(H.call(p, "UnlockBiome", "secret"), "err_need_rebirth")
	pr.biomes.frost = true
	refused(H.call(p, "TouchRune", "desert"), "err_too_far")
	local gems = pr.gems
	for _, id in { "forest", "desert", "frost" } do
		H.moveTo(p, World.Biomes[id].center + V3.new(0, 3, 98))
		ok(H.call(p, "TouchRune", id))
		H.step(1)
	end
	refused(H.call(p, "TouchRune", "frost"), "err_owned")
	H.eq(pr.gems, gems + 3 * Balance.RUNE_GEMS)
	H.step(3)
	local host = join("Bea")
	ok(H.call(p, "Visit", host))
	assert((root(p).Position - Islands.position(host, "Gate")).Magnitude < 6, "visits arrive at the gate")
	quiet()
end)
H.test("with full hands only portals travel, and the last stretch is on foot", function()
	start()
	local p = join("Ana")
	local host = join("Bea")
	local center = World.Biomes.forest.center
	hold(p, "LanternWidow", center + V3.new(0, 0, 110))
	for _, id in { "home", "lobby", "forest" } do refused(H.call(p, "Travel", id), "err_carry_walk") H.step(1.1) end
	refused(H.call(p, "Visit", host), "err_carry_walk")
	walk(p, center + V3.new(0, 3, 45), 18)
	ok(H.call(p, "Travel", "home"))
	H.step(1)
	assert((root(p).Position - World.LOBBY_SPAWN).Magnitude < 8, "to the plaza, not to the door of the house")
	H.eq(p:GetAttribute("Carrying"), "LanternWidow|1|none", "a portal does not make you drop it")
	quiet()
end)

---------------------------------------------------------------- snatching
H.test("snatching what someone carries", function()
	start()
	local a, ap = join("Ana", true)
	local b, bp = join("Bea", true)
	local c = join("Cid", true)
	hold(b, "HaloNovice")
	H.moveTo(a, root(b).Position + V3.new(4, 0, 0))
	refused(H.call(a, "SnatchBegin", a), "err_self")
	refused(H.call(a, "SnatchBegin", c), "err_hands_empty_other")
	refused(H.call(a, "Snatch", b), "err_too_soon")
	bp.stats.playtime = 5
	H.step(1)
	refused(H.call(a, "SnatchBegin", b), "err_protected")
	bp.stats.playtime, ap.stats.playtime = 5000, 5
	refused(H.call(a, "SnatchBegin", b), "err_steal_new")
	ap.stats.playtime = 5000
	ok(H.call(a, "SnatchBegin", b))
	assert(got(b, "Notify", "toast_snatch_alarm"))
	refused(H.call(a, "Snatch", b), "err_too_soon")
	H.step(Balance.SNATCH_SECONDS)
	local coins = bp.coins
	H.eq(ok(H.call(a, "Snatch", b)).species, "HaloNovice")
	H.eq(bp.coins, coins + 20 * Balance.SNATCH_COIN_SECONDS, "consolation")
	clean(b)
	H.eq(a:GetAttribute("Carrying"), "HaloNovice|1|none")
	H.eq(ap.stats.snatched, 1)
	-- grace for the one who lost it, cooldown for the one who took it
	hold(b, "Murmur")
	H.moveTo(c, root(b).Position)
	refused(H.call(c, "SnatchBegin", b), "err_grace")
	H.step(Balance.SNATCH_GRACE)
	ap.upgrades.hands = 3
	refused(H.call(a, "SnatchBegin", b), "err_cooldown")
	ok(H.call(c, "SnatchBegin", b))
	H.moveTo(b, root(b).Position + V3.new(30, 0, 0))
	H.step(Balance.SNATCH_SECONDS)
	refused(H.call(c, "Snatch", b), "err_too_far")
	walk(b, slotAt(b, 3).Position + UP, 18)
	H.moveTo(c, root(b).Position)
	H.step(1)
	refused(H.call(c, "SnatchBegin", b), "err_safe_home")
	ok(H.call(b, "StoreCarried"))
	quiet()
end)

---------------------------------------------------------------- stealing
H.test("a full theft: echo, bounty, away, homecoming", function()
	local s = theft()
	H.eq(slotAt(s.victim, 1):GetAttribute("Status"), "away")
	H.eq(s.thief:GetAttribute("Carrying"), "HaloNovice|1|none")
	assert(s.thief.Character.Humanoid.WalkSpeed < 15, "slower while carrying")
	assert(got(s.victim, "Notify", "toast_steal_alarm") and got(s.victim, "Fx", "StealStart"))
	refused(H.call(s.thief, "Travel", "home"), "err_carrying")
	refused(H.call(s.thief, "PickUp", dropAt("Murmur", root(s.thief).Position)), "err_carrying")
	refused(H.call(s.victim, "Store", 1), "err_away")
	refused(H.call(s.victim, "LevelUp", s.vp.slots["1"], 1), "err_away")
	refused(H.call(s.victim, "RaiseShield"), "err_steal_active")
	s.vp.coins = 1e8
	refused(H.call(s.victim, "Rebirth"), "err_steal_active")
	s.tp.creatures.helper = { uid = "helper", species = "Keywarden", level = 1, mutation = "none", locked = false, echo = false }
	local coins, theirs = s.tp.coins, s.vp.coins
	walk(s.thief, Islands.position(s.thief, "Gate"), 12)
	H.step(0.5)
	clean(s.thief)
	H.eq(s.tp.stats.stolen, 1)
	H.eq(s.tp.coins, coins + 20 * Balance.STEAL_COIN_SECONDS, "bounty")
	local copy = s.tp.creatures[s.tp.slots["2"]]
	assert(copy.species == "HaloNovice" and copy.echo and copy.level == 1, "an echo on the first free pedestal")
	H.eq(Creatures.income(s.thief, s.tp), 1 + 20 * Balance.ECHO_INCOME)
	H.eq(s.tp.codex["HaloNovice:none"], nil, "an echo is not a discovery")
	H.eq(count(s.vp.creatures), s.before, "the victim still owns it")
	H.eq(count(s.vp.away), 1)
	H.eq(slotAt(s.victim, 1):GetAttribute("Status"), "away")
	assert(s.vp.shield["until"] > H.epoch + H.now + 170, "automatic shield")
	H.eq(Creatures.income(s.victim, s.vp), 0)
	H.step(Balance.STEAL_AWAY_SECONDS - 5)
	H.asServer(Creatures.setEvent, 1) -- a random "double" event would double it too
	H.step(6)
	H.eq(slotAt(s.victim, 1):GetAttribute("Status"), "home")
	H.eq(s.vp.coins, theirs + 20 * 180 * 1.5, "compensation")
	-- an echo cannot be stolen again
	H.moveTo(s.victim, slotAt(s.thief, 2).Position)
	s.tp.shield["until"] = 0
	refused(H.call(s.victim, "StealBegin", s.thief, 2), "err_echo")
	quiet()
end)
H.test("a thief far below the object only gets coins, capped by their own plot", function()
	local s = theft()
	local coins = s.tp.coins
	walk(s.thief, Islands.position(s.thief, "Gate"), 12)
	H.step(0.5)
	H.eq(s.tp.coins, coins + 1 * 600 + 500)
	H.eq(count(s.tp.creatures), 1)
	assert(got(s.thief, "Notify", "toast_steal_coins"))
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
H.test("carrying for too long loses the object", function()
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
	hold(s.thief, "Murmur", slotAt(s.victim, 1).Position)
	refused(H.call(s.thief, "StealBegin", s.victim, 1), "err_carrying")
	s.thief:LoadCharacter()
	H.step(0.5)
	H.moveTo(s.thief, slotAt(s.victim, 1).Position)
	s.vp.creatures[s.vp.slots["1"]].locked = true -- a trade lock is not an anti-theft device
	H.step(1)
	s.seconds = ok(H.call(s.thief, "StealBegin", s.victim, 1)).seconds
	s.vp.upgrades.fence = 3
	assert(math.abs(s.seconds - 3.5) < 1e-6, "steal time " .. s.seconds)
	local other, op = join("Other", true)
	H.moveTo(other, slotAt(s.victim, 1).Position)
	refused(H.call(other, "StealBegin", s.victim, 1), "err_steal_taken")
	H.eq(op.stats.stealAttempts, 0)
	H.step(s.seconds)
	ok(H.call(s.thief, "StealFinish"))
	assert(math.abs(s.thief.Character.Humanoid.WalkSpeed - 18 * (Balance.STEAL_CARRY_SPEED - 0.24)) < 1e-6, "fences slow the thief down")
	quiet()
end)
H.test("cooldowns per thief and per pair", function()
	local s = theft()
	H.moveTo(s.victim, root(s.thief).Position)
	ok(H.call(s.victim, "TagThief", s.thief))
	local other, op = join("Other", true)
	object(other, op, 1, "HaloNovice")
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
	object(v, vp, 1, "HaloNovice")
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
	object(t, tp, 1, "HaloNovice")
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
	H.eq(count(s.tp.creatures), 1)
	local again = H.addPlayer(id, "Victim")
	H.step(1.5)
	local profile = Profiles.get(again)
	assert(profile.creatures[uid], "still owned")
	H.eq(slotAt(again, 1):GetAttribute("Status"), "home")
	quiet()
end)
H.test("an away object survives a rejoin", function()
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
H.test("random raids never create or destroy an object", function()
	start()
	local rng, everyone = H.env.Random.new(11), {}
	for i = 1, 4 do
		local p, pr = join("R" .. i, true)
		for slot = 1, 3 do object(p, pr, slot, "HaloNovice") end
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
local function pickSome(p, event, n)
	local picked = 0
	for _ = 1, 400 do
		if picked >= n then break end
		for _, node in H.game:GetService("ReplicatedStorage").Drops:GetChildren() do
			local drop = DropService.get(node.Name)
			if picked < n and drop and drop.area == "lobby" and (event == nil or drop.event == event) then
				H.moveTo(p, drop.position + UP)
				H.step(0.3)
				picked += if H.call(p, "PickUp", node.Name).ok then 1 else 0
				H.moveTo(p, Islands.position(p, "Gate")) -- too far to be walking: it falls and lies there again
				H.step(0.3)
			end
		end
		H.step(0.25)
	end
	H.eq(picked, n, "picked")
end
local function rewarded(e)
	H.eq(e.state(e.a), nil, "event over")
	assert(e.ap.coins > e.before.a and e.bp.coins > e.before.b, "everyone who scored is paid")
	assert(e.ap.coins - e.before.a >= e.bp.coins - e.before.b, "more work, more coins")
	H.eq(Profiles.get(e.idle).coins, e.before.idle, "watching is not taking part")
	quiet()
end
local function left(event)
	local n = 0
	for _, node in H.game:GetService("ReplicatedStorage").Drops:GetChildren() do n += if DropService.get(node.Name).event == event then 1 else 0 end
	return n
end
for _, id in { "meteor", "invasion" } do
	H.test(`event {id} from warning to rewards`, function()
		local e = runEvent(id, function(s)
			hitSome(s.a, s.state, 1, true)
			hitSome(s.a, s.state, 40)
			hitSome(s.b, s.state, 3)
			assert(left(id) >= 1, "it leaves objects on the ground")
			H.eq(s.ap.stats.eventPoints, 40)
			H.eq(s.state(s.a).points, 40)
			H.step(100)
		end)
		rewarded(e)
	end)
end
H.test("event rain: better objects all over the plaza", function()
	rewarded(runEvent("rain", function(s)
		pickSome(s.a, "rain", 4)
		pickSome(s.b, "rain", 1)
		H.eq(s.ap.stats.eventPoints, 4)
		H.step(80)
	end))
end)
H.test("event apparition: one Legendary for whoever gets there", function()
	local e = runEvent("apparition", function(s)
		H.eq(left("apparition"), 1)
		pickSome(s.a, "apparition", 1)
		H.step(0.5)
	end)
	H.eq(e.state(e.a), nil)
	assert(e.ap.coins > e.before.a)
	assert(got(e.idle, "Notify", "toast_rare_drop"), "everyone hears about it")
	quiet()
end)
H.test("event hunt: the server picks up together", function()
	rewarded(runEvent("hunt", function(s)
		H.eq(s.state(s.a).maxHp, 22)
		pickSome(s.a, nil, 15)
		H.eq(s.state(s.a).hp, 7)
		pickSome(s.b, nil, 7)
		H.step(0.5)
	end))
end)
H.test("event double: every plot earns twice, then not", function()
	local e = runEvent("double", function(s)
		H.eq(Creatures.income(s.a, s.ap), 2)
		H.step(121)
	end)
	H.eq(e.state(e.a), nil)
	H.eq(Creatures.income(e.a, e.ap), 1)
	quiet()
end)
H.test("event boss: tired out by snowballs, drops its hoard", function()
	local e = runEvent("boss", function(s)
		for _, p in { s.a, s.b } do H.moveTo(p, World.Biomes.arena.center + V3.new(20, 0, 0)) end
		local id = next(s.state(s.a).targets)
		for _ = 1, 400 do
			if not s.state(s.a) then break end
			H.step(0.25)
			H.call(s.a, "EventAction", id)
			if s.bp.stats.eventPoints < 30 then H.call(s.b, "EventAction", id) end
		end
		H.eq(left("boss"), 7)
	end)
	rewarded(e)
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
	rewarded(e)
	assert(got(e.a, "Notify", "toast_event_failed"))
	H.eq(left("boss"), 0)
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
	Events.begin("rain")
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
		for i = 1, 24 do assert(slotAt(p, i), "Slot" .. i) end
		for _, name in { "Gate", "CollectPad", "SpawnPad", "TreeSpot" } do
			assert(Islands.model(p):FindFirstChild(name), name)
		end
		for id in World.Biomes do pr.biomes[id] = true end
		for id in World.areaById do pr.biomes[id] = true end
		for i = 1, World.ISLANDS do -- every pedestal is on its own plot and on no other
			local model = H.game:GetService("Workspace").Islands["Island" .. i]
			for _, slot in model.Slots:GetChildren() do
				for k = 1, World.ISLANDS do H.eq(World.onPlot(World.islandCFrame(k), slot.Position), k == i, `{model.Name} {slot.Name} on plot {k}`) end
			end
		end
		local areas = {}
		for _, node in H.game:GetService("ReplicatedStorage").Drops:GetChildren() do
			local area = node:GetAttribute("Area")
			areas[area] = (areas[area] or 0) + 1
			if areas[area] == 1 then
				H.moveTo(p, node:GetAttribute("Position") + UP)
				H.step(0.3)
				ok(H.call(p, "PickUp", node.Name), area)
				H.moveTo(p, Islands.position(p, "SpawnPad"))
				H.step(0.5)
			end
		end
		H.eq(areas.lobby, Drops.IN_LOBBY)
		H.eq(areas.secret, Drops.PER_AREA)
		for id in World.areaById do H.eq(areas[id], Drops.PER_AREA, id) end
		for id, b in World.Biomes do
			H.step(3.5)
			ok(H.call(p, "Travel", id))
			assert((root(p).Position - b.center).Magnitude < 330, id)
		end
		quiet()
	end)
end
H.finish()
