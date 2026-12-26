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
local Upgrades, Species, Balance = H.require(S.Config.Upgrades), H.require(S.Config.Species), H.require(S.Config.Balance)
local Economy = H.require(S.Logic.Economy)
local Profiles, Schema, Replicator = K.server("Profiles"), K.server("ProfileSchema"), K.server("Replicator")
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
		d.stats.playtime, d.coins, d.stats.lifetimeCoins, d.biomes.desert, d.biomes.frost, d.biomes.forest2, d.biomes.forest3 = 5000, 2e6, 2e6, true, true, true, true
		d.upgrades.land, d.upgrades.hands = 2, 2
	end
	if saved[i] then
		assert(d.coins >= saved[i].coins - 1, "coins lost by leaving")
		for uid in saved[i].creatures do assert(d.creatures[uid], "object lost by leaving") end
	end
	ledger[i .. "coins"], ledger[i .. "gems"] = d.coins, d.gems
	players[i] = p
end
local running = {} -- thieves on their way home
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

local function openSlots(d)
	local out = {}
	for i = 1, Economy.SLOTS do if Economy.slotOpen(i, d.upgrades.land, d.stats.rebirths) then table.insert(out, i) end end
	return out
end
-- walks in steps a character can make: a jump would empty the hands
local function carryTo(p, to)
	while (K.at(p) - to).Magnitude > 2 do
		local d = to - K.at(p)
		H.moveTo(p, K.at(p) + d.Unit * math.min(d.Magnitude, 50))
		H.step(0.5, 0.25)
	end
end
local acts = {
	pick = function(p, d) -- fill the hands and take it home
		if running[p] then return end
		local n = 0
		for _, node in H.game.ReplicatedStorage.Drops:GetChildren() do
			local area = node:GetAttribute("Area")
			if (area == "lobby" or d.biomes[area]) and rng:NextNumber() < 0.15 then
				H.moveTo(p, node:GetAttribute("Position") + V3.new(2, 3, 0))
				if call(p, "PickUp", node.Name).ok then break end
				n += 1
				if n > 2 then return end
			end
		end
		if p:GetAttribute("Carrying") == "" or (K.at(p) - island(p).Gate.Position).Magnitude > 500 then return end
		local thief = other(p)
		if rng:NextNumber() < 0.3 and not running[thief] then -- someone waits for them on the way
			H.moveTo(thief, K.at(p) + V3.new(3, 0, 0))
			if call(thief, "SnatchBegin", p).ok then
				H.step(Balance.SNATCH_SECONDS, 0.25)
				call(thief, "Snatch", p)
			end
		end
		if p:GetAttribute("Carrying") == "" then return end
		local at = pick(openSlots(d))
		carryTo(p, island(p).Slots["Slot" .. at].Position + V3.new(0, 3, 3))
		if rng:NextNumber() < 0.6 then call(p, "PlaceCarried", at) else call(p, "StoreCarried") end
	end,
	collect = function(p) go(p, island(p).CollectPad) call(p, "Collect") end,
	level = function(p, d)
		local uid = pick(keys(d.creatures))
		if uid then call(p, "LevelUp", uid, pick({ 1, 5, 25 })) end
	end,
	store = function(p, d)
		local s, uid = pick(keys(d.slots)), nil
		if s and rng:NextNumber() < 0.4 then call(p, "Store", tonumber(s)) return end
		for id in d.creatures do if not Profiles.slotOf(d, id) then uid = id break end end
		if not uid then return end
		if Profiles.denCount(d) > 6 then call(p, "Sell", uid) else call(p, "Place", uid, pick(openSlots(d))) end
	end,
	rebirth = function(p, d)
		if d.stats.rebirths < 2 and p.UserId == 8 then -- one veteran earns enough for it
			Profiles.earn(p, Economy.rebirthCost(d.stats.rebirths), "test")
			call(p, "Rebirth")
		end
	end,
	upgrade = function(p) call(p, "BuyUpgrade", pick(Upgrades.list).id) end,
	quests = function(p, d)
		for _, group in { "daily", "weekly" } do call(p, "ClaimQuest", pick(d.quests[group].list).id) end
		call(p, "ClaimAchievement", pick({ "a_pick", "a_level", "a_codex", "a_steal", "a_event" }))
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
local weights = { pick = 14, level = 9, collect = 6, store = 5, rebirth = 1, upgrade = 4, quests = 2, travel = 3, shield = 1, social = 1, boards = 1, event = 14, steal = 5, trade = 3 }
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
		for uid, c in d.creatures do
			assert(not owners[uid], "the same object twice") owners[uid] = true
			assert(Species.byId[c.species] and c.level >= 1 and c.level <= Balance.LEVEL_MAX)
		end
		for _, uid in d.slots do assert(d.creatures[uid], "a pedestal without its object") end
		for s = 1, Economy.SLOTS do H.eq(island(p).Slots["Slot" .. s]:GetAttribute("Uid"), d.slots[tostring(s)] or "", "pedestal attribute") end
	end
	K.clean()
end
local stores = function() local n = 0 for name, s in H.stores do for _ in s do n += 1 end end return n end

for i = 1, 8 do join(i) end
local history = {}
local realStart = os.clock()
H.test("60 minutes with 8 players: no error, every coin accounted for, no object lost or copied", function()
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
	-- plots gain land, pedestals, trees and decor as their owners buy them
	assert(b.instances - a.instances < 1500, "instances")
	assert(b.connections - a.connections < 20, "connections")
	assert(b.kb < a.kb * 1.5, "memory")
end)
H.test("every action was really used", function()
	local text = {}
	for _, action in keys(tried) do table.insert(text, `{action} {done[action] or 0}/{tried[action]}`) end
	print("       done/tried: " .. table.concat(text, ", "))
	for _, action in { "PickUp", "PlaceCarried", "StoreCarried", "Snatch", "Collect", "LevelUp", "Place", "Store", "Sell", "Rebirth", "BuyUpgrade", "Travel", "RaiseShield", "EventAction", "StealFinish", "TradeRespond", "TradeReady" } do assert((done[action] or 0) > 0, action .. " never worked") end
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
		assert(d.stats.lifetimeCoins < 1e10, "coins explode")
	end
end)
print(`  {math.round(os.clock() - realStart)} s of real time`)
H.finish()
