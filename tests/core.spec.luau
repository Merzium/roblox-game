-- Server core over the real server code: persistence, dispatcher, shop, quests, social, trades, receipts.
local H = require("./harness")
local STORE = "Profiles_v1"
local CORE = { "ShopService", "TradeService", "SocialService", "QuestsService", "KeeperService", "MonetizationService", "BoardsService", "AnalyticsService" }
local Server, Shared, P, R

-- all = true loads every service; otherwise only this lane's, so nothing else moves coins during a test.
local function boot(opts, all)
	H.boot(opts)
	Server, Shared = H.game:GetService("ServerScriptService").Server, H.game:GetService("ReplicatedStorage").Shared
	if not all then
		for _, m in Server.Services:GetChildren() do
			if not table.find(CORE, m.Name) then m:Destroy() end
		end
	end
	H.startServer()
	P, R = H.require(Server.Profiles), H.require(Server.Replicator)
end
local function join(id)
	local p = H.addPlayer(id)
	H.step(1)
	return p, P.get(p)
end
local function saved(id) return H.stores[STORE]["p_" .. id] end
local function dump(v, skip)
	if type(v) ~= "table" then return tostring(v) end
	local keys = {}
	for k in v do if not (skip and skip[k]) then table.insert(keys, tostring(k)) end end
	table.sort(keys)
	for i, k in keys do keys[i] = k .. "=" .. dump(if v[k] ~= nil then v[k] else v[tonumber(k)], skip) end
	return "{" .. table.concat(keys, ",") .. "}"
end
local function ok(reply, msg) if not reply.ok then error((msg or "call failed") .. ": " .. tostring(reply.err), 2) end return reply.data end
local function err(reply, key) H.eq(reply.err, key) H.eq(reply.ok, false) end
local function count(t) local n = 0 for _ in t do n += 1 end return n end
local function sent(p, name, first)
	local out = {}
	for _, m in H.remoteLog[p] or {} do if m.name == name and (first == nil or m.args[1] == first) then table.insert(out, m) end end
	return out
end
local function creature(profile, species, uid)
	uid = uid or P.newUid()
	profile.creatures[uid] = { uid = uid, species = species or "Idol", level = 1, mutation = "none", locked = false, echo = false }
	return uid
end

---------------------------------------------------------------- persistence
H.test("new player gets the starter kit and a full snapshot", function()
	boot()
	local p, d = join(1)
	H.eq(d.coins, 50) H.eq(d.gems, 0)
	H.eq(d.creatures[d.slots["1"]].species, "Rootshade")
	H.eq(d.biomes.forest, true) H.eq(d.biomes.desert, nil)
	for _, key in { "coins", "gems", "income", "pot", "creatures", "slots", "away", "upgrades", "biomes", "runes", "codex", "stats", "quests", "achievements", "cosmetics", "passes", "settings", "shield", "kudos" } do
		assert(#sent(p, "State", key) > 0, "missing State " .. key)
	end
	for _, key in { "purchases", "version", "lastSeen", "kudosLog" } do H.eq(#sent(p, "State", key), 0, key) end
	H.eq(sent(p, "State", "kudos")[1].args[2], 5)
end)
H.test("save on leave, reload in another server", function()
	boot()
	local p, d = join(1)
	P.earn(p, 1000, "test")
	creature(d, "Thornmaw", "abc")
	H.removePlayer(p)
	H.step(1)
	H.eq(saved(1).lock, nil) H.eq(saved(1).data.passes, nil)
	boot({ keepStores = true, jobId = "job-2" })
	local _, d2 = join(1)
	H.eq(d2.coins, 1050) H.eq(d2.creatures.abc.species, "Thornmaw") H.eq(d2.stats.lifetimeCoins, 1000)
	assert(d2.stats.playtime >= 1, "playtime")
end)
H.test("autosave and BindToClose save everyone in parallel", function()
	boot()
	local a, b = join(1), join(2)
	P.earn(a, 5, "test")
	H.step(121)
	H.eq(saved(1).data.coins, 55)
	H.step(1000) assert(H.epoch + H.now - saved(1).lock.time <= 125, "autosave keeps the lock fresh")
	P.earn(b, 7, "test")
	H.dataDelay = 3
	local start = H.now
	H.shutdown()
	H.dataDelay = 0
	assert(H.now - start < 5, "parallel")
	H.eq(saved(2).data.coins, 57) H.eq(saved(1).lock, nil) H.eq(saved(2).lock, nil)
end)
H.test("session lock: a second server never touches a live profile", function()
	boot()
	local p = join(1)
	P.earn(p, 40, "test") P.save(p)
	boot({ keepStores = true, jobId = "job-2" })
	local before = dump(saved(1))
	local q = H.addPlayer(1)
	H.step(20)
	H.eq(P.get(q), nil)
	err(H.call(q, "Collect"), "err_loading")
	H.step(40)
	assert(string.find(H.raw[q].kicked, "servidor"), "localized kick")
	H.eq(dump(saved(1)), before)
	H.step(200) -- 260 s: still locked
	local r = H.addPlayer(1) H.step(1) H.eq(P.get(r), nil) H.removePlayer(r)
	H.step(40) -- the first server crashed: after 5 minutes its lock goes stale
	local _, d = join(1)
	H.eq(d.coins, 90) H.eq(saved(1).lock.jobId, "job-2")
end)
H.test("a hop waits for the old server to finish", function()
	boot()
	local p = join(1)
	P.earn(p, 1, "test") P.save(p)
	boot({ keepStores = true, jobId = "job-2" })
	local q = H.addPlayer(1)
	H.step(7)
	H.eq(P.get(q), nil)
	saved(1).lock = nil
	H.step(6)
	H.eq(P.get(q).coins, 51)
end)
H.test("losing the lock never overwrites newer data", function()
	boot()
	local p = join(1)
	saved(1).lock.jobId, saved(1).data = "other", { version = 1, coins = 999 }
	P.earn(p, 5, "test")
	H.eq(P.save(p), false)
	H.eq(saved(1).data.coins, 999)
	assert(H.raw[p].kicked, "kicked")
	H.step(5)
	H.eq(saved(1).data.coins, 999) H.eq(saved(1).lock.jobId, "other")
end)
H.test("rejoining the same server waits for the final save", function()
	boot()
	local p = join(1)
	P.earn(p, 40, "test")
	H.dataDelay = 2
	H.removePlayer(p)
	local q = H.addPlayer(1)
	H.step(6)
	H.dataDelay = 0
	H.eq(P.get(q).coins, 90) assert(saved(1).lock, "lock belongs to the new session")
end)
H.test("DataStore down on join: kicked, nothing written", function()
	boot()
	local p = join(1)
	P.earn(p, 500, "test")
	H.removePlayer(p) H.step(1)
	local before = dump(saved(1))
	boot({ keepStores = true })
	H.dataFail = function() return true end
	local q = H.addPlayer(1)
	H.step(30)
	assert(H.raw[q].kicked, "kicked") H.eq(P.get(q), nil)
	H.dataFail = nil
	H.shutdown() H.step(200)
	H.eq(dump(saved(1)), before)
end)
H.test("transient failures are retried on load and on leave", function()
	boot()
	local fails = 2
	H.dataFail = function() fails -= 1 return fails >= 0 end
	local p = H.addPlayer(1)
	H.step(10)
	P.earn(p, 10, "test")
	fails = 3
	H.removePlayer(p)
	H.step(20)
	H.eq(saved(1).data.coins, 60) H.eq(saved(1).lock, nil)
end)
H.test("leaving while the profile loads gives the lock back", function()
	boot()
	H.dataDelay = 3
	local p = H.addPlayer(1)
	H.step(1)
	H.removePlayer(p)
	H.step(10)
	H.dataDelay = 0
	H.eq(saved(1).lock, nil) H.eq(P.get(p), nil)
	local _, d = join(1)
	H.eq(d.coins, 50)
end)
H.test("data of a newer game version is left alone", function()
	boot()
	H.stores[STORE] = nil
	H.game:GetService("DataStoreService"):GetDataStore(STORE):SetAsync("p_1", { data = { version = 99, coins = 5 } })
	boot({ keepStores = true })
	local p = H.addPlayer(1)
	H.step(2)
	assert(H.raw[p].kicked, "kicked") H.eq(saved(1).data.version, 99) H.eq(saved(1).lock, nil)
end)
H.test("Studio without API access plays in memory", function()
	H.studio = true
	boot()
	H.dataFail = function() return true end
	local p, d = join(1)
	H.eq(d.coins, 50) H.eq(P.save(p), true)
	H.studio = false
end)
H.test("corrupt data is cleaned field by field", function()
	boot()
	local Schema = H.require(Server.ProfileSchema)
	local d = Schema.sanitize({
		coins = 0 / 0, gems = -5, pot = math.huge, items = { berry = 3 }, seeds = { s = { species = "Rootshade" } },
		creatures = { a = { species = "Rootshade", level = 7.9, mutation = "golden", echo = true, stage = 3 }, b = { species = "Nope" }, c = 5, d = { species = "Idol", level = 1e9, mutation = "zz", locked = 1 }, e = { species = {} } },
		slots = { ["1"] = "a", ["2"] = "a", ["3"] = "ghost", ["9"] = "d", ["23"] = "d", ["99"] = "d" }, away = { ghost = 5, a = 1e18 },
		upgrades = { tree = 1e9, zz = 4 }, biomes = { zz = true, secret = 1 }, codex = { ["Rootshade:none"] = true, ["x:y"] = true, ["Rootshade:golden"] = true, ["mutation:golden"] = true },
		stats = { picked = 0 / 0, zz = 4, playtime = 10 }, quests = { tutorial = 99, daily = "x", weekly = { week = 1, list = { { id = "zz" }, { id = "w_event", base = 1 } } } },
		cosmetics = { owned = { trail_leaf = true, zz = true }, trail = "aura_petal", decor = { ["1"] = "decor_lantern", ["2"] = "zz" } },
		settings = { music = "11", lang = "es" }, achievements = { a_pick = 50 }, purchases = "x", shield = 4,
	})
	H.eq(d.coins, 0) H.eq(d.gems, 0) H.eq(d.pot, 0) H.eq(d.items, nil) H.eq(d.seeds, nil)
	H.eq(count(d.creatures), 2) H.eq(dump(d.creatures.a), "{echo=true,level=7,locked=false,mutation=golden,species=Rootshade,uid=a}")
	H.eq(d.creatures.d.level, 25) H.eq(d.creatures.d.mutation, "none") H.eq(d.creatures.d.locked, false) H.eq(dump(d.slots), "{1=a}", "closed pedestals hold nothing")
	H.eq(d.away.ghost, nil) assert(d.away.a <= H.epoch + H.now + 180, "away clamp") H.eq(d.biomes.secret, nil)
	H.eq(d.upgrades.tree, 50) H.eq(d.upgrades.zz, nil) H.eq(count(d.codex), 2) H.eq(d.stats.picked, 0) H.eq(d.stats.zz, nil)
	H.eq(d.quests.tutorial, #H.require(Shared.Config.Quests).tutorial + 1) H.eq(#d.quests.weekly.list, 1) H.eq(dump(d.cosmetics), "{decor={1=decor_lantern},owned={trail_leaf=true}}")
	H.eq(d.settings.music, "7") H.eq(d.settings.lang, "es") H.eq(d.achievements.a_pick, 3)
	H.eq(dump(Schema.sanitize(d)), dump(d), "idempotent")
	for _, junk in { nil :: any, 5, "x", {} } do Schema.sanitize(junk) end
end)
H.test("money rejects nonsense", function()
	boot()
	local p, d = join(1)
	for _, n in { 0 / 0, math.huge, -math.huge, -5, 0 } do
		H.eq(P.earn(p, n, "t"), false)
		if n ~= 0 then H.eq(P.spend(p, n, "t"), false) end
	end
	H.eq(P.spend(p, 51, "t"), false) H.eq(d.coins, 50) H.eq(P.spend(p, 50, "t"), true) H.eq(d.coins, 0)
end)

---------------------------------------------------------------- dispatcher
local function fuzz(all)
	boot(nil, all)
	local Net = H.require(Shared.Net)
	local p, d = join(1)
	local q, dq = join(2)
	local gone = join(3)
	H.removePlayer(gone)
	H.step(130) -- join effects settle
	local skip = { playtime = true, lastSeen = true, pot = true, coins = all, lifetimeCoins = true, shield = all }
	local before, beforeQ = dump(d, skip), dump(dq, skip)
	local part = H.env.Instance.new("Part")
	local missing = H.require(Server.Dispatcher).missing()
	H.eq(all and #missing or 0, 0, table.concat(H.warnings, "\n"))
	local junk = { 0 / 0, math.huge, -math.huge, -1, 0, 1.5, 13, 1e308, "", "x", "__index", "\0\255", string.rep("a", 5000), {}, { 1, { a = 2 } }, true, false, part, p, gone, H.game, H.roblox.Vector3.new(1, 2, 3) }
	local rng, calls = H.env.Random.new(5), 0
	local function check(action, ...)
		local r = H.call(p, action, ...)
		calls += 1
		assert(type(r) == "table" and type(r.ok) == "boolean", action)
		assert(r.err ~= "err_internal" or table.find(missing, action), action .. " crashed: " .. tostring(H.warnings[#H.warnings]))
		H.step(1.2, 1.2)
	end
	for action, def in Net.actions do
		for _, v in junk do
			local args = {}
			for i = 1, #def.args do args[i] = v end
			if #def.args == 0 then args[1] = v end
			check(action, table.unpack(args))
		end
		for _ = 1, 12 do
			local n, args = rng:NextInteger(0, #def.args + 2), {}
			if n == 0 and #def.args == 0 then n = 1 end
			for i = 1, n do args[i] = junk[rng:NextInteger(1, #junk + 1)] end
			check(action, table.unpack(args, 1, n))
		end
	end
	assert(calls > 1000, "enough calls")
	H.eq(dump(d, skip), before) H.eq(dump(dq, skip), beforeQ)
end
H.test("fuzz: garbage of every type to every core action changes nothing", function() fuzz(false) end)
H.test("fuzz: the same against every service", function() fuzz(true) end)
H.test("argument count, types and rate are enforced", function()
	boot()
	local p = join(1)
	err(H.call(p, "PlaceDecor", 1), "err_bad_request") err(H.call(p, "PlaceDecor", 1, "", 1), "err_bad_request")
	err(H.call(p, "PlaceDecor", 1.5, ""), "err_bad_request") err(H.call(p, "PlaceDecor", 25, ""), "err_bad_request")
	H.step(5)
	local limited = 0
	for _ = 1, 50 do if H.call(p, "PlaceDecor", 1, "").err == "err_rate" then limited += 1 end end
	H.eq(limited, 42)
	H.step(1)
	ok(H.call(p, "PlaceDecor", 1, ""))
end)
H.test("a crashing or yielding handler is contained and serialized", function()
	boot()
	local D = H.require(Server.Dispatcher)
	local trace = {}
	D.register("Collect", function() error("boom") end)
	D.register("Store", function(_, _, slot) table.insert(trace, "in" .. slot) H.task.wait(1) table.insert(trace, "out" .. slot) return true end)
	local p = join(1)
	err(H.call(p, "Collect"), "err_internal")
	for i = 1, 3 do H.task.spawn(function() H.call(p, "Store", i) end) end
	H.step(5)
	H.eq(#trace, 6)
	for i = 1, 5, 2 do H.eq(string.sub(trace[i], 1, 2), "in") H.eq(string.sub(trace[i], 3), string.sub(trace[i + 1], 4)) end
end)

---------------------------------------------------------------- shop
H.test("upgrades cost exactly the config price, stop at the top and wait for a rebirth", function()
	boot()
	local p, d = join(1)
	d.coins = 100000
	ok(H.call(p, "BuyUpgrade", "collector")) H.eq(d.coins, 85000) err(H.call(p, "BuyUpgrade", "collector"), "err_max")
	ok(H.call(p, "BuyUpgrade", "land")) H.eq(d.coins, 84750) H.eq(d.stats.expanded, 1) ok(H.call(p, "BuyUpgrade", "land")) H.eq(d.coins, 84750 - 11250) H.step(1)
	err(H.call(p, "BuyUpgrade", "land"), "err_no_coins") err(H.call(p, "BuyUpgrade", "nope"), "err_not_found") err(H.call(p, "BuyUpgrade", "prism"), "err_need_rebirth")
	d.stats.rebirths = 1 d.coins = 1e8 ok(H.call(p, "BuyUpgrade", "prism")) H.eq(d.upgrades.prism, 1)
	H.step(1) ok(H.call(p, "BuyUpgrade", "den")) H.eq(P.denCapacity(d), 18)
end)
H.test("cosmetics: gems, passes, equip and decor", function()
	boot()
	local p, d = join(1)
	err(H.call(p, "BuyCosmetic", "trail_leaf"), "err_no_gems") err(H.call(p, "EquipCosmetic", "trail_leaf", true), "err_not_owned")
	P.earn(p, 40, "t", "gems")
	ok(H.call(p, "BuyCosmetic", "trail_leaf")) H.eq(d.gems, 20) err(H.call(p, "BuyCosmetic", "trail_leaf"), "err_owned") H.step(2)
	ok(H.call(p, "EquipCosmetic", "trail_leaf", true)) H.step(1) H.eq(p:GetAttribute("Trail"), "trail_leaf")
	ok(H.call(p, "EquipCosmetic", "trail_leaf", false)) H.step(1) H.eq(p:GetAttribute("Trail"), "")
	err(H.call(p, "BuyCosmetic", "trail_royal"), "err_pass") err(H.call(p, "PlaceDecor", 1, "decor_lantern"), "err_not_owned")
	ok(H.call(p, "BuyCosmetic", "decor_lantern")) ok(H.call(p, "PlaceDecor", 6, "decor_lantern")) H.eq(d.cosmetics.decor["6"], "decor_lantern")
	err(H.call(p, "PlaceDecor", 7, "decor_lantern"), "err_bad_request") ok(H.call(p, "PlaceDecor", 6, "")) H.eq(d.cosmetics.decor["6"], nil) H.step(2)
	err(H.call(p, "BuyCosmetic", "trail_phoenix"), "err_need_rebirth") d.stats.rebirths = 1 ok(H.call(p, "EquipCosmetic", "trail_phoenix", true))
end)

---------------------------------------------------------------- quests
H.test("tutorial, daily and achievement rewards are paid exactly once", function()
	boot()
	local p, d = join(1)
	local Q = H.require(Server.Services.QuestsService)
	err(H.call(p, "ClaimQuest", "t_pick"), "err_not_found") Q.bump(p, "picked", 1)
	H.eq(d.coins, 60, "a tutorial step pays by itself") H.eq(d.quests.tutorial, 2) H.eq(#sent(p, "Fx", "QuestDone"), 1)
	Q.bump(p, "picked", 1) err(H.call(p, "ClaimQuest", "t_pick"), "err_not_found") H.eq(d.coins, 60) H.step(2)
	d.quests.tutorial = #H.require(Shared.Config.Quests).tutorial + 1 -- the rest must not pay in between
	local row = d.quests.daily.list[1]
	local def for _, q in H.require(Shared.Config.Quests).daily do if q.id == row.id then def = q end end
	Q.bump(p, def.stat, def.goal)
	local coins = d.coins
	local r = {}
	for i = 1, 3 do H.task.spawn(function() r[i] = H.call(p, "ClaimQuest", row.id) end) end
	H.eq(d.coins, coins + def.coins) H.eq(r[1].ok, true) err(r[2], "err_claimed") err(r[3], "err_claimed")
	Q.bump(p, "picked", 600) H.step(2)
	local gems = d.gems
	ok(H.call(p, "ClaimAchievement", "a_pick")) ok(H.call(p, "ClaimAchievement", "a_pick")) err(H.call(p, "ClaimAchievement", "a_pick"), "err_not_done")
	H.eq(d.gems, gems + 20)
end)
H.test("quest picks: deterministic, no PvP for protected players, at most one otherwise", function()
	local PVP = { stealAttempts = true, stolen = true, defended = true }
	local defs, seen = {}, 0
	for round = 1, 2 do
		boot()
		local Quests = H.require(Shared.Config.Quests)
		for _, g in { Quests.daily, Quests.weekly } do for _, q in g do defs[q.id] = q end end
		for id = 1, 40 do
			local p, d = join(id)
			if round == 2 then
				d.stats.playtime = 5000
				d.quests.daily.day, d.quests.weekly.week = 0, 0
				H.require(Server.Services.QuestsService).onLoad(p, d)
			end
			for _, g in { d.quests.daily.list, d.quests.weekly.list } do
				local pvp, ids = 0, {}
				for _, row in g do assert(not ids[row.id], "duplicate") ids[row.id] = true if PVP[defs[row.id].stat] then pvp += 1 end end
				H.eq(#g, if g == d.quests.daily.list then 3 else 2)
				assert(pvp <= (if round == 1 then 0 else 1), "pvp") seen += pvp
			end
			local a = dump(d.quests.daily.list) d.quests.daily.day = 0
			H.require(Server.Services.QuestsService).onLoad(p, d) H.eq(dump(d.quests.daily.list), a)
		end
	end
	assert(seen > 5, "PvP quests do appear for veterans")
end)
H.test("day change: a finished, unclaimed quest is paid automatically and new ones arrive", function()
	boot()
	local p, d = join(1)
	local day, coins = d.quests.daily.day, d.coins
	for _, row in d.quests.daily.list do
		for _, q in H.require(Shared.Config.Quests).daily do if q.id == row.id then assert(not q.retired, q.id) d.stats[q.stat] += q.goal coins += q.coins end end
	end
	H.epoch += 86400
	H.step(31)
	H.eq(d.quests.daily.day, day + 1) H.eq(d.coins, coins)
	H.epoch -= 86400
end)

---------------------------------------------------------------- social
H.test("kudos once per target and day, settings, friends", function()
	boot()
	local ps = {} for i = 1, 7 do ps[i] = join(i) end
	local p, d = ps[1], P.get(ps[1])
	err(H.call(p, "GiveKudos", p), "err_self") H.step(2)
	ok(H.call(p, "GiveKudos", ps[2])) err(H.call(p, "GiveKudos", ps[2]), "err_kudos_given") H.step(1)
	H.eq(P.get(ps[2]).stats.kudosReceived, 1) H.eq(ps[2]:GetAttribute("Reputation"), 1) H.eq(R.value(p, "kudos"), 4)
	for i = 3, 6 do H.step(2) ok(H.call(p, "GiveKudos", ps[i])) end
	H.step(2) err(H.call(p, "GiveKudos", ps[7]), "err_kudos_empty") H.eq(d.stats.kudosGiven, 5)
	err(H.call(p, "SetSetting", "music", "11"), "err_bad_request") err(H.call(p, "SetSetting", "zz", "on"), "err_bad_request")
	ok(H.call(p, "SetSetting", "lang", "en")) H.eq(d.settings.lang, "en")
	local Social = H.require(Server.Services.SocialService)
	H.eq(Social.hasFriend(p), false)
	local f = H.env.Instance.new("Player") -- friendship is read when the friend joins
	f:Destroy()
	H.raw[p].friends = { [8] = true }
	local real = H.addPlayer(8) H.friends(p, real) Social.onLeave(real) Social.onLoad(real) H.step(1)
	H.eq(Social.hasFriend(p), true) H.removePlayer(real) H.step(1) H.eq(Social.hasFriend(p), false)
end)

---------------------------------------------------------------- trades
local function traders()
	boot()
	local a, da = join(1)
	local b, db = join(2)
	da.stats.playtime, db.stats.playtime = 5000, 5000
	return a, da, b, db, creature(da, "Thornmaw"), creature(db, "AbyssWalker")
end
local function openTrade(a, b)
	ok(H.call(a, "TradeRequest", b)) ok(H.call(b, "TradeRespond", a, true))
end
-- Every uid exists exactly once across both profiles.
local function conserved(da, db, n)
	for uid in da.creatures do assert(not db.creatures[uid], "duplicated " .. uid) end
	H.eq(count(da.creatures) + count(db.creatures), n, "creatures")
end
H.test("trade: happy path swaps, counts and saves both", function()
	local a, da, b, db, ua, ub = traders()
	openTrade(a, b)
	ok(H.call(a, "TradeOffer", ua, true)) ok(H.call(b, "TradeOffer", ub, true))
	local last = sent(a, "Trade") last = last[#last].args[1]
	H.eq(last.with.id, 2) H.eq(last.mine[1], ua) H.eq(last.theirs[1].species, "AbyssWalker")
	ok(H.call(a, "TradeReady", true)) ok(H.call(b, "TradeReady", true))
	H.step(4) assert(da.creatures[ua], "not yet")
	H.step(2)
	assert(da.creatures[ub] and db.creatures[ua], "swapped") conserved(da, db, 4) H.eq(da.stats.trades, 1) H.eq(db.stats.trades, 1)
	assert(saved(1).data.creatures[ub] and not saved(1).data.creatures[ua] and saved(2).data.creatures[ua] and not saved(2).data.creatures[ub], "both stored")
	H.eq(sent(a, "Trade")[#sent(a, "Trade")].args[1], nil)
	err(H.call(a, "TradeReady", true), "err_not_found")
end)
H.test("trade: any change resets both ready flags and the countdown", function()
	local a, da, b, db, ua = traders()
	local ua2 = creature(da)
	openTrade(a, b) ok(H.call(a, "TradeOffer", ua, true)) err(H.call(a, "TradeReady", 1 :: any), "err_bad_request")
	ok(H.call(a, "TradeReady", true)) ok(H.call(b, "TradeReady", true)) H.step(4)
	ok(H.call(a, "TradeOffer", ua2, true)) H.step(10)
	conserved(da, db, 5) assert(da.creatures[ua], "cancelled countdown")
	local s = sent(b, "Trade") s = s[#s].args[1] H.eq(s.myReady, false) H.eq(s.theirReady, false) H.eq(s.locksAt, nil)
	ok(H.call(a, "TradeReady", true)) ok(H.call(b, "TradeReady", true)) H.step(3) ok(H.call(b, "TradeReady", false)) H.step(10) assert(da.creatures[ua], "un-ready stops it")
end)
H.test("trade: only free stored objects, never someone else's, never twice", function()
	local a, da, b, db, ua, ub = traders()
	openTrade(a, b)
	err(H.call(a, "TradeOffer", da.slots["1"], true), "err_trade_item") err(H.call(a, "TradeOffer", ub, true), "err_trade_item") err(H.call(a, "TradeOffer", "ghost", true), "err_trade_item")
	da.creatures[ua].locked = true err(H.call(a, "TradeOffer", ua, true), "err_trade_item") da.creatures[ua].locked = false
	da.away[ua] = H.epoch * 2 err(H.call(a, "TradeOffer", ua, true), "err_trade_item") da.away[ua] = nil
	H.step(1) da.creatures[ua].echo = true err(H.call(a, "TradeOffer", ua, true), "err_trade_item") da.creatures[ua].echo = false
	H.step(3)
	ok(H.call(a, "TradeOffer", ua, true)) err(H.call(a, "TradeOffer", ua, true), "err_bad_request")
	for _ = 1, 5 do H.step(1) ok(H.call(a, "TradeOffer", creature(da), true)) end
	err(H.call(a, "TradeOffer", creature(da), true), "err_trade_max")
	conserved(da, db, 10)
end)
H.test("trade: offered object that changes during the countdown aborts everything", function()
	for _, change in { "slot", "gone", "locked", "full" } do
		local a, da, b, db, ua, ub = traders()
		openTrade(a, b) ok(H.call(a, "TradeOffer", ua, true)) ok(H.call(a, "TradeOffer", creature(da), true)) ok(H.call(b, "TradeOffer", ub, true)) ok(H.call(a, "TradeReady", true)) ok(H.call(b, "TradeReady", true)) H.step(2)
		local n = 5
		if change == "slot" then da.slots["2"] = ua elseif change == "gone" then da.creatures[ua] = nil n = 4 elseif change == "locked" then da.creatures[ua].locked = true
		else for _ = 1, 11 do creature(db) end n = 16 end
		H.step(6)
		assert(db.creatures[ub] and not db.creatures[ua], change) conserved(da, db, n)
		H.eq(sent(b, "Trade")[#sent(b, "Trade")].args[1], nil)
	end
end)
H.test("trade: leaving or cancelling mid-countdown moves nothing", function()
	for _, how in { "leave", "cancel" } do
		local a, da, b, db, ua, ub = traders()
		openTrade(a, b) ok(H.call(a, "TradeOffer", ua, true)) ok(H.call(b, "TradeOffer", ub, true)) ok(H.call(a, "TradeReady", true)) ok(H.call(b, "TradeReady", true)) H.step(4.9)
		if how == "leave" then H.removePlayer(a) else ok(H.call(a, "TradeCancel")) end
		H.step(10)
		assert(da.creatures[ua] and db.creatures[ub], how) conserved(da, db, 4)
		if how == "leave" then assert(saved(1).data.creatures[ua] and not saved(1).data.creatures[ub], "stored as it was") end
		err(H.call(b, "TradeReady", true), "err_not_found")
	end
end)
-- Both ready; the commit starts 5 s later. Returns the uids too.
local function readyTrade()
	local a, da, b, db, ua, ub = traders()
	P.save(a) P.save(b)
	openTrade(a, b) ok(H.call(a, "TradeOffer", ua, true)) ok(H.call(b, "TradeOffer", ub, true)) ok(H.call(a, "TradeReady", true)) ok(H.call(b, "TradeReady", true))
	H.step(4.9)
	return a, b, ua, ub, da.slots["1"], db.slots["1"]
end
-- New server on the same DataStores, without any shutdown. Every object must exist exactly once.
local function recovered(ua, ub, sa, sb, msg)
	local swapped
	for round = 1, 2 do -- the second crash comes right after the recovery, before anything else is saved
		boot({ keepStores = true })
		local a, b = H.addPlayer(1), H.addPlayer(2)
		H.step(2)
		local da, db = P.get(a), P.get(b)
		assert(da and db, msg .. ": both load")
		H.eq(count(da.creatures) + count(db.creatures), 4, msg .. " total")
		assert(da.creatures[sa] and db.creatures[sb], msg .. ": bystanders")
		local now = da.creatures[ub] ~= nil
		if now then assert(db.creatures[ua], msg .. ": lost") else assert(da.creatures[ua] and db.creatures[ub], msg .. ": lost") end
		assert(swapped == nil or swapped == now, msg .. ": the outcome changed")
		H.eq(#da.pending + #db.pending, 0, msg .. " pending")
		swapped = now
	end
	return swapped
end
H.test("trade journal: a crash at any moment conserves every object", function()
	local seen = {}
	for step = 0, 40 do
		local _, _, ua, ub, sa, sb = readyTrade()
		-- A is slower than B, so every order of half-finished writes is visited
		local n = 0
		H.dataFail = function() n += 1 H.task.wait(if n % 2 == 1 then 1.5 else 0.6) return false end
		H.step(0.1 + step * 0.2)
		seen[tostring(recovered(ua, ub, sa, sb, "crash " .. step))] = true
	end
	assert(seen["true"] and seen["false"], "both outcomes were reached")
end)
H.test("trade journal: every DataStore call failing, once or for good, conserves every object", function()
	for call = 1, 7 do
		for _, mode in { "once", "forGood", "writtenButTimedOut", "writtenThenDown" } do
			local _, _, ua, ub, sa, sb = readyTrade()
			local n = 0
			local function hit() return n == call or (n > call and (mode == "forGood" or mode == "writtenThenDown")) end
			local late = string.sub(mode, 1, 7) == "written"
			H.dataFail = function() n += 1 return hit() and not (late and n == call) end
			H.dataAckFail = function() return late and hit() end
			H.step(25)
			recovered(ua, ub, sa, sb, mode .. " " .. call)
		end
	end
end)
H.test("trade journal: random delays, failures, leaves, rejoins and a crash", function()
	local rng, swaps = H.env.Random.new(11), 0
	for round = 1, 80 do
		local a, b, ua, ub, sa, sb = readyTrade()
		local bad = rng:NextInteger(0, 3) * 0.12
		H.dataFail = function() H.task.wait(rng:NextNumber(0, 2)) return rng:NextNumber() < bad end
		H.dataAckFail = function() return rng:NextNumber() < bad end
		for _, p in { a, b } do
			if rng:NextNumber() < 0.5 then
				H.task.delay(rng:NextNumber(0, 8), function()
					H.removePlayer(p)
					H.task.wait(rng:NextNumber(0, 2))
					H.addPlayer(p.UserId)
				end)
			end
		end
		H.step(rng:NextNumber(0, 40))
		if recovered(ua, ub, sa, sb, "round " .. round) then swaps += 1 end
	end
	assert(swaps > 10 and swaps < 70, "both outcomes: " .. swaps)
end)
H.test("trade journal: a reload that cancels a trade beats a slow commit", function()
	local a, _, ua, ub, sa, sb = readyTrade()
	local n = 0
	H.dataFail = function() n += 1 if n == 3 then H.task.wait(6) end return false end -- 1, 2: profiles, 3: the record
	H.step(1)
	H.removePlayer(a) H.step(1) local again = H.addPlayer(1) H.step(1)
	assert(P.get(again).creatures[ua], "cancelled on load") P.save(again)
	H.step(10)
	P.save(H.players()[1]) P.save(H.players()[2])
	H.eq(recovered(ua, ub, sa, sb, "slow commit"), false)
end)
H.test("trade journal: an unclear commit is asked again before anyone moves on", function()
	local a, _, ua, ub, sa, sb = readyTrade()
	local n = 0
	H.dataFail = function() n += 1 return false end
	H.dataAckFail = function() return n == 3 end
	H.step(10) assert(P.get(a).creatures[ub], "swapped while playing") P.save(a)
	H.eq(recovered(ua, ub, sa, sb, "unclear"), true)
end)
H.test("trade journal: offered objects are frozen while committing, the rest is not", function()
	local a, b, ua, ub = readyTrade()
	local D, touched = H.require(Server.Dispatcher), {}
	D.register("Sell", function(_, _, uid) table.insert(touched, uid) return true end)
	H.dataDelay = 1
	H.step(0.5)
	err(H.call(a, "Sell", ua), "err_trade_frozen") ok(H.call(a, "Sell", "other")) H.eq(#touched, 1)
	err(H.call(b, "TradeCancel"), "err_busy") err(H.call(b, "TradeOffer", "x", false), "err_busy") err(H.call(b, "TradeReady", false), "err_busy")
	H.step(8) H.dataDelay = 0
	assert(P.get(a).creatures[ub] and P.get(b).creatures[ua], "swapped") ok(H.call(b, "Sell", ua))
	H.eq(count(H.stores.Trades_v1), 0, "record cleaned up") H.eq(#saved(1).data.pending, 0)
end)
H.test("trade journal: an unreadable trade blocks the load instead of guessing", function()
	local _, _, ua, ub, sa, sb = readyTrade()
	H.dataFail = function() H.task.wait(1) return false end
	H.step(2.3) -- the record is written, no profile has its side yet
	H.eq(count(H.stores.Trades_v1), 1) H.eq(#saved(1).data.pending, 1)
	boot({ keepStores = true })
	local n = 0
	H.dataFail = function() n += 1 return n > 1 end
	local a = H.addPlayer(1) H.step(60)
	assert(H.raw[a].kicked and not P.get(a), "kicked") H.eq(#saved(1).data.pending, 1) assert(saved(1).data.creatures[ua], "untouched")
	H.eq(recovered(ua, ub, sa, sb, "later"), true)
end)
H.test("trade: requests expire, need playtime and respect settings", function()
	local a, da, b, db = traders()
	err(H.call(a, "TradeRequest", a), "err_self") err(H.call(b, "TradeRespond", a, true), "err_expired") H.step(2)
	ok(H.call(a, "TradeRequest", b)) err(H.call(a, "TradeRequest", b), "err_trade_pending") H.step(21) err(H.call(b, "TradeRespond", a, true), "err_expired")
	db.settings.trades = "off" err(H.call(a, "TradeRequest", b), "err_trades_off_other") db.settings.trades = "on" H.step(2)
	da.stats.playtime = 10 err(H.call(a, "TradeRequest", b), "err_trade_new") da.stats.playtime = 5000 H.step(2)
	local c = join(3) P.get(c).stats.playtime = 5000
	openTrade(a, b) err(H.call(c, "TradeRequest", a), "err_trade_busy") err(H.call(a, "TradeReady", true), "err_trade_empty")
end)

---------------------------------------------------------------- Robux
local PRODUCT = H.roblox.Enum.ProductPurchaseDecision
local function receipts()
	boot()
	local C = H.require(Shared.Config.Products)
	C.productByKey.fireworks.robloxId, C.passByKey.vip.robloxId = 222, 333
	local p, d = join(1)
	return p, d, function(id, purchase, user)
		return H.asServer(H.game:GetService("MarketplaceService").ProcessReceipt, { PlayerId = user or 1, ProductId = id, PurchaseId = purchase, CurrencySpent = 15 })
	end
end
H.test("receipts: granted once and remembered across servers", function()
	local p, _, buy = receipts()
	H.eq(buy(222, "r1"), PRODUCT.PurchaseGranted) H.eq(#sent(p, "Fx", "Fireworks"), 1) H.eq(saved(1).data.purchases[1], "r1")
	H.eq(buy(222, "r1"), PRODUCT.PurchaseGranted) H.eq(#sent(p, "Fx", "Fireworks"), 1)
	H.eq(buy(0, "r2"), PRODUCT.NotProcessedYet) H.eq(buy(999, "r3"), PRODUCT.NotProcessedYet) H.eq(buy(222, "r4", 77), PRODUCT.NotProcessedYet)
	H.removePlayer(p) H.step(2)
	local again = join(1)
	H.eq(buy(222, "r1"), PRODUCT.PurchaseGranted) H.eq(#sent(again, "Fx", "Fireworks"), 0)
end)
H.test("receipts: a failed save is not acknowledged and the retry does not double the grant", function()
	local p, d, buy = receipts()
	H.dataFail = function() return true end
	H.eq(buy(222, "r1"), PRODUCT.NotProcessedYet) H.eq(saved(1).data, nil)
	H.dataFail = nil
	H.eq(buy(222, "r1"), PRODUCT.PurchaseGranted) H.eq(#sent(p, "Fx", "Fireworks"), 1)
	H.dataDelay = 3
	local answer H.addPlayer(2)
	H.task.spawn(function() answer = buy(222, "early", 2) end)
	H.step(10) H.dataDelay = 0
	H.eq(answer, PRODUCT.PurchaseGranted, "receipt that arrives while loading")
	for i = 1, 150 do buy(222, "f" .. i) end
	H.eq(#d.purchases, 100) H.eq(d.purchases[100], "f150")
end)
H.test("gem packs give exactly what they say, once; the bundle opens its three passes", function()
	local p, d, buy = receipts()
	local C = H.require(Shared.Config.Products)
	C.productByKey.gems1.robloxId, C.passByKey.looks.robloxId = 444, 555
	local before = d.gems
	buy(444, "g1") buy(444, "g1")
	H.eq(d.gems, before + 150) H.eq(saved(1).data.gems, before + 150)
	H.removePlayer(p) H.step(2)
	H.ownedPasses[1] = { [555] = true }
	local q, d2 = join(1)
	H.step(1)
	for _, key in { "themes", "effects", "decor" } do H.eq(d2.passes[key], true) end
	H.eq(d2.passes.vip, nil)
	H.ownedPasses = {}
end)
H.test("passes come from Roblox, not from the prompt", function()
	local p, d = receipts()
	local prompt = H.signal(H.game:GetService("MarketplaceService"), "PromptGamePassPurchaseFinished")
	prompt:Fire(p, 333, true) H.step(80) H.eq(d.passes.vip, nil)
	prompt:Fire(p, 333, true) H.step(1) H.ownedPasses[1] = { [333] = true } H.step(10)
	H.eq(d.passes.vip, true) H.eq(p:GetAttribute("Vip"), true) H.eq(P.denCapacity(d), 20)
	H.removePlayer(p) H.step(1) H.eq(saved(1).data.passes, nil)
	local q, d2 = join(1) H.eq(d2.passes.vip, true) H.eq(q:GetAttribute("Vip"), true)
	ok(H.call(q, "EquipCosmetic", "trail_royal", true)) H.ownedPasses = {}
end)

---------------------------------------------------------------- boards, analytics, text
H.test("boards are written, sorted and cached", function()
	boot()
	local a, b = join(1), join(2)
	P.earn(a, 10, "t") P.earn(b, 500.5, "t") H.step(200)
	local data = ok(H.call(a, "GetBoards"))
	H.eq(data.coins[1].name, "P2") H.eq(data.coins[1].value, 500) H.eq(data.coins[2].value, 10) H.eq(#data.defended, 0) H.eq(data.plot[1].value, 600) H.eq(data.best[1].value, 600)
	H.dataFail = function() return true end H.step(200) H.eq(ok(H.call(a, "GetBoards")).coins[1].value, 500)
end)
H.test("analytics: funnel once, economy aggregated", function()
	boot()
	local p = join(1)
	local Q = H.require(Server.Services.QuestsService)
	P.get(p).quests.tutorial = 99 -- its steps would add their own coins
	for _ = 1, 3 do Q.bump(p, "picked") P.earn(p, 5, "sell") end
	H.step(61) H.removePlayer(p) H.step(1)
	local n, eco = 0, 0
	for _, row in H.analytics do
		if row[1] == "LogOnboardingFunnelStepEvent" then n += 1 elseif row[1] == "LogEconomyEvent" then eco += 1 H.eq(row[5], 15) H.eq(row[7], "sell") end
	end
	H.eq(n, 2) H.eq(eco, 1)
end)
H.test("every text key used by the server exists in both languages", function()
	boot()
	local Locale = H.require(Shared.Locale)
	local function cfg(n) return H.require(Shared.Config[n]) end
	local keys, fs = {}, require("@lune/fs")
	local function scan(dir)
		for _, f in fs.readDir(dir) do
			if fs.isDir(dir .. "/" .. f) then scan(dir .. "/" .. f) else
				for k in string.gmatch(fs.readFile(dir .. "/" .. f), '"([a-z]+_[%w_]+)"') do
					if string.match(k, "^err_") or string.match(k, "^toast_") or string.match(k, "^kick_") then keys[k] = true end
				end
			end
		end
	end
	scan("src/server")
	for _, s in { "locked", "failed", "newer" } do keys["kick_" .. s] = true end
	for _, g in { "tutorial", "daily", "weekly" } do for _, q in cfg("Quests")[g] do keys["quest_" .. q.id] = true end end
	for _, a in cfg("Achievements") do keys["achievement_" .. a.id] = true keys["achievement_desc_" .. a.id] = true end
	for _, u in cfg("Upgrades").list do keys["upgrade_" .. u.id] = true keys["upgrade_desc_" .. u.id] = true end
	for _, x in cfg("Products").passes do keys["pass_" .. x.key] = true keys["pass_desc_" .. x.key] = true end
	for _, x in cfg("Products").products do keys["product_" .. x.key] = true keys["product_desc_" .. x.key] = true end
	for _, c in cfg("Cosmetics").list do keys["cosmetic_" .. c.id] = true end
	local gaps = {}
	for _, lang in { "es", "en" } do
		Locale.setLanguage(lang)
		for k in keys do if Locale.t(k) == k then table.insert(gaps, k) end end
	end
	table.sort(gaps)
	H.eq(table.concat(gaps, " "), "")
end)
H.test("reputation counts kudos and defences", function()
	H.boot()
	H.startServer()
	local p = H.addPlayer(71)
	H.step(3)
	local Server = H.game:GetService("ServerScriptService").Server
	H.asServer(function()
		H.require(Server.Services.QuestsService).bump(p, "defended", 2)
		H.require(Server.Services.QuestsService).bump(p, "kudosReceived", 1)
	end)
	H.step(1)
	H.eq(p:GetAttribute("Reputation"), 3)
end)
H.finish()
