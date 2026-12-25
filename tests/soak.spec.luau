-- 8 simulated players do random valid things for 60 virtual minutes on the real server and map. Server only:
-- they use the remotes and are placed next to what they use; thieves really run home. perf.spec covers the client.
local K = require("./e2e_kit")
local H = K.H
local V3 = H.roblox.Vector3
local SEED = tonumber(require("@lune/process").args[1]) or math.random(1, 1e6)
local rng = Random and Random.new(SEED) or H.env.Random.new(SEED)
print("  seed " .. SEED)
K.boot()
local ws, S = H.env.workspace, H.game.ReplicatedStorage.Shared
local Upgrades, Species, Items = H.require(S.Config.Upgrades), H.require(S.Config.Species), H.require(S.Config.Items)
local Profiles, Schema, Replicator = K.server("Profiles"), K.server("ProfileSchema"), K.server("Replicator")
local nodes = H.game:GetService("CollectionService"):GetTagged("ResourceNode")
local players, saved, ledger, sources, tried, done, refused = {}, {}, {}, {}, {}, {}, {}

-- every coin and gem must come from earn and leave through spend
for name, sign in { earn = 1, spend = -1 } do
	local real = Profiles[name]
	Profiles[name] = function(player, amount, source, currency)
		local ok = real(player, amount, source, currency)
		if ok then
			local key, n = `{player.UserId}{currency or "coins"}`, if sign < 0 then -math.floor(amount) else amount
			ledger[key] = (ledger[key] or 0) + n
			local kind = string.match(source, "^%l+")
			if not currency or currency == "coins" then sources[kind] = (sources[kind] or 0) + n end
		end
		return ok
	end
end

local function join(i)
	local p = K.join(i, "Soak" .. i, { bare = true })
	local d = assert(K.profile(p), "no profile")
	if not saved[i] and i > 4 then -- four beginners and four veterans
		d.stats.playtime, d.coins, d.stats.lifetimeCoins, d.biomes.desert, d.biomes.frost, d.biomes.forest2, d.biomes.forest3 = 5000, 2e5, 2e5, true, true, true, true
		d.upgrades.slots, d.upgrades.backpack = 5, 4
	end
	if saved[i] then
		assert(d.coins >= saved[i].coins - 1, "coins lost by leaving")
		for uid in saved[i].creatures do assert(d.creatures[uid], "Wildling lost by leaving") end
	end
	ledger[i .. "coins"], ledger[i .. "gems"] = d.coins, d.gems
	players[i] = p
end
local function pick(list) return list[rng:NextInteger(1, #list)] end
local function keys(t) local out = {} for k in t do table.insert(out, k) end table.sort(out) return out end
local function other(p) local list = {} for _, o in players do if o ~= p then table.insert(list, o) end end return pick(list) end
local function island(p) return ws.Islands["Island" .. p:GetAttribute("Island")] end
local function go(p, part) H.moveTo(p, part.Position + V3.new(0, 3, 3)) end
local function call(p, action, ...)
	local reply = H.call(p, action, ...)
	tried[action] = (tried[action] or 0) + 1
	if reply.ok then done[action] = (done[action] or 0) + 1
	else
		assert(reply.err ~= "err_internal" and reply.err ~= "err_bad_request", action .. ": " .. tostring(reply.err))
		refused[`{action} {reply.err}`] = (refused[`{action} {reply.err}`] or 0) + 1
	end
	return reply
end
local running = {} -- thieves on their way home

local acts = {
	gather = function(p, d)
		local open = {}
		for _, n in nodes do if d.biomes[n:GetAttribute("Biome") or "forest"] ~= nil or n:IsDescendantOf(ws.Map.Forest) then table.insert(open, n) end end
		for _ = 1, 4 do
			local n = pick(open)
			H.moveTo(p, (if n:IsA("Model") then n:GetPivot() else n.CFrame).Position + V3.new(2, 3, 0))
			call(p, "Gather", n:GetAttribute("NodeId"))
		end
	end,
	feed = function(p, d)
		local slot, food = pick(keys(d.slots)), {}
		for id in d.items do if Items.byId[id].kind == "food" then table.insert(food, id) end end
		table.sort(food)
		if slot and food[1] then go(p, island(p).Slots["Slot" .. slot]) call(p, "Feed", tonumber(slot), pick(food), pick({ 1, 5, 25 })) end
	end,
	collect = function(p) go(p, island(p).CollectPad) call(p, "Collect") end,
	plant = function(p, d)
		for id, egg in Replicator.value(p, "eggs") do
			if d.biomes[egg.area] and rng:NextNumber() < 0.5 then H.moveTo(p, egg.position) call(p, "PickEgg", id) break end
		end
		if Profiles.seedCount(d) > 5 then call(p, "SellEgg", (next(d.seeds))) end
		go(p, island(p).Slots.Slot1)
		local uid = next(d.seeds)
		for s = 1, 4 + d.upgrades.slots do
			if uid and not d.slots[tostring(s)] then call(p, "Plant", uid, s) break end
		end
	end,
	evolve = function(p, d)
		for s, uid in table.clone(d.slots) do if d.creatures[uid].stage == 3 then go(p, island(p).Slots["Slot" .. s]) call(p, "Evolve", tonumber(s)) break end end
	end,
	den = function(p, d)
		local s, uid = pick(keys(d.slots)), nil
		if s and rng:NextNumber() < 0.5 then call(p, "Store", tonumber(s)) return end
		for id in d.creatures do if not Profiles.slotOf(d, id) then uid = id break end end
		if not uid then return end
		if Profiles.denCount(d) > 6 then call(p, "Release", uid) return end
		for i = 1, 4 + d.upgrades.slots do if not d.slots[tostring(i)] then call(p, "Place", uid, i) break end end
	end,
	upgrade = function(p) call(p, "BuyUpgrade", pick(Upgrades.list).id) end,
	sell = function(p, d) local id = pick(keys(d.items)) if id then call(p, "SellItem", id, math.max(1, d.items[id] // 2)) end end,
	quests = function(p, d)
		for _, group in { "daily", "weekly" } do call(p, "ClaimQuest", pick(d.quests[group].list).id) end
		call(p, "ClaimAchievement", pick({ "a_gather", "a_grow", "a_evolve", "a_steal", "a_event" }))
	end,
	travel = function(p, d) call(p, "Travel", pick({ "home", "lobby", "forest", pick(keys(d.biomes)) or "arena" })) end,
	shield = function(p) call(p, "RaiseShield") end,
	social = function(p) local o = other(p) call(p, "Visit", o) call(p, "GiveKudos", o) call(p, "SetSetting", "music", pick({ "0", "5", "10" })) end,
	boards = function(p) call(p, "GetBoards") end,
	event = function(p)
		local log, state = H.remoteLog[p], nil
		for i = #log, 1, -1 do if log[i].name == "Event" then state = log[i].args[1] break end end
		if not state or state.phase ~= "active" then return end
		local id = pick(keys(state.targets))
		if id then
			H.moveTo(p, state.targets[id].position + V3.new(0, 3, 4))
			call(p, "EventAction", id)
		end
	end,
	steal = function(p, d)
		local o = other(p)
		if running[p] or running[o] or d.stats.playtime < 900 then return end
		local s = pick(keys(K.profile(o).slots))
		if not s then return end
		go(p, island(o).Slots["Slot" .. s])
		local begun = call(p, "StealBegin", o, tonumber(s))
		if begun.ok then running[p] = { at = H.now + begun.data.seconds, victim = o } end
	end,
	trade = function(p, d)
		local o = other(p)
		if running[p] or running[o] or d.stats.playtime < 1800 or K.profile(o).stats.playtime < 1800 then return end
		if not call(p, "TradeRequest", o).ok or not call(o, "TradeRespond", p, true).ok then return end
		for _, side in { p, o } do
			local profile = K.profile(side)
			for uid in profile.creatures do
				if not Profiles.slotOf(profile, uid) and not profile.away[uid] then call(side, "TradeOffer", uid, true) break end
			end
		end
		H.step(1)
		for _, side in { p, o } do call(side, "TradeReady", true) end
		if rng:NextNumber() < 0.3 then call(o, "TradeCancel") end
	end,
}
local weights = { gather = 9, feed = 9, collect = 6, plant = 5, evolve = 4, den = 3, upgrade = 4, sell = 2, quests = 2, travel = 3, shield = 1, social = 1, boards = 1, event = 14, steal = 5, trade = 3 }
local bag = {}
for name, n in weights do for _ = 1, n do table.insert(bag, name) end end
table.sort(bag)

local function runHome()
	for p, r in table.clone(running) do
		if not p.Parent then running[p] = nil
		elseif not r.home then
			if H.now >= r.at then
				if call(p, "StealFinish").ok then r.home = true else running[p] = nil end
			end
		elseif p:GetAttribute("Carrying") == "" then running[p] = nil
		elseif r.victim.Parent and rng:NextNumber() < 0.01 then
			H.moveTo(r.victim, K.at(p) + V3.new(4, 0, 0))
			call(r.victim, "TagThief", p)
		else
			local gate, at = island(p).Gate.Position, K.at(p)
			local d = gate - at
			H.moveTo(p, at + d.Unit * math.min(d.Magnitude, p.Character.Humanoid.WalkSpeed * 0.5))
		end
	end
end

local function check()
	local owners = {}
	for i, p in players do
		local d = K.profile(p)
		for _, currency in { "coins", "gems" } do
			local n = d[currency]
			assert(n == n and n >= 0 and n < 1e12, currency .. " " .. tostring(n))
			assert(math.abs(n - ledger[i .. currency]) < 0.01, `{currency} of {i}: {n} but the ledger says {ledger[i .. currency]}`)
		end
		for id, n in d.items do assert(n > 0 and n % 1 == 0, id .. " " .. n) end
		for uid, c in d.creatures do
			assert(not owners[uid], "the same Wildling twice") owners[uid] = true
			assert(Species.byId[c.species] and c.stage >= 1 and c.stage <= 4)
		end
		for _, uid in d.slots do assert(d.creatures[uid], "a nest without its Wildling") end
		for s = 1, 12 do H.eq(island(p).Slots["Slot" .. s]:GetAttribute("Uid"), d.slots[tostring(s)] or "", "nest attribute") end
		assert(Profiles.seedCount(d) <= Profiles.SEED_CAP)
	end
	K.clean()
end
local stores = function() local n = 0 for name, s in H.stores do for _ in s do n += 1 end end return n end

for i = 1, 8 do join(i) end
local history = {}
local realStart = os.clock()
H.test("60 minutes with 8 players: no error, every coin accounted for, no Wildling lost or copied", function()
	for minute = 1, 60 do
		for _ = 1, 120 do
			for i = 1, 8 do
				local p = players[i]
				if not (running[p] and running[p].home) and rng:NextNumber() < 0.22 then
					local ok, err = pcall(acts[pick(bag)], p, K.profile(p))
					if not ok then error(err, 0) end
				end
			end
			runHome()
			H.step(0.5, 0.25)
		end
		check()
		if minute % 6 == 0 then -- someone leaves and comes back
			local i = rng:NextInteger(1, 8)
			local d = K.profile(players[i])
			H.removePlayer(players[i])
			saved[i] = { coins = d.coins, creatures = table.clone(d.creatures) }
			H.step(5, 0.25)
			join(i)
		end
		for p in H.remoteLog do H.remoteLog[p] = if p.Parent then { table.unpack(H.remoteLog[p], math.max(1, #H.remoteLog[p] - 60)) } else nil end
		table.clear(H.logs) table.clear(H.analytics)
		-- players without client scripts never listen, so the test engine would keep every message for them
		for _, name in { "State", "Notify", "Fx", "Trade", "Event" } do H.signal(H.game.ReplicatedStorage.Remotes[name], "OnClientEvent").queued = nil end
		if minute % 20 == 0 then
			local instances, connections = K.census()
			local low = math.huge
			for _ = 1, 4 do low = math.min(low, (select(2, K.alive()))) end
			table.insert(history, { instances = instances, connections = connections, kb = low, stores = stores() })
			print(`       minute {minute}: {instances} instances, {connections} connections, {low // 1024} MB, {stores()} saved keys`)
		end
	end
end)
H.test("nothing grows between minute 20 and 60", function()
	local a, b = history[1], history[#history]
	H.eq(#history, 3)
	-- islands gain nests, trees and decor as their owners buy them
	assert(b.instances - a.instances < 1500, "instances")
	assert(b.connections - a.connections < 20, "connections")
	assert(b.kb < a.kb * 1.5, "memory")
end)
H.test("every action was really used", function()
	local text = {}
	for _, action in keys(tried) do table.insert(text, `{action} {done[action] or 0}/{tried[action]}`) end
	print("       done/tried: " .. table.concat(text, ", "))
	for _, action in { "Gather", "Feed", "Collect", "PickEgg", "Plant", "Evolve", "Store", "BuyUpgrade", "SellItem", "Travel", "RaiseShield", "EventAction", "StealFinish", "TradeRespond", "TradeReady" } do assert((done[action] or 0) > 0, action .. " never worked") end
	local stolen, traded = 0, 0
	for _, p in players do stolen += K.profile(p).stats.stolen traded += K.profile(p).stats.trades or 0 end
	print(`       delivered thefts {stolen}, trades {traded // 2}`)
	assert(stolen > 0 and traded > 0, "no theft or no trade was completed")
end)
H.test("the economy stays sane", function()
	local list, text = {}, {}
	for kind, n in sources do table.insert(list, { kind, n }) end
	table.sort(list, function(a, b) return math.abs(a[2]) > math.abs(b[2]) end)
	for _, s in list do table.insert(text, `{s[1]} {math.round(s[2])}`) end
	print("       coins by source: " .. table.concat(text, ", "))
	for i, p in players do
		local d = K.profile(p)
		print(`       {if i > 4 then "veteran" else "beginner"} {i}: {math.floor(d.coins)} coins, {math.floor(d.stats.lifetimeCoins)} earned in total, {d.gems} gems, World Tree {d.upgrades.tree}`)
		assert(d.stats.lifetimeCoins < 1e8, "coins explode")
	end
end)
print(`  {math.round(os.clock() - realStart)} s of real time`)
H.finish()
