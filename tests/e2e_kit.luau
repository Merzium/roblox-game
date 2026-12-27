-- Shared by e2e, perf, leak and soak: boots the REAL built place (rojo build) in the harness and drives it with what a
-- player has: a character that walks on the ground, prompts in reach, visible and enabled buttons, remotes.
local fs = require("@lune/fs")
local process = require("@lune/process")
local H = require("./harness")
local R = H.roblox
local V3, CF, V2 = R.Vector3, R.CFrame, R.Vector2
local raw = H.raw
local K = { H = H, texts = {}, keys = {}, badText = {}, walked = {}, prompts = setmetatable({}, { __mode = "k" }), made = {} }

---------------------------------------------------------------- the place
local place
function K.place()
	if not place then
		local file = `{process.env.TMPDIR or "/tmp"}/e2e-{math.random(1, 2 ^ 30)}.rbxl`
		local built = process.exec("rojo", { "build", "default.project.json", "-o", file })
		assert(built.ok, "rojo build failed: " .. built.stderr)
		place = R.deserializePlace(fs.readFile(file))
		fs.removeFile(file)
	end
	return place
end

local instanceNew = H.env.Instance.new
local function me() return H.game:GetService("Players").LocalPlayer end
H.env.Instance.new = function(class, parent)
	local i = instanceNew(class, parent)
	if class == "ProximityPrompt" then K.prompts[i] = me() end
	K.made[class] = (K.made[class] or 0) + 1
	return i
end

local cameras = setmetatable({}, { __mode = "k" })
function K.camera(p) return cameras[p] end

function K.boot(opts)
	H.boot(opts)
	local p, svc = K.place(), function(n) return H.game:GetService(n) end
	for _, m in p:GetService("Workspace"):GetChildren() do H.import(m, svc("Workspace")) end
	for _, m in p:GetService("ReplicatedStorage").Assets:GetChildren() do H.import(m, svc("ReplicatedStorage").Assets) end
	for _, m in p:GetService("ServerStorage").Assets:GetChildren() do H.import(m, svc("ServerStorage").Assets) end
	svc("StarterPlayer").CharacterWalkSpeed = p:GetService("StarterPlayer").CharacterWalkSpeed
	local built, Lighting = p:GetService("Lighting"), svc("Lighting")
	for _, name in { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient" } do raw[Lighting].props[name] = built[name] end
	for _, k in built:GetChildren() do
		local i = H.import(k, Lighting)
		for _, name in { "Color", "Decay", "Density", "Haze" } do
			local ok, v = pcall(function() return (k :: any)[name] end)
			if ok and v ~= nil then raw[i].props[name] = v end
		end
	end
	raw[svc("GuiService")].props.TopbarInset = R.Rect.new(116, 0, 1280, 58)
	-- every client gets its own camera
	local ws = raw[H.env.workspace]
	local shared = ws.props.CurrentCamera
	raw[shared].props.WorldToViewportPoint = function() return V3.new(640, 360, 10), true end
	ws.props.CurrentCamera = nil
	setmetatable(ws.props, { __index = function(_, k)
		return if k == "CurrentCamera" then cameras[me()] or shared else nil
	end })
	H.startServer()
	K.ground = nil
end

local function server(path)
	local at = H.game:GetService("ServerScriptService").Server
	for _, n in string.split(path, "/") do at = at[n] end
	return H.asServer(function() return H.require(at) end)
end
K.server = server
function K.profile(p) return server("Profiles").get(p) end
-- FAST FORWARD: only for what would be plain waiting. Each use is printed so the report can list them.
K.skipped = {}
function K.skip(why, p, change, ...)
	table.insert(K.skipped, why)
	local profile, keys = K.profile(p), { ... }
	change(profile)
	H.asServer(function()
		for _, k in keys do server("Replicator").touch(p, k) end
	end)
	H.step(0.3)
end

---------------------------------------------------------------- players and clients
local function rows(localeModule)
	local out = {}
	for _, m in localeModule:GetChildren() do
		for k, v in H.require(m) do out[k] = v end
	end
	return out
end
-- opts: locale ("es-es" | "en-us"), size (Vector2, phone when small), bare = no client scripts
function K.join(id, name, opts)
	opts = opts or {}
	local p = H.addPlayer(id, name)
	p.LocaleId = opts.locale or "es-es"
	H.step(2)
	if opts.bare then return p end
	local cam = instanceNew("Camera")
	raw[cam].props.ViewportSize, raw[cam].props.CFrame = V2.new(1280, 720), CF.new()
	raw[cam].props.WorldToViewportPoint = function() return V3.new(640, 360, 10), true end
	cameras[p] = cam
	H.asClient(p, function() -- every text the client asks for is checked in both languages
		local module = H.game:GetService("ReplicatedStorage").Shared.Locale
		local Locale, all = H.require(module), rows(module)
		local t = Locale.t
		if not K.wrapped or K.wrapped[p] ~= Locale then
			K.wrapped = K.wrapped or {}
			K.wrapped[p] = Locale
			Locale.t = function(key, args)
				local text = t(key, args)
				-- already translated text and names pass through Locale.t on purpose: only keys count
				if type(key) == "string" and string.find(key, "^%l+_[%w_:]+$") then
					local row = all[key]
					K.keys[key] = true
					if not row then K.badText["missing key " .. key] = true
					elseif not row.es or row.es == "" or not row.en or row.en == "" then K.badText["one language missing: " .. key] = true
					elseif string.find(text, "{%w+}") then K.badText[`unfilled {key}: {text}`] = true end
				end
				return text
			end
		end
	end)
	K.follow(p)
	local source = H.startClient(p)
	local gui = p.PlayerGui.GameUI
	if opts.size then
		raw[gui].props.AbsoluteSize = opts.size
		gui:GetPropertyChangedSignal("AbsoluteSize"):Fire()
	end
	K.clients = K.clients or {}
	K.clients[p] = { source = source, gui = gui }
	H.step(2)
	return p
end
function K.mod(p, path)
	local at = K.clients[p].source
	for _, n in string.split(path, "/") do at = at[n] end
	return H.asClient(p, function() return H.require(at) end)
end
function K.client(p, fn, ...) return H.asClient(p, fn, ...) end

function K.root(p) return p.Character.HumanoidRootPart end
function K.at(p) return K.root(p).Position end
function K.follow(p)
	local cam = cameras[p]
	if cam then
		local at = K.at(p)
		raw[cam].props.CFrame = CF.lookAt(at + V3.new(0, 8, 14), at)
	end
end
function K.put(p, pos) H.moveTo(p, pos) K.follow(p) end

---------------------------------------------------------------- ground: solid parts as columns
local CELL = 8
local function column(b, x, z) -- vertical interval of a solid part at (x, z), or nil
	local ox, oy, oz = x - b.x, -b.y, z - b.z -- world point (x, 0, z) relative to the centre
	local lo, hi = -1e9, 1e9
	local L, D = {}, {}
	for a = 1, 3 do
		local m = b.m[a]
		L[a], D[a] = ox * m[1] + oy * m[2] + oz * m[3], m[2]
	end
	local function plane(l, d, limit) -- keep l + d*y <= limit
		if math.abs(d) < 1e-6 then
			if l > limit then lo, hi = 1, 0 end
		elseif d > 0 then hi = math.min(hi, (limit - l) / d) else lo = math.max(lo, (limit - l) / d) end
	end
	local function quad(i, j, k, r) -- inside a circle (i, j) or a sphere (i, j, k)
		local A, B, C = 0, 0, -r * r
		for _, a in { i, j, k } do A += D[a] ^ 2 B += 2 * L[a] * D[a] C += L[a] ^ 2 end
		if A < 1e-9 then if C > 0 then lo, hi = 1, 0 end return end
		local q = B * B - 4 * A * C
		if q < 0 then lo, hi = 1, 0 return end
		lo, hi = math.max(lo, (-B - math.sqrt(q)) / (2 * A)), math.min(hi, (-B + math.sqrt(q)) / (2 * A))
	end
	if b.kind == "Ball" then
		quad(1, 2, 3, math.min(b.h[1], b.h[2], b.h[3]))
	else
		for a = 1, 3 do plane(L[a], D[a], b.h[a]) plane(-L[a], -D[a], b.h[a]) end
		if b.kind == "Cylinder" then
			quad(2, 3, nil, math.min(b.h[2], b.h[3]))
		elseif b.kind == "Wedge" then -- high at the back (+Z)
			plane(L[2] / b.h[2] - L[3] / b.h[3], D[2] / b.h[2] - D[3] / b.h[3], 0)
		elseif b.kind == "Corner" then -- highest at +X, -Z
			plane(L[2] / b.h[2] - L[1] / b.h[1], D[2] / b.h[2] - D[1] / b.h[1], 0)
			plane(L[2] / b.h[2] + L[3] / b.h[3], D[2] / b.h[2] + D[3] / b.h[3], 0)
		end
	end
	if lo < hi then return lo, hi end
	return nil
end
local function solids()
	if K.ground then return K.ground end
	local grid, objects = {}, H.env.workspace:FindFirstChild("Objects")
	for _, i in H.env.workspace:GetDescendants() do
		if H.isA(i, "BasePart") and i.CanCollide and i.Anchored and not (objects and i:IsDescendantOf(objects)) then
			local c, s = { i.CFrame:GetComponents() }, i.Size
			local shape = if raw[i].class == "WedgePart" then "Wedge" elseif raw[i].class == "CornerWedgePart" then "Corner" else (i.Shape and i.Shape.Name or "Block")
			local b = { kind = shape, x = c[1], y = c[2], z = c[3], h = { s.X / 2, s.Y / 2, s.Z / 2 }, m = { { c[4], c[7], c[10] }, { c[5], c[8], c[11] }, { c[6], c[9], c[12] } }, inst = i }
			local ex = math.abs(c[4]) * b.h[1] + math.abs(c[5]) * b.h[2] + math.abs(c[6]) * b.h[3]
			local ez = math.abs(c[10]) * b.h[1] + math.abs(c[11]) * b.h[2] + math.abs(c[12]) * b.h[3]
			for gx = (b.x - ex) // CELL, (b.x + ex) // CELL do
				for gz = (b.z - ez) // CELL, (b.z + ez) // CELL do
					local key = gx * 4096 + gz
					grid[key] = grid[key] or {}
					table.insert(grid[key], b)
				end
			end
		end
	end
	K.ground = grid
	return grid
end
local STEP, JUMP, DROP, BODY = 2, 6.5, 30, 5 -- studs: step without jumping, jump, fall, body height
-- Height a character standing at `feet` ends at when it moves over (x, z); nil when a wall or a void is there.
local function stand(x, z, feet)
	local list = solids()[(x // CELL) * 4096 + z // CELL]
	local best
	local spans = {}
	for _, b in list or {} do
		local lo, hi = column(b, x, z)
		if lo and hi then
			table.insert(spans, { lo, hi })
			if hi <= feet + JUMP and hi >= feet - DROP and (not best or hi > best) then best = hi end
		end
	end
	if not best then return nil end
	-- the highest reachable top may be under a ceiling: go down until the body fits
	table.sort(spans, function(a, b) return a[2] > b[2] end)
	for _, s in spans do
		local top = s[2]
		if top <= feet + JUMP and top >= feet - DROP then
			local free = true
			for _, o in spans do free = free and not (o[1] < top + BODY and o[2] > top + 0.05) end
			if free then return top end
		end
	end
	return nil
end
K.stand = stand

-- A* over a 2-stud grid; diagonal moves; jumping costs more. Returns { Vector3 } of feet positions and its length.
local GRID = 2
function K.path(from, to, reach, budget)
	reach = math.max(reach or 4, 1.6) -- half a grid cell away at worst
	local start = stand(from.X, from.Z, from.Y - 2) or from.Y - 3
	local heap, seen, came = {}, {}, {}
	local function push(n)
		table.insert(heap, n)
		local i = #heap
		while i > 1 and heap[i // 2].f > heap[i].f do heap[i], heap[i // 2] = heap[i // 2], heap[i] i //= 2 end
	end
	local function pop()
		local top, last = heap[1], table.remove(heap)
		if #heap > 0 then
			heap[1] = last
			local i = 1
			while true do
				local c = i * 2
				if c > #heap then break end
				if heap[c + 1] and heap[c + 1].f < heap[c].f then c += 1 end
				if heap[c].f >= heap[i].f then break end
				heap[c], heap[i] = heap[i], heap[c]
				i = c
			end
		end
		return top
	end
	local function key(n) return `{n.x},{n.z},{n.y // 3}` end
	local function left(x, z, y) return math.sqrt((x * GRID - to.X) ^ 2 + (z * GRID - to.Z) ^ 2) end
	local first = { x = math.round(from.X / GRID), z = math.round(from.Z / GRID), y = start, g = 0 }
	first.f = left(first.x, first.z)
	push(first)
	local tries = 0
	while heap[1] and tries < (budget or 60000) do
		tries += 1
		local n = pop()
		local k = key(n)
		if seen[k] then continue end
		seen[k] = true
		if left(n.x, n.z) <= reach and math.abs(n.y - to.Y) < 12 then
			local out, at = {}, n
			while at do table.insert(out, 1, V3.new(at.x * GRID, at.y, at.z * GRID)) at = at.from end
			return out, n.g
		end
		for dx = -1, 1 do
			for dz = -1, 1 do
				if dx == 0 and dz == 0 then continue end
				local x, z = n.x + dx, n.z + dz
				local mid = stand((n.x + dx / 2) * GRID, (n.z + dz / 2) * GRID, n.y)
				local y = mid and stand(x * GRID, z * GRID, mid)
				if y then
					local m = { x = x, z = z, y = y, g = n.g + GRID * math.sqrt(dx * dx + dz * dz) + (if y - n.y > STEP then 6 else 0), from = n }
					if not seen[key(m)] then
						m.f = m.g + left(x, z) * 1.001
						push(m)
					end
				end
			end
		end
	end
	return nil, tries
end

-- Walks there on foot at the character's own speed. `reach`: how close is close enough.
function K.walk(p, to, reach, dt)
	dt = dt or 0.1
	local path = K.path(K.at(p), to, reach)
	if not path then error(`no way on foot from {K.at(p)} to {to}`, 2) end
	if reach and reach <= 2 then table.insert(path, V3.new(to.X, path[#path].Y, to.Z)) end -- onto the exact spot (portals, pads)
	local character = p.Character
	local i, spent = 2, 0
	while path[i] do
		if p.Character ~= character then return false, spent end
		local go = p.Character.Humanoid.WalkSpeed * dt
		local at = K.at(p) - V3.new(0, 3, 0)
		while path[i] and go > 0 do
			local d = path[i] - at
			local flat = math.max(V3.new(d.X, 0, d.Z).Magnitude, 0.01)
			if flat <= go then at = path[i] go -= flat i += 1 else at += d * (go / flat) go = 0 end
		end
		K.put(p, at + V3.new(0, 3, 0))
		H.step(dt)
		spent += dt
		if (K.at(p) - (at + V3.new(0, 3, 0))).Magnitude > 20 then return true, spent end -- a portal took us
	end
	return true, spent
end

---------------------------------------------------------------- interface
local function visible(d, top)
	while d and d ~= top do
		if raw[d].props.Visible == false then return false end
		d = raw[d].parent
	end
	return d ~= nil
end
function K.find(p, name)
	local gui = K.clients[p].gui
	for _, d in gui:GetDescendants() do
		if raw[d].props.Name == name and visible(d, gui) then return d end
	end
	return nil
end
function K.enabled(b) return b.Selectable ~= false end
function K.press(p, name)
	local b = K.find(p, name)
	if not b then error(`{p.Name}: no visible button {name}`, 2) end
	if not K.enabled(b) then error(`{p.Name}: button {name} is off`, 2) end
	local dialog = K.find(p, "Dialog")
	if dialog and not b:IsDescendantOf(dialog) then error(`{p.Name}: a dialog covers {name}`, 2) end
	H.signal(b, "Activated"):Fire()
	H.step(0.4)
	return b
end
function K.has(p, name) return K.find(p, name) ~= nil end
function K.text(p, name) return assert(K.find(p, name), "no text " .. name).Text end
-- Closes reward cards and panels like a person would.
function K.shut(p)
	for _ = 1, 8 do
		if K.has(p, "Dialog") then K.press(p, "Yes") elseif K.has(p, "Window") then K.press(p, "Close") else break end
	end
	H.step(0.3)
	assert(not K.has(p, "Dialog") and not K.has(p, "Window"), "something stays open")
end

-- Texts on screen and in the world: raw keys or unfilled placeholders.
function K.readAll(p)
	local n = 0
	local function check(text, where)
		if type(text) == "string" and text ~= "" then
			n += 1
			if string.find(text, "%f[%w]%l+_%w+") or string.find(text, "{%w+}") then K.badText[`{where}: {text}`] = true end
		end
	end
	for _, d in K.clients[p].gui:GetDescendants() do
		if raw[d].class == "TextLabel" then check(raw[d].props.Text, d:GetFullName()) end
	end
	for prompt, owner in K.prompts do
		if owner == p and raw[prompt].parent then check(prompt.ActionText, "prompt") check(prompt.ObjectText, "prompt") end
	end
	return n
end
function K.badTexts()
	local out = {}
	for text in K.badText do table.insert(out, text) end
	return table.concat(out, "\n")
end

---------------------------------------------------------------- prompts
local function where(i) return if i:IsA("BasePart") then i.Position elseif i:IsA("Attachment") then i.WorldPosition else i:GetPivot().Position end
-- The prompt `p` sees on that instance: in range, and the nearest one (Roblox shows one per key; a pedestal has E and F).
function K.prompt(p, inst, quiet, second)
	local mine, best, bestAt = nil, nil, math.huge
	for prompt, owner in K.prompts do
		local parent = raw[prompt].parent
		if owner == p and parent and prompt.Enabled ~= false and (prompt.KeyboardKeyCode == R.Enum.KeyCode.F) == (second == true) then
			local d = (where(parent) - K.at(p)).Magnitude
			if d <= prompt.MaxActivationDistance and d < bestAt then best, bestAt = prompt, d end
			if (parent == inst or parent:IsDescendantOf(inst)) and d <= prompt.MaxActivationDistance then mine = prompt end
		end
	end
	if quiet then return mine end
	if not mine then error(`{p.Name}: no prompt in reach on {inst:GetFullName()}`, 2) end
	if best ~= mine then error(`{p.Name}: {best.ActionText} {best.ObjectText} covers the prompt of {inst:GetFullName()}`, 2) end
	return mine
end
function K.use(p, inst, holdFor, second)
	local prompt = K.prompt(p, inst, false, second)
	local hold = prompt.HoldDuration
	if hold > 0 then
		H.signal(prompt, "PromptButtonHoldBegan"):Fire(p)
		H.step(math.min(hold, holdFor or hold))
		if not holdFor or holdFor >= hold then H.signal(prompt, "Triggered"):Fire(p) end
		H.signal(prompt, "PromptButtonHoldEnded"):Fire(p)
	else
		H.signal(prompt, "Triggered"):Fire(p)
	end
	H.step(0.5)
end

---------------------------------------------------------------- numbers
K.FULL = 22 -- pedestals without rebirths
function K.fill(p, level) -- a full plot: every upgrade at its top and an object on each of the 22 pedestals
	local shared = H.game.ReplicatedStorage.Shared
	local Species, Upgrades, Quests = H.require(shared.Config.Species), H.require(shared.Config.Upgrades), H.require(shared.Config.Quests)
	local d = K.profile(p)
	for _, u in Upgrades.list do d.upgrades[u.id] = u.max end
	d.stats.playtime, d.creatures, d.slots, d.quests.tutorial = 5000, {}, {}, #Quests.tutorial + 1
	for s = 1, K.FULL do
		local uid = `c{p.UserId}_{s}`
		d.creatures[uid] = { uid = uid, species = Species.list[(p.UserId * 5 + s) % #Species.list + 1].id, level = level, mutation = "none", locked = false, echo = false }
		d.slots[tostring(s)] = uid
	end
	H.asServer(function()
		for _, k in { "upgrades", "stats", "creatures", "slots", "quests" } do K.server("Replicator").touch(p, k) end
		K.server("Services/IslandService").refresh(p, d)
		for s = 1, K.FULL do K.server("Services/CreatureService").refreshSlot(p, d, s) end
	end)
end
function K.census()
	local instances, connections = 0, 0
	local function count(list)
		for _, s in list do connections += #s.list end
	end
	for _, d in H.game:GetDescendants() do
		instances += 1
		local r = raw[d]
		count(r.signals) count(r.attrSignals) count(r.propSignals)
	end
	for _, n in { "Heartbeat", "RenderStepped", "PreRender", "Stepped" } do connections += #H.signal(H.game:GetService("RunService"), n).list end
	return instances, connections
end
-- Everything alive, also what was taken out of the tree and is still referenced.
function K.alive()
	for _ = 1, 3 do -- no forced collection in Luau's sandbox: make enough garbage to finish a cycle
		local junk = {}
		for i = 1, 400000 do junk[i % 64 + 1] = table.create(16, i) end
	end
	local n = 0
	for _ in raw do n += 1 end
	return n, gcinfo()
end
-- Rough wire size: type tag + payload, like Roblox's own encoding.
function K.bytes(v)
	local t = typeof(v)
	if t == "string" then return 2 + #v
	elseif t == "number" then return 9
	elseif t == "table" then
		local n = 3
		for k, x in v do n += (if type(k) == "string" then 2 + #k else 1) + K.bytes(x) end
		return n
	elseif t == "Vector3" then return 13
	elseif t == "nil" or t == "boolean" then return 1 end
	return 9
end
function K.clean()
	assert(#H.errors == 0, "script errors:\n" .. table.concat(H.errors, "\n"))
	assert(#H.warnings == 0, "warnings:\n" .. table.concat(H.warnings, "\n"))
end
return K
