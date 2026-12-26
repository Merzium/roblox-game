-- Numbers behind docs/QA.md: instances in streaming range, traffic, CPU of the loops and per-frame work.
-- CPU is measured in the test engine (interpreted, mocked CFrame): good for comparing, not for milliseconds on a phone.
local K = require("./e2e_kit")
local H = K.H
local V3 = H.roblox.Vector3
K.boot()
local ws = H.env.workspace
local World = H.require(H.game.ReplicatedStorage.Shared.Config.World)
local Species = H.require(H.game.ReplicatedStorage.Shared.Config.Species)
local RunService = H.game:GetService("RunService")
local FAR = V3.new(1100, 6, 60) -- the desert, no island in sight

local players = { K.join(1, "Ana") }
for i = 2, 8 do players[i] = K.join(i, "P" .. i, { bare = true }) end
local A = players[1]
for _, p in players do K.fill(p, 25) end
H.step(10)
local function island(p) return ws.Islands["Island" .. p:GetAttribute("Island")] end

---------------------------------------------------------------- what a phone holds
H.test("instances, shadow casters and lights in streaming range", function()
	-- CastShadow is not kept by the harness: count it on the real file, keyed by position and size
	local zones, template = {}, K.place():GetService("ServerStorage").Assets
	local function add(root, zone, move)
		local all = root:GetDescendants()
		table.insert(all, root)
		for _, d in all do
			if d:IsA("BasePart") then
				local n, lights = 1, 0
				for _, k in d:GetDescendants() do n += 1 if k:IsA("Light") then lights += 1 end end
				table.insert(zones, { zone = zone, at = (if move then move * d.CFrame else d.CFrame).Position, cast = d.CastShadow and d.Transparency < 1, n = n, lights = lights })
			end
		end
	end
	for _, z in K.place():GetService("Workspace").Map:GetChildren() do add(z, z.Name) end
	for i = 1, 8 do
		add(template.IslandTemplate, "Islands", World.islandCFrame(i))
		add(template.WorldTree5, "Islands", World.islandCFrame(i))
	end
	local creatures = K.place():GetService("ReplicatedStorage").Assets.Creatures
	for i, p in players do
		for s = 1, K.FULL do
			local at = island(p).Slots["Slot" .. s].Position
			local model = creatures[Species.list[(p.UserId * 5 + s) % #Species.list + 1].id]
			for _, part in model:GetChildren() do
				if part:IsA("BasePart") then table.insert(zones, { zone = "Objects", at = at, cast = part.CastShadow, n = 1, lights = 0, creature = true }) end
			end
		end
	end
	local spots = { island = World.islandCFrame(1).Position, lobby = World.LOBBY_SPAWN }
	for id, b in World.Biomes do spots[id] = b.center end
	for name, eye in spots do
		local total, cast, lights, near, by = 0, 0, 0, 0, {}
		for _, z in zones do
			local d = (z.at - eye).Magnitude
			if d <= (if z.creature then 260 else 384) then
				total += z.n lights += z.lights
				if z.cast then cast += 1 end
				if d <= 128 then near += 1 end
				by[z.zone] = (by[z.zone] or 0) + z.n
			end
		end
		local text = {}
		for zone, n in by do table.insert(text, `{zone} {n}`) end
		table.sort(text)
		print(`       {name}: {total} parts and children in 384 studs ({near} parts in 128), {cast} shadow casters, {lights} lights: {table.concat(text, ", ")}`)
	end
end)

local function gui() local n, c = 0, {} for _, d in K.clients[A].gui:GetDescendants() do n += 1 c[H.raw[d].class] = (c[H.raw[d].class] or 0) + 1 end return n, c end
H.test("interface: only the open panel exists", function()
	K.shut(A)
	local base, classes = gui()
	print(`       closed: {base} instances ({classes.TextLabel or 0} texts, {classes.UIStroke or 0} strokes, {classes.ImageLabel or 0} images)`)
	local UI = K.mod(A, "UI")
	for _, id in { "nest", "bag", "codex", "quests", "shop", "cosmetics", "upgrades", "map", "boards", "settings" } do
		K.client(A, UI.open, id, { slot = 1 })
		H.step(0.5)
		assert(K.has(A, "Window"))
		print(`       {id}: +{gui() - base}`)
		K.shut(A)
		H.step(0.5)
		assert(math.abs(gui() - base) <= 12, id .. " leaves its panel behind")
	end
end)

---------------------------------------------------------------- traffic and server CPU
local function traffic(label, seconds, act)
	for p in H.remoteLog do H.remoteLog[p] = {} end
	local cpu, worst, steps = 0, 0, 0
	for _ = 1, seconds do
		if act then act() end
		for _ = 1, 10 do
			local t = os.clock()
			H.step(0.1)
			t = os.clock() - t
			cpu += t worst = math.max(worst, t) steps += 1
		end
	end
	local n, bytes, by = 0, 0, {}
	for _, p in players do
		for _, m in H.remoteLog[p] or {} do
			local size = 0
			for i = 1, m.args.n do size += K.bytes(m.args[i]) end
			n += 1 bytes += size
			local name = m.name .. (if m.name == "State" then ":" .. tostring(m.args[1]) else "")
			by[name] = (by[name] or 0) + size
		end
	end
	local list = {}
	for name, size in by do table.insert(list, { name, size }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local text = {}
	for i = 1, math.min(5, #list) do table.insert(text, `{list[i][1]} {math.round(list[i][2] / seconds / 8)} B/s`) end
	print(`       {label}: {string.format("%.1f", n / seconds / 8)} messages/s and {math.round(bytes / seconds / 8)} B/s per player; top: {table.concat(text, ", ")}`)
	print(`       {label}: {string.format("%.2f", cpu / steps * 1000)} ms per 0.1 s step on average, worst {string.format("%.1f", worst * 1000)} ms (server, engine and one client)`)
	return bytes / seconds / 8
end
H.test("messages per player with 8 full islands", function()
	local idle = traffic("nobody playing", 60)
	assert(idle < 50000, "over the 50 KB/s that Roblox recommends per client")
	while H.asServer(function() return not K.server("Services/EventService").begin("boss") end) do H.step(5, 0.25) end
	H.step(21)
	for i, p in players do
		K.put(p, V3.new(math.cos(i) * 12, 64, 1100 + math.sin(i) * 12))
	end
	H.step(3)
	local log = H.remoteLog[A]
	local target
	for i = #log, 1, -1 do if log[i].name == "Event" and log[i].args[1] then target = next(log[i].args[1].targets) break end end
	assert(target, "no giant")
	traffic("8 players against the giant", 20, function()
		for _, p in players do H.call(p, "EventAction", target) end
	end)
end)

---------------------------------------------------------------- frames
local FRAME = { "PreRender", "RenderStepped", "PreSimulation", "PostSimulation", "Heartbeat" }
local function frames(label)
	local cost, list = {}, {}
	local undo = {}
	for _, n in FRAME do
		for _, c in H.signal(RunService, n).list do
			if c.client == A then
				local fn, name = c.fn, `{n} {debug.info(c.fn, "s")}`
				name = string.match(name, "[%w_]+$") or name
				cost[name] = cost[name] or { 0, 0 }
				c.fn = function(...)
					local t = os.clock()
					fn(...)
					cost[name][1] += os.clock() - t cost[name][2] += 1
				end
				table.insert(undo, function() c.fn = fn end)
			end
		end
	end
	local best = {} -- the quietest of six rounds: other programs on this computer must not count
	for _ = 1, 6 do
		for _, c in cost do c[1] = 0 end
		for _ = 1, 20 do H.step(1 / 60, 1 / 60) end
		for name, c in cost do best[name] = math.min(best[name] or math.huge, c[1]) end
	end
	for name, c in cost do c[1] = best[name] end
	for _, f in undo do f() end
	for name, c in cost do if c[2] > 0 then table.insert(list, { name, c[1] / 20 * 1000 }) end end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	local text, sum = {}, 0
	for _, c in list do sum += c[2] table.insert(text, `{c[1]} {string.format("%.3f", c[2])}`) end
	print(`       {label}: {string.format("%.2f", sum)} ms per frame here: {table.concat(text, ", ")}`)
	return sum, cost
end
local function jobs() -- anything still animating through Anim
	local n = 0
	for _, c in H.signal(RunService, "RenderStepped").list do if c.client == A and string.find(debug.info(c.fn, "s"), "Anim") then n += 1 end end
	return n
end
H.test("per-frame work next to a full island, in the lobby and away from everything", function()
	while K.mod(A, "Store").get("event") do H.step(5, 0.25) end
	K.put(A, island(A).SpawnPad.Position + V3.new(0, 3, 0)) H.step(6)
	local busy = frames("on a full island")
	K.put(A, V3.new(0, 7, 60)) H.step(6)
	frames("in the lobby")
	K.put(A, FAR) H.step(6)
	assert(frames("in the desert") < busy, "no saving when nothing is in view")
end)
H.test("a shield left behind stops animating when it ends", function()
	local EMPTY = V3.new(0, 66, 1180) -- the arena: no plots and no objects lying around
	K.put(A, EMPTY) H.step(6)
	H.eq(jobs(), 0, "something animates far away before any shield")
	K.put(A, island(A).SpawnPad.Position + V3.new(0, 3, 0)) H.step(3)
	H.asServer(function() K.profile(A).shield.ready = 0 end)
	assert(H.call(A, "RaiseShield").ok)
	H.step(3)
	assert(jobs() > 0, "no dome")
	K.put(A, EMPTY)
	H.step(math.max(0, K.profile(A).shield["until"] - H.epoch - H.now) + 10, 0.25)
	H.eq(jobs(), 0, "Anim loops still running every frame far away")
end)

H.test("no script error or warning", K.clean)

H.test("server alone: 8 full islands", function()
	K.boot({ jobId = "server-only" })
	ws = H.env.workspace
	players = {}
	for i = 1, 8 do players[i] = K.join(10 + i, "S" .. i, { bare = true }) end
	A = players[1]
	local function measure(label)
		H.step(5)
		local t = os.clock()
		H.step(60)
		print(`       {label}: {string.format("%.2f", (os.clock() - t) / 60 * 1000)} ms of CPU per second of game`)
	end
	measure("empty islands")
	for _, p in players do K.fill(p, 25) end
	measure("8 full islands")
	K.clean()
end)
H.finish()
