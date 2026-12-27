-- The player's own growth on the real server: XP, chain, levels, talents, jobs, the gift of the day, the tutorial and old saves.
local H = require("./harness")
local buildWorld = require("./gameplay_kit")
local V3 = H.roblox.Vector3
local STORE = "Profiles_v1"

local S, Services, Profiles, Keeper, Tasks, Quests, Economy, Quest, Xp, DropService
local function boot(opts)
	H.boot(opts)
	S = H.game:GetService("ReplicatedStorage").Shared
	Keeper, Tasks, Quests, Economy = H.require(S.Config.Keeper), H.require(S.Config.Tasks), H.require(S.Config.Quests), H.require(S.Logic.Economy)
	buildWorld()
	H.startServer()
	local server = H.game:GetService("ServerScriptService").Server
	Services, Profiles = server.Services, H.require(server.Profiles)
	Quest, Xp, DropService = H.require(Services.QuestsService), H.require(Services.KeeperService), H.require(Services.DropService)
end
local function join(id, veteran)
	local p = H.addPlayer(id)
	H.step(1.5)
	local d = assert(Profiles.get(p), "profile")
	if veteran then
		d.quests.tutorial = #Quests.tutorial + 1
		d.stats.playtime = 5000
		H.step(3)
	end
	return p, d
end
local function ok(reply) if not reply.ok then error("call failed: " .. tostring(reply.err), 2) end return reply.data end
local function err(reply, key) H.eq(reply.ok, false) H.eq(reply.err, key) end
local function sent(p, name, first)
	local out = {}
	for _, m in H.remoteLog[p] or {} do if m.name == name and (first == nil or m.args[1] == first or m.args[2] == first) then table.insert(out, m.args) end end
	return out
end
local function bump(p, stat, n) H.asServer(Quest.bump, p, stat, n) end
local function xp(p, kind, n) H.asServer(Xp.xp, p, kind, n) end
local function xpFor(level) local n = 0 for i = 1, level - 1 do n += Keeper.need(i) end return n end
local function give(p, d, id, goal, big) -- puts one job in front of the player
	d.task.id, d.task.goal, d.task.big, d.task.base = id, goal, big == true, d.stats[Tasks.byId[id].stat]
end

---------------------------------------------------------------- XP and levels
H.test("XP: levels, powers and one summary however many come together", function()
	boot()
	local p, d = join(1, true)
	H.eq(p:GetAttribute("Level"), 1) H.eq(p:GetAttribute("Rank"), 1) H.eq(p:GetAttribute("Chain"), 0)
	local base = d.xp
	xp(p, "discover", xpFor(4)) xp(p, "discover", Keeper.need(4))
	H.step(0.5)
	H.eq(d.xp, base + xpFor(5)) H.eq(p:GetAttribute("Level"), 5) H.eq(p:GetAttribute("Rank"), 2) H.eq(H.asServer(Xp.level, p), 5)
	local ups = sent(p, "Fx", "KeeperLevel")
	H.eq(#ups, 1, "one summary") H.eq(ups[1][2].level, 5) H.eq(ups[1][2].rankUp, true) H.eq(table.concat(ups[1][2].powers, " "), "dash leap")
	H.eq(sent(p, "Fx", "KeeperUp")[1][2].player, p)
	xp(p, "discover", 0) xp(p, "discover", -5) xp(p, "discover", 0 / 0) xp(p, "discover", math.huge)
	H.eq(d.xp, base + xpFor(5), "nonsense gives nothing")
	xp(p, "discover", 1e12) H.eq(p:GetAttribute("Level"), Keeper.MAX) H.eq(select(3, Keeper.progress(d.xp)), 0)
end)
H.test("chain: grows with each thing, up to its top, and is lost after a pause", function()
	boot()
	local p, d = join(1, true)
	local function gained(kind) local before = d.xp xp(p, kind, 100) return d.xp - before end
	H.eq(gained("catch"), 100) H.eq(gained("catch"), 110) H.eq(gained("place"), 120) H.eq(gained("catch"), 120, "placing keeps it but does not raise it")
	H.step(Keeper.CHAIN_SECONDS - 1) H.eq(gained("catch"), 130)
	for _ = 1, 12 do gained("catch") end
	H.eq(gained("catch"), 200) H.eq(p:GetAttribute("Chain"), Keeper.CHAIN_MAX)
	H.step(Keeper.CHAIN_SECONDS + 1) H.eq(gained("catch"), 100) H.eq(p:GetAttribute("Chain"), 1)
	H.eq(sent(p, "Fx", "Xp")[1][2].amount, 100)
end)
H.test("what gives XP: catches by rarity (won ones more, dropped ones nothing), counters, zones and evolutions", function()
	boot()
	local p, d = join(1, true)
	local function gained(fn) H.step(Keeper.CHAIN_SECONDS + 1) local before = d.xp fn() return d.xp - before end
	local function pick(options)
		H.moveTo(p, V3.new(0, 3, 30)) H.step(0.3)
		local id = H.asServer(DropService.add, "lobby", V3.new(0, 0, 30), { species = "HaloNovice", mutation = "none", spilled = options.spilled, life = 600 })
		if options.won then local drop = H.asServer(DropService.get, id) drop.won, drop.wonUntil = p.UserId, math.huge end
		ok(H.call(p, "PickUp", id))
		H.moveTo(p, V3.new(0, 500, 30)) H.step(1) H.moveTo(p, V3.new(0, 3, 30)) H.step(1) -- hands empty again
	end
	d.quests.tutorial, d.task.id = #Quests.tutorial + 1, "k_trial" -- a job that none of this finishes
	d.task.goal, d.task.base = 1000, 0
	H.eq(gained(function() pick({}) end), Keeper.XP.catch[3])
	H.eq(gained(function() pick({ won = true }) end), math.floor(Keeper.XP.catch[3] * H.require(S.Config.Tempers).XP + 0.5))
	H.eq(gained(function() pick({ spilled = true }) end), 0)
	H.eq(gained(function() bump(p, "eventPoints", 2) end), 2 * Keeper.XP.eventPoint)
	H.eq(gained(function() bump(p, "stolen", 1) end), Keeper.XP.steal) H.eq(gained(function() bump(p, "defended", 1) end), Keeper.XP.defend)
	H.eq(gained(function() bump(p, "rebirths", 1) H.step(1) end) >= Keeper.XP.rebirth + Keeper.XP.zone, true, "the rebirth and the zone it opens")
	d.coins = 1e6
	H.eq(gained(function() ok(H.call(p, "LevelUp", d.slots["1"], 11)) end), 2 * Keeper.XP.evolve, "level 12: two new looks")
	d.upgrades.land = 0
	H.eq(gained(function() ok(H.call(p, "BuyUpgrade", "land")) end), Keeper.XP.land)
	H.eq(gained(function() ok(H.call(p, "UnlockBiome", "forest2")) H.step(1) end), Keeper.XP.zone)
end)

---------------------------------------------------------------- talents
H.test("talents: spent one by one, never more than the level gives, taken back for free, and they work", function()
	boot()
	local p, d = join(1, true)
	err(H.call(p, "SpendTalent", "yield"), "err_no_points") err(H.call(p, "SpendTalent", "nope"), "err_not_found")
	xp(p, "discover", xpFor(6)) H.step(3)
	local income = H.require(Services.CreatureService).income(p, d)
	for i = 1, 4 do H.eq(ok(H.call(p, "SpendTalent", "yield")).points, 5 - i) end
	err(H.call(p, "SpendTalent", "yield"), "err_max")
	H.eq(ok(H.call(p, "SpendTalent", "insight")).points, 0) H.step(1) err(H.call(p, "SpendTalent", "insight"), "err_no_points")
	assert(math.abs(H.require(Services.CreatureService).income(p, d) / income - 1.16) < 1e-6, "yield") H.eq(H.asServer(Xp.talent, p, "yield"), 0.16)
	H.step(Keeper.CHAIN_SECONDS + 1) local before = d.xp xp(p, "discover", 100) H.eq(d.xp - before, 106, "insight")
	H.eq(ok(H.call(p, "ResetTalents")).points, 5) H.eq(d.talents.yield, 0) H.step(2)
	for _ = 1, 4 do ok(H.call(p, "SpendTalent", "thrift")) end
	d.coins = 1000 ok(H.call(p, "LevelUp", d.slots["1"], 1)) H.eq(d.coins, 1000 - math.floor(60 * 0.88), "thrift")
end)
H.test("memories, yield and slumber in the pure rules", function()
	local memories, none = {}, { tree = 0, prism = 0, rebirths = 0, sets = 0, friend = false, event = 1 }
	for i = 1, 5 do memories["lobby" .. i] = true end memories.forest1 = true
	H.eq(Economy.memories(memories), 1) H.eq(Economy.memories({}), 0)
	local list = { { uid = "a", species = "HaloNovice", level = 1, mutation = "none", locked = false, echo = false } }
	local boosted = table.clone(none) boosted.yield, boosted.memories = 0.16, 2
	assert(math.abs(Economy.plotIncome(list, boosted) - Economy.plotIncome(list, none) * 1.1 * 1.16) < 1e-9, "boosts")
	H.eq(Economy.offlineCoins(10, 100, 0.4), 700) H.eq(Economy.offlineCoins(10, 100), 500)
end)

---------------------------------------------------------------- jobs
H.test("jobs: one after the tutorial, paid by itself exactly once, never the same twice, every fifth a big one", function()
	boot()
	local p, d = join(1)
	H.step(5) H.eq(d.task.id, "", "none during the tutorial") err(H.call(p, "SwapTask"), "err_tutorial")
	d.quests.tutorial = #Quests.tutorial + 1 H.step(3)
	assert(Tasks.byId[d.task.id], "the first one")
	local last, bigs, kinds = nil, {}, {}
	for i = 1, 15 do
		local job, def = table.clone(d.task), Tasks.byId[d.task.id]
		assert(job.id ~= last, "twice in a row") last = job.id kinds[job.id] = true
		if job.big then
			table.insert(bigs, i) assert(table.find(def.goals, job.goal / 2), "twice the work")
		else
			assert(table.find(def.goals, job.goal), "goal")
		end
		local gems = d.gems
		local _, wanted = Tasks.reward(job, 0, 0)
		if job.goal > 1 then bump(p, def.stat, job.goal - 1) H.eq(d.task.count, i - 1, "not yet") end
		bump(p, def.stat, 1)
		H.eq(d.task.count, i) H.eq(d.stats.tasks, i) H.eq(d.gems, gems + wanted) H.eq(#sent(p, "Fx", "TaskDone"), i)
	end
	H.eq(table.concat(bigs, " "), "5 10 15") H.eq(#sent(p, "Notify", "toast_task_big"), 3)
	local n = 0 for _ in kinds do n += 1 end assert(n >= 3, "variety")
end)
H.test("jobs: the reward follows income, size, haggle", function()
	boot()
	local coins, gems, points = Tasks.reward({ id = "k_pick", goal = 3, big = false }, 0, 0)
	H.eq(coins, 100) H.eq(gems, 1) H.eq(points, Keeper.XP.task)
	local big, bigGems, bigPoints = Tasks.reward({ id = "k_pick", goal = 6, big = true }, 0, 0)
	H.eq(big, 300) H.eq(bigGems, 3) H.eq(bigPoints, points * 3)
	H.eq((Tasks.reward({ id = "k_pick", goal = 3, big = false }, 100, 0.4)), math.floor(100 * 60 * Tasks.byId.k_pick.minutes * 1.4))
	local p, d = join(1, true)
	d.talents.haggle = 4 give(p, d, "k_pick", 3)
	local before = d.coins
	H.asServer(function() d.stats.picked += 2 Quest.bump(p, "picked", 1) end)
	assert(d.coins >= before + 140, "haggle on the coins of a job")
end)
H.test("jobs: only what can be done now, swapped for free, replaced when the event ends", function()
	boot()
	local p, d = join(1, true)
	for _ = 1, 25 do
		local before = d.task.id
		ok(H.call(p, "SwapTask")) assert(d.task.id ~= before, "swapped")
		assert(d.task.id ~= "k_rare", "the second area is closed") assert(d.task.id ~= "k_event", "no event") 
		assert(d.task.id ~= "k_trial" and d.task.id ~= "k_fragment", "this map has none")
		H.step(1.5) err(H.call(p, "SwapTask"), "err_cooldown")
		H.step(Tasks.SWAP_COOLDOWN)
		if H.require(Services.EventService).current() then break end
	end
	local Events = H.require(Services.EventService)
	while Events.current() do H.step(5) end
	assert(H.asServer(Events.begin, "rain"), "event")
	local seen = false
	for _ = 1, 6 do ok(H.call(p, "SwapTask")) seen = seen or d.task.id == "k_event" if seen then break end H.step(Tasks.SWAP_COOLDOWN) end
	assert(seen, "offered while there is an event")
	while Events.current() do H.step(5) end
	H.step(3) assert(d.task.id ~= "k_event" and Tasks.byId[d.task.id], "changed when it ended")
end)
H.test("jobs: kept with their progress across sessions, the big one too", function()
	boot()
	local p, d = join(1, true)
	give(p, d, "k_pick", 12, true) d.task.count = 7
	bump(p, "picked", 5) local base = d.task.base
	H.removePlayer(p) H.step(1)
	boot({ keepStores = true, jobId = "job-2" })
	local q, e = join(1)
	H.eq(e.task.id, "k_pick") H.eq(e.task.goal, 12) H.eq(e.task.big, true) H.eq(e.task.base, base) H.eq(e.task.count, 7)
	local gems = e.gems bump(q, "picked", 7) H.eq(e.task.count, 8) H.eq(e.gems, gems + 3) assert(not e.task.big, "the next one is a normal one")
end)

---------------------------------------------------------------- gift
H.test("gift: once a day, one of three, and again after midnight", function()
	boot()
	local p, d = join(1)
	err(H.call(p, "ClaimGift", "coins"), "err_tutorial") d.quests.tutorial = #Quests.tutorial + 1
	H.step(86400 - (H.epoch + H.now) % 86400 - 20, 5) -- 20 s before midnight
	err(H.call(p, "ClaimGift", "nope"), "err_not_found") H.step(1.5)
	local gems = d.gems
	H.eq(ok(H.call(p, "ClaimGift", "gems")).gems, 12) H.eq(d.gems, gems + 12) H.step(2)
	err(H.call(p, "ClaimGift", "coins"), "err_claimed") H.eq(d.gems, gems + 12)
	H.step(30)
	H.eq(ok(H.call(p, "ClaimGift", "charm")).finds, 10) H.eq(d.charm, 10) H.step(2) err(H.call(p, "ClaimGift", "charm"), "err_claimed")
	H.removePlayer(p) H.step(1) local q, e = join(1) H.eq(e.charm, 10) err(H.call(q, "ClaimGift", "coins"), "err_claimed")
	H.step(86400, 60) local coins = e.coins H.eq(ok(H.call(q, "ClaimGift", "coins")).coins >= 500, true) assert(e.coins >= coins + 500, "coins")
end)

---------------------------------------------------------------- the beginning
H.test("a new player reaches the end of the tutorial, each step paid by itself, with Dash inside the first five", function()
	boot()
	local p, d = join(1)
	local Islands = H.require(Services.IslandService)
	local function stand(at) H.moveTo(p, at + V3.new(0, 3, 0)) H.step(0.3) end
	local function step(id) H.eq((Quests.tutorial[d.quests.tutorial] or { id = "end" }).id, id) end
	step("t_pick") err(H.call(p, "UsePower", "dash"), "err_power_level")
	stand(V3.new(0, 0, 30))
	ok(H.call(p, "PickUp", H.asServer(DropService.add, "lobby", V3.new(0, 0, 30), { species = "Cinderhusk", mutation = "none", life = 600 }))) step("t_place")
	local pad = Islands.slot(p, 2).Position -- walking pace, so that nothing is dropped
	local at = p.Character.HumanoidRootPart.Position
	while (at - pad).Magnitude > 6 do at += (pad - at).Unit * math.min(10, (pad - at).Magnitude) H.moveTo(p, at) H.step(0.5) end
	ok(H.call(p, "PlaceCarried", 2)) step("t_collect")
	stand(Islands.position(p, "CollectPad")) H.step(3) ok(H.call(p, "Collect")) step("t_level")
	assert(d.coins >= 60, "the first steps pay for the first level: " .. d.coins)
	ok(H.call(p, "LevelUp", d.slots["1"], 1)) step("t_dash")
	assert(p:GetAttribute("Level") >= 2, "level 2 comes with the first catch")
	ok(H.call(p, "UsePower", "dash")) step("t_chest")
	local wild = H.require(S.Config.Tempers).CHANCE
	for i in wild do wild[i] = 0 end -- the worst luck: nothing with a temper appears by itself
	for id, drop in DropService.all() do if drop.temper ~= "" then H.asServer(DropService.remove, id) end end
	bump(p, "chests", 1) step("t_tame") H.step(5)
	local wins = 0 for _, drop in DropService.all() do if drop.temper ~= "" then wins += 1 H.eq(drop.area, "forest") end end
	H.eq(wins, 1, "there is always one to win in the first area, and no more than one")
	bump(p, "tamed", 1) step("t_land") H.eq(d.task.id, "")
	d.coins = math.max(d.coins, 250)
	ok(H.call(p, "BuyUpgrade", "land")) step("end") H.eq(#sent(p, "Fx", "QuestDone"), #Quests.tutorial)
	H.step(1) assert(Tasks.byId[d.task.id], "and the jobs begin")
end)
H.test("steps done in another order count: nobody gets stuck", function()
	boot()
	local p, d = join(1)
	for _, q in { "expanded", "tamed", "chests", "powers", "leveled", "collected", "placed" } do bump(p, q, 1) H.eq(d.quests.tutorial, 1) end
	bump(p, "picked", 1) H.eq(d.quests.tutorial, #Quests.tutorial + 1)
end)

---------------------------------------------------------------- saves from before
-- What version 1 stored for somebody who had played for days. `tutorial`: 1..6, 7 = finished.
local function oldSave(tutorial, version)
	local day = (H.epoch + H.now) // 86400
	return {
		version = version, coins = 1234567.5, gems = 321, pot = 4200.25, lastSeen = H.epoch + H.now - 30,
		creatures = {
			["5d1c7a0e-aaaa"] = { uid = "5d1c7a0e-aaaa", species = "Rootshade", level = 12, mutation = "none", locked = false, echo = false },
			["8b2f4c11-bbbb"] = { uid = "8b2f4c11-bbbb", species = "VoidAngel", level = 25, mutation = "golden", locked = true, echo = false },
			["c0ffee00-cccc"] = { uid = "c0ffee00-cccc", species = "AbyssWalker", level = 3, mutation = "dark", locked = false, echo = true },
		},
		slots = { ["1"] = "5d1c7a0e-aaaa", ["11"] = "8b2f4c11-bbbb" }, away = {},
		upgrades = { land = 2, hands = 1, den = 3, tree = 17, purse = 2, collector = 1, prism = 0, shield = 2, alarm = 1, fence = 0 },
		biomes = { forest = true, forest2 = true, forest3 = true, desert = true, arena = true }, runes = { forest = true },
		codex = { ["Rootshade:none"] = true, ["VoidAngel:none"] = true, ["VoidAngel:golden"] = true },
		stats = { picked = 412, placed = 260, collected = 95, leveled = 377, expanded = 2, rares = 88, discovered = 21, stealAttempts = 6, stolen = 4, snatched = 2, defended = 1, kudosGiven = 9, kudosReceived = 3, eventPoints = 140, runes = 1, rebirths = 0, lifetimeCoins = 9.5e6, playtime = 36000, trades = 1 },
		quests = {
			tutorial = tutorial, tutorialBase = 0,
			daily = { day = day, list = { { id = "d_pick", base = 400, claimed = false }, { id = "d_level", base = 370, claimed = true }, { id = "d_kudos", base = 9, claimed = false } } },
			weekly = { week = (day + 3) // 7, list = { { id = "w_pick", base = 250, claimed = false }, { id = "w_discover", base = 20, claimed = false } } },
		},
		achievements = { a_pick = 2, a_level = 2, a_codex = 1 },
		cosmetics = { owned = { trail_leaf = true, decor_lantern = true }, trail = "trail_leaf", decor = { ["2"] = "decor_lantern" } },
		settings = { music = "4", sfx = "8", shake = "off", trades = "on", lang = "es" }, shield = { ["until"] = 0, ready = 0 },
		kudosLog = { day = day, to = { ["77"] = true } }, purchases = { "r1", "r2" }, pending = {},
	}
end
local function load(id, data)
	H.game:GetService("DataStoreService"):GetDataStore(STORE):SetAsync("p_" .. id, { data = data })
	return join(id)
end
local function same(a, b, path) -- everything in a is in b
	if type(a) ~= "table" then return H.eq(b, a, path) end
	for k, v in a do same(v, assert(type(b) == "table" and b, path)[k], path .. "." .. tostring(k)) end
end
H.test("a save from before this update loads whole and starts at level 1 with a job", function()
	for id, version in { 1, "none", "weird" } do
		boot()
		local old = oldSave(7, if version == "none" then nil else version)
		local want = oldSave(7)
		local p, d = load(id, old)
		for _, key in { "creatures", "slots", "upgrades", "biomes", "runes", "codex", "achievements", "cosmetics", "settings", "purchases", "kudosLog" } do same(want[key], d[key], key) end
		for stat, n in want.stats do if stat ~= "playtime" then H.eq(d.stats[stat], n, stat) end end
		assert(d.gems == 321 and d.coins >= 1234567 and d.stats.playtime >= 36000, "money and time")
		H.eq(d.version, 2) H.eq(d.quests.tutorial, #Quests.tutorial + 1, "finished stays finished")
		H.eq(#d.quests.daily.list, 3) H.eq(#d.quests.weekly.list, 2)
		H.eq(d.xp, 0) H.eq(p:GetAttribute("Level"), 1) H.step(3) assert(Tasks.byId[d.task.id], "a job")
		bump(p, "picked", 3) ok(H.call(p, "ClaimQuest", "d_pick")) -- 412 + 3 - 400: a quest that is no longer handed out still pays
		H.removePlayer(p) H.step(1) H.eq(H.stores[STORE]["p_" .. id].data.version, 2)
		local _, again = join(id) H.eq(again.quests.tutorial, #Quests.tutorial + 1) same(want.creatures, again.creatures, "second load")
	end
end)
H.test("a save in the middle of the old tutorial goes on at the nearest step", function()
	boot()
	local Schema = H.require(H.game:GetService("ServerScriptService").Server.ProfileSchema)
	for step, id in { "t_pick", "t_place", "t_collect", "t_level", "t_dash", "t_land" } do
		H.eq(Quests.tutorial[Schema.sanitize(oldSave(step)).quests.tutorial].id, id)
		H.eq(Schema.sanitize(Schema.sanitize(oldSave(step))).quests.tutorial, Schema.sanitize(oldSave(step)).quests.tutorial, "moved only once")
	end
	local now = Schema.sanitize({ version = 2, quests = { tutorial = 7 } })
	H.eq(now.quests.tutorial, 7, "a step 7 of today is not the end")
	for _, junk in { 0 / 0, -4, "x", {}, 99 } do assert(Schema.sanitize({ version = junk, quests = { tutorial = junk } }).quests.tutorial <= #Quests.tutorial + 1) end
	local cheat = Schema.sanitize({ version = 2, xp = xpFor(3), talents = { yield = 4, insight = 4 }, task = { id = "zz", goal = 0 / 0 } })
	local spent = 0 for _, n in cheat.talents do spent += n end H.eq(spent, 2, "never more points than the level gives") H.eq(cheat.task.id, "")
end)

---------------------------------------------------------------- texts
H.test("ranks, talents, branches, jobs and gifts have a text in both languages", function()
	local Locale = H.require(S.Locale)
	local keys = {}
	for i = 1, #Keeper.RANKS do table.insert(keys, "rank_" .. i) end
	for _, t in Keeper.talents do table.insert(keys, "talent_" .. t.id) table.insert(keys, "talent_desc_" .. t.id) end
	for _, b in Keeper.BRANCHES do table.insert(keys, "branch_" .. b) end
	for _, t in Tasks.list do table.insert(keys, "quest_" .. t.id) end
	for _, g in Tasks.GIFTS do table.insert(keys, "gift_" .. g.id) table.insert(keys, "gift_desc_" .. g.id) end
	for _, lang in { "es", "en" } do
		Locale.setLanguage(lang)
		for _, key in keys do assert(Locale.t(key) ~= key, key .. " " .. lang) end
		for _, t in Keeper.talents do assert(string.find(Locale.t("talent_desc_" .. t.id, { n = 12 }), "12%%"), t.id) end
		assert(string.find(Locale.t("gift_desc_coins"), tostring(Tasks.GIFTS[1].minutes)) and string.find(Locale.t("gift_desc_gems"), tostring(Tasks.GIFTS[2].gems)) and string.find(Locale.t("gift_desc_charm"), tostring(Tasks.GIFTS[3].finds)), "the gifts say what they give")
	end
end)
H.finish()
