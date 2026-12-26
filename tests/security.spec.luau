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
