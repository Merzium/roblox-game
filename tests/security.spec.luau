-- Attacks on the real server code and the built map: a client that lies, colluding accounts, a hostile DataStore.
local H = require("./harness")
local V3 = H.roblox.Vector3
local NAN = 0 / 0
local Server, Shared, P, Islands

local function boot(opts)
	opts = opts or {}
	opts.assets = true
	H.boot(opts)
	Server, Shared = H.game:GetService("ServerScriptService").Server, H.game:GetService("ReplicatedStorage").Shared
	H.game:GetService("StarterPlayer").CharacterWalkSpeed = 18
	if opts.before then opts.before() end
	H.startServer()
	P, Islands = H.require(Server.Profiles), H.require(Server.Services.IslandService)
end
local function join(id) -- a veteran without a shield: nothing protects or limits them
	local p = H.addPlayer(id)
	H.step(1.5)
	local d = assert(P.get(p), "profile not loaded")
	d.stats.playtime, d.shield["until"] = 5000, 0
	return p, d
end
local function ok(reply, msg) if not reply.ok then error((msg or "call failed") .. ": " .. tostring(reply.err), 2) end return reply.data end
local function err(reply, key) H.eq(reply.err, key) H.eq(reply.ok, false) end
local function saved(id) return H.stores.Profiles_v1["p_" .. id] end
local function sent(p, name, first)
	local out = {}
	for _, m in H.remoteLog[p] or {} do if m.name == name and (first == nil or m.args[1] == first or m.args[2] == first) then table.insert(out, m) end end
	return out
end
local function object(d, uid, slot, species)
	local o = { uid = uid, species = species or "AbyssWalker", level = 1, mutation = "none", locked = false, echo = false }
	d.creatures[uid] = o
	if slot then d.slots[slot] = uid end
	return o
end
local function drops() return H.game:GetService("ReplicatedStorage").Drops:GetChildren() end

---------------------------------------------------------------- positions
H.test("a NaN or infinite position is nowhere, not everywhere", function()
	boot()
	local thief, dt = join(1)
	local victim, dv = join(2)
	object(dv, "prize", "1")
	for _, bad in { NAN, math.huge, -math.huge } do
		H.moveTo(thief, V3.new(bad, bad, bad))
		H.step(0.5)
		H.call(thief, "StealBegin", victim, 1)
		H.step(8)
		H.call(thief, "StealFinish")
		H.moveTo(thief, Islands.position(thief, "Gate"))
		H.step(1)
		H.eq(dt.stats.stealAttempts, 0, "lifted from nowhere") H.eq(dt.stats.stolen, 0)
		H.moveTo(thief, V3.new(bad, bad, bad))
		for _, node in drops() do dt.biomes[node:GetAttribute("Area")] = true end
		err(H.call(thief, "PickUp", drops()[1].Name), "err_too_far")
		err(H.call(thief, "Collect"), "err_too_far")
	end
	-- In range for the lift, then NaN when it ends: the walk to the gate must not shrink to zero.
	H.moveTo(thief, Islands.slot(victim, 1).Position)
	ok(H.call(thief, "StealBegin", victim, 1))
	H.moveTo(thief, V3.new(NAN, NAN, NAN))
	H.step(4.6, 0.1)
	H.call(thief, "StealFinish")
	H.moveTo(thief, Islands.position(thief, "Gate"))
	H.step(1)
	H.eq(dt.stats.stolen, 0)
end)

H.test("rejoining, by either side, never resets the steal cooldowns", function()
	boot()
	local thief, victim = join(1), join(2)
	local function lift()
		object(P.get(victim), "prize", "1")
		H.moveTo(thief, Islands.slot(victim, 1).Position)
		return H.call(thief, "StealBegin", victim, 1)
	end
	ok(lift())
	H.moveTo(victim, Islands.slot(victim, 1).Position)
	ok(H.call(victim, "TagThief", thief))
	local coins = P.get(victim).coins
	H.removePlayer(thief) H.removePlayer(victim) H.step(1)
	thief, victim = join(1), join(2)
	err(lift(), "err_cooldown")
	H.step(100) err(lift(), "err_cooldown") -- the pair still waits after the thief's own 60 s
	assert(coins >= 50 + 25, "defended")
end)

---------------------------------------------------------------- sessions
H.test("a load of a player who already left never frees the lock of their next session", function()
	for wait = 0, 5 do
		boot()
		H.game:GetService("DataStoreService"):GetDataStore("Profiles_v1"):SetAsync("p_1", { data = { version = 1, coins = 5 }, lock = { jobId = "other", time = H.epoch + H.now } })
		local gone = H.addPlayer(1)
		H.step(6) H.removePlayer(gone) H.step(wait)
		local p = H.addPlayer(1)
		H.step(1)
		saved(1).lock = nil
		H.step(15)
		local d = assert(P.get(p), "loaded") d.coins = 5
		P.earn(p, 100, "t")
		H.eq(P.save(p), true, "saved, waited " .. wait) H.eq(saved(1).data.coins, 105)
	end
end)
H.test("a server that closes while a player loads gives the lock back", function()
	boot()
	H.dataAckFail = function() H.task.wait(2) return false end -- written, the answer is still on its way
	H.addPlayer(1)
	H.step(0.5)
	assert(saved(1).lock, "locked")
	H.shutdown()
	H.eq(saved(1).lock, nil)
end)
H.test("leaving before the island loads keeps the offline earnings", function()
	boot()
	local p = join(1)
	H.removePlayer(p) H.step(1)
	local seen = saved(1).data.lastSeen
	H.epoch += 7200
	H.dataDelay = 2
	local gone = H.addPlayer(1) H.step(1) H.removePlayer(gone) H.step(8)
	H.dataDelay = 0
	H.eq(saved(1).lock, nil) H.eq(saved(1).data.lastSeen, seen)
	local q = join(1)
	assert(#sent(q, "Notify", "toast_welcome_back") == 1, "offline earnings")
	H.epoch -= 7200
end)

---------------------------------------------------------------- trades
local function trade()
	boot()
	local a, da = join(1)
	local b, db = join(2)
	object(da, "x") object(db, "y")
	ok(H.call(a, "TradeRequest", b)) ok(H.call(b, "TradeRespond", a, true))
	ok(H.call(a, "TradeOffer", "x", true)) ok(H.call(b, "TradeOffer", "y", true))
	return a, da, b, db
end
H.test("trade: what was accepted is what arrives", function()
	local a, da, b, db = trade()
	da.creatures.x.level, da.creatures.x.mutation, da.coins = 5, "golden", 1e6
	ok(H.call(b, "TradeReady", true)) ok(H.call(a, "TradeReady", true))
	H.call(a, "Place", "x", 3) H.call(a, "Store", 3) H.call(a, "Sell", "x") H.call(a, "Rebirth")
	local shown = sent(b, "Trade") shown = shown[#shown].args[1].theirs[1]
	H.step(8)
	local got = assert(db.creatures.x, "swapped")
	H.eq(shown.level, 5) H.eq(got.level, shown.level, "spoiled after the accept") H.eq(got.mutation, "golden")
end)
H.test("trade: taking the accepted object back or un-readying frees it", function()
	local a, da, b = trade()
	ok(H.call(b, "TradeReady", true)) ok(H.call(a, "TradeReady", true))
	ok(H.call(a, "TradeOffer", "x", false)) ok(H.call(a, "Place", "x", 3)) ok(H.call(a, "Store", 3))
	ok(H.call(a, "TradeOffer", "x", true)) ok(H.call(b, "TradeReady", true)) ok(H.call(a, "TradeReady", true))
	ok(H.call(b, "TradeCancel")) ok(H.call(a, "SetLocked", "x", true))
	H.step(10) assert(da.creatures.x, "kept")
end)
H.test("trade: a declined player cannot keep popping up the request", function()
	boot()
	local a, b = join(1), join(2)
	for _ = 1, 15 do
		H.call(a, "TradeRequest", b) H.call(b, "TradeRespond", a, false)
		H.step(1.2)
	end
	assert(#sent(b, "Notify", "toast_trade_request") <= 1, "popups: " .. #sent(b, "Notify", "toast_trade_request"))
	assert(#sent(a, "Notify", "toast_trade_declined") <= 1, "answers")
	H.step(10) ok(H.call(a, "TradeRequest", b))
end)

---------------------------------------------------------------- Robux
H.test("faked pass prompts start one check, not one each", function()
	boot()
	H.require(Shared.Config.Products).passByKey.vip.robloxId = 333
	local p = join(1)
	local market, asked = H.game:GetService("MarketplaceService"), 0
	market.UserOwnsGamePassAsync = function(_, _, id) asked += 1 return H.ownedPasses.real == true and id == 333 end
	local prompt = H.signal(market, "PromptGamePassPurchaseFinished")
	for _ = 1, 50 do prompt:Fire(p, 333, true) end
	H.step(80)
	assert(asked <= 6, "web calls " .. asked)
	H.ownedPasses.real = true
	for _ = 1, 50 do prompt:Fire(p, 333, true) H.step(0.1) end
	H.ownedPasses = {}
	H.eq(P.get(p).passes.vip, true) H.eq(#sent(p, "Notify", "toast_purchase"), 1)
end)
---------------------------------------------------------------- found objects
H.test("two players grabbing the same object: exactly one gets it", function()
	boot()
	local a, b = join(1), join(2)
	for _ = 1, 5 do
		local node for _, n in drops() do if n:GetAttribute("Area") == "lobby" then node = n break end end
		for _, p in { a, b } do H.moveTo(p, node:GetAttribute("Position") + V3.new(0, 3, 0)) end
		H.step(0.3)
		local first, second = H.call(a, "PickUp", node.Name), H.call(b, "PickUp", node.Name)
		assert(first.ok and second.err == "err_taken")
		H.moveTo(a, Islands.position(a, "SpawnPad")) H.step(0.5)
		H.eq(a:GetAttribute("Carrying"), "", "a teleport empties the hands")
	end
end)
H.test("found objects never reach the profile, or the save, before they are placed", function()
	boot()
	local p, d = join(1)
	local function own() local n = 0 for _ in d.creatures do n += 1 end return n end
	local mine, node = own(), nil
	for _, n in drops() do if n:GetAttribute("Area") == "lobby" then node = n break end end
	H.moveTo(p, node:GetAttribute("Position") + V3.new(0, 3, 0)) H.step(0.3)
	ok(H.call(p, "PickUp", node.Name))
	err(H.call(p, "StoreCarried"), "err_not_home") err(H.call(p, "PlaceCarried", 2), "err_too_far")
	err(H.call(p, "Sell", node.Name), "err_not_found") err(H.call(p, "Place", node.Name, 2), "err_not_found")
	H.eq(own(), mine)
	H.moveTo(p, V3.new(NAN, NAN, NAN))
	H.call(p, "StoreCarried") H.call(p, "PlaceCarried", 2)
	H.eq(own(), mine)
	H.removePlayer(p) H.step(2)
	local again = 0 for _ in saved(1).data.creatures do again += 1 end
	H.eq(again, mine)
end)
---------------------------------------------------------------- adventure
-- One chest, one memory and one trial in the plaza, whatever the built map has.
local HERE = V3.new(0, 4, 40)
local function secrets()
	local CS, new = H.game:GetService("CollectionService"), H.env.Instance.new
	for _, tag in { "ChestSpot", "Fragment", "TrialAltar", "TrialRing" } do for _, i in CS:GetTagged(tag) do i:RemoveTag(tag) end end
	local function part(tag, at, attributes)
		local p = new("Part")
		p.CFrame = H.roblox.CFrame.new(at)
		for k, v in attributes do p:SetAttribute(k, v) end
		if tag then p:AddTag(tag) end
		p.Parent = H.game:GetService("Workspace")
		return p
	end
	local spot = new("Attachment")
	spot:AddTag("ChestSpot")
	spot.Parent = part(nil, HERE, {})
	part("Fragment", HERE, { FragmentId = "lobby1" })
	part("TrialAltar", HERE, { TrialId = "forest" })
	for i = 1, 10 do part("TrialRing", HERE + V3.new(0, 0, i * 40), { TrialId = "forest", Order = i }) end
end
local function chest() return H.game:GetService("ReplicatedStorage").Secrets:GetChildren()[1] end
H.test("adventure: from nowhere or from afar nothing is opened, taken or started", function()
	boot({ before = secrets })
	local p, d = join(1)
	local coins, gems, id = d.coins, d.gems, chest().Name
	for _, at in { V3.new(NAN, NAN, NAN), V3.new(math.huge, 0, 0), V3.new(0, 4, 90) } do
		H.moveTo(p, at)
		err(H.call(p, "OpenChest", id), "err_too_far") err(H.call(p, "TakeFragment", "lobby1"), "err_too_far") err(H.call(p, "StartTrial", "forest"), "err_too_far")
		H.step(1.1)
	end
	H.moveTo(p, V3.new(NAN, NAN, NAN)) d.xp = 1e6
	err(H.call(p, "UsePower", "dash"), "err_dead")
	for _, bad in { "", "__index", "lobby", "lobby1 ", "lobby-1", "lobby1e0", string.rep("9", 32) } do
		H.moveTo(p, HERE)
		assert(not H.call(p, "TakeFragment", bad).ok and not H.call(p, "OpenChest", bad).ok and not H.call(p, "StartTrial", bad).ok and not H.call(p, "UsePower", bad).ok, bad)
		H.step(1.1)
	end
	H.eq(d.coins, coins) H.eq(d.gems, gems) H.eq(#H.warnings, 0, table.concat(H.warnings, "|"))
end)
H.test("adventure: one chest for two hands, one memory for ever, and requests with the wrong shape", function()
	boot({ before = secrets })
	local a, da = join(1)
	local b, db = join(2)
	H.moveTo(a, HERE) H.moveTo(b, HERE)
	local id, coins = chest().Name, db.coins
	ok(H.call(a, "OpenChest", id)) err(H.call(b, "OpenChest", id), "err_chest_gone")
	H.eq(db.coins, coins)
	ok(H.call(a, "TakeFragment", "lobby1")) err(H.call(a, "TakeFragment", "lobby1"), "err_owned")
	H.eq(da.stats.fragments, 1)
	for _, action in { "OpenChest", "TakeFragment", "StartTrial", "UsePower" } do
		err(H.call(a, action), "err_bad_request") err(H.call(b, action, { "x" }), "err_bad_request") H.step(1.1)
		err(H.call(a, action, NAN), "err_bad_request") err(H.call(b, action, "x", "y"), "err_bad_request") H.step(1.1)
	end
	H.removePlayer(a) H.step(1)
	a = join(1)
	H.moveTo(a, HERE)
	err(H.call(a, "TakeFragment", "lobby1"), "err_owned")
end)
H.test("adventure: rejoining does not pay a trial twice, and jumping from ring to ring does not pay at all", function()
	boot({ before = secrets })
	local p, d = join(1)
	local function race(step, wait)
		H.moveTo(p, HERE) H.step(1.1)
		ok(H.call(p, "StartTrial", "forest")) H.step(3)
		for z = step, 400, step do H.moveTo(p, HERE + V3.new(0, 0, z)) H.step(wait) end
	end
	race(20, 0.1) -- 200 studs/s
	H.eq(d.stats.trials, 0) H.eq(d.trials.forest.medal, 0)
	race(2, 0.1)
	H.eq(d.stats.trials, 1) assert(d.trials.forest.medal > 0)
	local coins, gems = d.coins, d.gems
	H.removePlayer(p) H.step(1)
	p, d = join(1)
	race(2, 0.1)
	H.eq(d.stats.trials, 2) H.eq(d.gems, gems) assert(d.coins <= coins + 200, "coins " .. d.coins - coins)
end)
H.test("adventure: an entity that was not won, or that somebody else won, stays where it is", function()
	boot()
	local D = H.require(Server.Services.DropService)
	local a, da = join(1)
	local b = join(2)
	da.stats.placed = 1
	P.get(b).stats.placed = 1
	local id = H.asServer(D.add, "lobby", HERE, { species = "Idol", temper = "sealed" })
	D.get(id).temper = "sealed"
	H.moveTo(a, HERE)
	for _ = 1, 10 do err(H.call(a, "PickUp", id), "err_untamed") H.step(0.3) end
	D.get(id).won, D.get(id).wonUntil = b.UserId, H.epoch + H.now + 5
	err(H.call(a, "PickUp", id), "err_not_yours")
	H.step(5.1) ok(H.call(a, "PickUp", id))
end)
H.test("adventure: powers cannot be spammed, and Veil only comes from the server", function()
	boot()
	local p, d = join(1)
	d.xp = 1e6
	local used = 0
	for _ = 1, 100 do used += if H.call(p, "UsePower", "veil").ok then 1 else 0 H.step(0.1) end
	H.eq(used, 1)
	used = 0
	for _ = 1, 100 do used += if H.call(p, "UsePower", "dash").ok then 1 else 0 H.step(0.1) end
	assert(used <= 3, "dashes in ten seconds: " .. used)
	H.eq(d.stats.powers, 1 + used)
end)
H.test("nothing for sale touches income, odds or stealing", function()
	boot()
	local C = H.require(Shared.Config.Products)
	local allowed = { key = true, robloxId = true, robux = true, fireworks = true, gems = true, includes = true }
	for _, list in { C.passes, C.products } do for _, x in list do for k in x do assert(allowed[k], x.key .. "." .. k) end end end
	local p, d = join(1)
	local Creatures = H.require(Server.Services.CreatureService)
	local before = Creatures.income(p, d)
	for _, pass in C.passes do d.passes[pass.key] = true end
	H.eq(Creatures.income(p, d), before)
	d.gems, d.coins = 1e6, 0 -- gems can be bought, so they must buy looks and nothing else
	for _, u in H.require(Shared.Config.Upgrades).list do H.call(p, "BuyUpgrade", u.id) end
	H.eq(d.gems, 1e6) H.eq(Creatures.income(p, d), before)
end)
H.test("two thieves taking turns leave time to raise the shield", function()
	boot()
	local a, b = join(1), join(2)
	local victim, dv = join(3)
	object(dv, "prize", "1")
	for _, p in { a, b } do H.moveTo(p, Islands.slot(victim, 1).Position) end
	ok(H.call(a, "StealBegin", victim, 1)) err(H.call(victim, "RaiseShield"), "err_steal_active")
	ok(H.call(a, "StealCancel"))
	err(H.call(b, "StealBegin", victim, 1), "err_steal_taken")
	ok(H.call(victim, "RaiseShield"))
end)
H.finish()
