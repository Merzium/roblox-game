-- Attacks on the real server code and the built map: a client that lies, colluding accounts, a hostile DataStore.
local H = require("./harness")
local V3 = H.roblox.Vector3
local NAN = 0 / 0
local Server, Shared, P, Growth, Islands

local function boot(opts)
	opts = opts or {}
	opts.assets = true
	H.boot(opts)
	Server, Shared = H.game:GetService("ServerScriptService").Server, H.game:GetService("ReplicatedStorage").Shared
	H.game:GetService("StarterPlayer").CharacterWalkSpeed = 18
	H.startServer()
	P, Growth, Islands = H.require(Server.Profiles), H.require(Shared.Logic.Growth), H.require(Server.Services.IslandService)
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
local function adult(d, uid, slot, species)
	local c = Growth.new(uid, species or "Stagleaf", { vigor = 5, heart = 5, guile = 5 }, "none")
	c.stage = 3
	d.creatures[uid] = c
	if slot then d.slots[slot] = uid end
	return c
end

---------------------------------------------------------------- positions
H.test("a NaN or infinite position is nowhere, not everywhere", function()
	boot()
	local thief, dt = join(1)
	local victim, dv = join(2)
	adult(dv, "prize", "1")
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
		local node = H.game:GetService("CollectionService"):GetTagged("ResourceNode")[1]
		dt.biomes = { forest = true, desert = true, frost = true, secret = true, arena = true, forest2 = true, forest3 = true }
		err(H.call(thief, "Gather", node:GetAttribute("NodeId")), "err_too_far")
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
		adult(P.get(victim), "prize", "1")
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
	assert(coins >= 60 + 25, "defended")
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
	adult(da, "x") adult(db, "y")
	ok(H.call(a, "TradeRequest", b)) ok(H.call(b, "TradeRespond", a, true))
	ok(H.call(a, "TradeOffer", "x", true)) ok(H.call(b, "TradeOffer", "y", true))
	return a, da, b, db
end
H.test("trade: what was accepted is what arrives", function()
	local a, da, b, db = trade()
	da.items = { glowcap = 500 }
	da.creatures.x.diet = { leaf = 25, sun = 25, frost = 25, arcane = 25 } -- about to be prismatic
	ok(H.call(b, "TradeReady", true)) ok(H.call(a, "TradeReady", true))
	H.call(a, "Place", "x", 3) H.call(a, "Feed", 3, "glowcap", 500) H.call(a, "Store", 3)
	local shown = sent(b, "Trade") shown = shown[#shown].args[1].theirs[1]
	H.step(8)
	H.eq((Growth.resolveForm(shown)), "prismatic")
	H.eq((Growth.resolveForm(assert(db.creatures.x, "swapped"))), "prismatic", "spoiled after the accept")
end)
H.test("trade: taking the accepted Wildling back or un-readying frees it", function()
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
---------------------------------------------------------------- Robux never becomes chance
H.test("bought items can be used but never sold, across a rejoin", function()
	boot()
	H.require(Shared.Config.Products).productByKey.basket_small.robloxId = 111
	local p, d = join(1)
	d.items, d.gifted = { berry = 10 }, {}
	H.asServer(H.game:GetService("MarketplaceService").ProcessReceipt, { PlayerId = 1, ProductId = 111, PurchaseId = "r", CurrencySpent = 25 })
	H.eq(d.items.berry, 50) H.eq(d.gifted.berry, 40)
	err(H.call(p, "SellItem", "berry", 11), "err_gifted")
	ok(H.call(p, "SellItem", "berry", 10))
	err(H.call(p, "SellItem", "berry", 1), "err_gifted")
	H.eq(H.asServer(P.takeItem, p, "berry", 15), true) H.eq(d.items.berry, 25) H.eq(d.gifted.berry, 25)
	H.removePlayer(p) H.step(2)
	p, d = join(1)
	H.eq(d.gifted.berry, 25) err(H.call(p, "SellItem", "berry", 1), "err_gifted")
	H.eq(H.asServer(P.takeItem, p, "berry", 25), true) H.eq(d.items.berry, nil) H.eq(d.gifted.berry, nil)
end)
H.test("the one-of-a-kind Primordia cannot be echoed", function()
	boot()
	local thief = join(1)
	local victim, dv = join(2)
	adult(dv, "only", "1", "Primordia")
	H.moveTo(thief, Islands.slot(victim, 1).Position)
	err(H.call(thief, "StealBegin", victim, 1), "err_unstealable")
end)
H.test("two thieves taking turns leave time to raise the shield", function()
	boot()
	local a, b = join(1), join(2)
	local victim, dv = join(3)
	adult(dv, "prize", "1")
	for _, p in { a, b } do H.moveTo(p, Islands.slot(victim, 1).Position) end
	ok(H.call(a, "StealBegin", victim, 1)) err(H.call(victim, "RaiseShield"), "err_steal_active")
	ok(H.call(a, "StealCancel"))
	err(H.call(b, "StealBegin", victim, 1), "err_steal_taken")
	ok(H.call(victim, "RaiseShield"))
end)
H.finish()
