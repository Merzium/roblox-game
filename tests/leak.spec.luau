-- Rounds of steal, level up to the last look, open and close panels, and respawn, with one real client and 8 full islands.
local K = require("./e2e_kit")
local H = K.H
local V3 = H.roblox.Vector3
K.boot()
local FAR = V3.new(1100, 6, 60) -- the desert, no island in sight
local players = { K.join(1, "Ana") }
for i = 2, 8 do players[i] = K.join(i, "P" .. i, { bare = true }) end
local A = players[1]
for _, p in players do K.fill(p, 25) end
H.step(5, 0.2)
local function island(p) return H.env.workspace.Islands["Island" .. p:GetAttribute("Island")] end

H.test("21 rounds of steal, last look, open and close, and respawn leave nothing behind", function()
	local turn = 1 -- seven thieves take turns, so that nobody waits for the 7 minutes of cooldown per victim
	local UI = K.mod(A, "UI")
	local function round()
		turn = turn % 7 + 1
		local thief = players[turn + 1]
		for _, p in { A, thief } do
			H.spawnCharacter(p) H.step(1.2, 0.2)
			local d = K.profile(p)
			d.shield["until"] = 0
		end
		local c = K.profile(A).creatures.c1_1
		c.level = 24
		K.profile(A).coins = 1e12
		H.asServer(function()
			K.server("Services/CreatureService").changed(A, K.profile(A), 1)
			K.server("Replicator").touch(A, "coins")
		end)
		K.put(A, island(A).Slots.Slot1.Position + V3.new(0, 3, 5)) H.step(1, 0.2)
		local up = H.call(A, "LevelUp", "c1_1", 1)
		assert(up.ok, up.err)
		H.eq(up.data.level, 25)
		H.step(3, 0.2)
		K.shut(A)
		for _, id in { "nest", "bag", "map", "codex" } do K.client(A, UI.open, id, { slot = 1 }) H.step(0.3, 0.2) K.shut(A) end
		K.put(A, FAR)
		K.put(thief, island(A).Slots.Slot2.Position + V3.new(0, 3, 4)) H.step(0.5, 0.2)
		local begun = H.call(thief, "StealBegin", A, 2)
		assert(begun.ok, begun.err)
		H.step(begun.data.seconds + 0.05, 0.2)
		assert(H.call(thief, "StealFinish").ok)
		H.step(1, 0.2)
		assert(H.call(thief, "StealCancel").ok)
		H.now += 55 -- the thief's cooldown, skipped in one jump
		H.step(8, 0.2)
		K.shut(A)
		for p in H.remoteLog do H.remoteLog[p] = {} end
		table.clear(H.logs) table.clear(H.analytics)
	end
	-- A running event has its own models and banner, so counts are taken between events. Particle hosts are a pool:
	-- they stay, up to the cap of simultaneous bursts per layer, and are held to that instead.
	-- The hidden banner keeps the icon of the last event: the giant is always the last one here.
	local function calm()
		while not H.asServer(function() return K.server("Services/EventService").begin("boss") end) do H.step(5, 0.5) end
		H.step(1)
		while K.mod(A, "Store").get("event") do H.step(5, 0.5) end
		H.step(12, 0.5)
		K.shut(A)
		local pool = #K.client(A, K.mod(A, "Fx/Emit").root):GetDescendants()
		local instances, connections = K.census()
		local hud = K.clients[A].gui.Root
		for _, folder in { H.env.workspace.Objects, H.game.ReplicatedStorage.Drops, hud.Toasts, hud.Alerts } do -- which objects lie near and which toast is up is luck
			instances -= #folder:GetDescendants()
		end
		return { instances = instances - pool, connections = connections, pool = pool }
	end
	local at = {}
	for i = 1, 21 do -- samples 7 rounds apart: the same thief was the last one each time
		round()
		if i % 7 == 0 then table.insert(at, calm()) end
	end
	for i, c in at do print(`       round {i * 7}: {c.instances} instances, {c.connections} connections, {c.pool} pooled particle hosts`) end
	for i = 2, 3 do
		assert(math.abs(at[i].instances - at[i - 1].instances) <= 5, "instances grow: one per round is a leak")
		assert(math.abs(at[i].connections - at[i - 1].connections) <= 5, "connections grow")
		assert(at[i].pool < 800, "the particle pool has no ceiling") -- levels off around 650-690 (seen over 35 rounds)
	end
end)
H.test("no script error or warning", K.clean)
H.finish()
