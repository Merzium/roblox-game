-- Fails the build when the map breaks the contract, a budget, or a promise to the player's feet.
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local Coplanar = require("./coplanar")
local World = require("./worldconfig")

local BUDGET = { map = 14000, island = 420, biome = 3000 }
local PANELS = { "map", "market", "cosmetics", "boards", "trade", "upgrades", "quests" }
local KINDS = { forest = { "berryBush", "glowcapPatch", "honeyTree" }, desert = { "sunfruitPalm", "emberVent" }, frost = { "frostplumTree", "iceGeode" }, secret = { "starCrystal" }, arena = { "glowcapPatch" } }
local DECOR = { "decor_lantern", "decor_fountain", "decor_mushring", "decor_crystal", "decor_statue", "decor_windmill" }
local CLIMB, DROP, BODY, CELL = 2.1, 14, 5, 2 -- walking only: a step up, a survivable drop, headroom, grid

local function yLine(p, x, z) -- the span [low, high] of a solid part on the vertical line at x, z
	local o, d = p.inv * Vector3.new(x, 0, z), p.dir
	local t0, t1 = -1e9, 1e9
	for _, a in { "X", "Y", "Z" } do
		local oo, dd, hh = o[a], d[a], p.half[a]
		if math.abs(dd) < 1e-6 then
			if math.abs(oo) > hh then return nil end
		else
			local a0, a1 = (-hh - oo) / dd, (hh - oo) / dd
			if a0 > a1 then a0, a1 = a1, a0 end
			t0, t1 = math.max(t0, a0), math.min(t1, a1)
		end
	end
	if t0 >= t1 then return nil end
	if p.wedge then -- solid side of the slope: y/hy <= z/hz
		local hy, hz = p.half.Y, p.half.Z
		local f0, df = o.Y / hy - o.Z / hz, d.Y / hy - d.Z / hz
		if math.abs(df) < 1e-6 then if f0 > 0 then return nil end
		elseif df > 0 then t1 = math.min(t1, -f0 / df) else t0 = math.max(t0, -f0 / df) end
		if t0 >= t1 then return nil end
	end
	return t0, t1
end

local function solids(list, offset)
	local out = {}
	for _, p in list do
		if p.CanCollide then
			local cf, h = if offset then offset * p.CFrame else p.CFrame, p.Size / 2
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			table.insert(out, { inv = cf:Inverse(), dir = cf:VectorToObjectSpace(Vector3.new(0, 1, 0)), half = h, wedge = p.ClassName == "WedgePart",
				x = cf.X, z = cf.Z, ex = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z, ez = math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z })
		end
	end
	return out
end

local function grid(list)
	local cells, G = {}, 12
	for _, p in list do
		for i = math.floor((p.x - p.ex) / G), math.floor((p.x + p.ex) / G) do
			for j = math.floor((p.z - p.ez) / G), math.floor((p.z + p.ez) / G) do
				local k = i * 100000 + j
				local c = cells[k]
				if c then table.insert(c, p) else cells[k] = { p } end
			end
		end
	end
	return function(x, z)
		local spans = {}
		for _, p in cells[math.floor(x / G) * 100000 + math.floor(z / G)] or {} do
			local a, b = yLine(p, x, z)
			if a then table.insert(spans, { a, b }) end
		end
		return spans
	end
end

-- Where feet can stand near height y; nil when there is no floor or no headroom.
local function stand(spans, y)
	local top
	for _, s in spans do if s[2] <= y + CLIMB and s[2] >= y - DROP and (not top or s[2] > top) then top = s[2] end end
	if not top then return nil end
	for _, s in spans do if s[1] < top + BODY and s[2] > top + CLIMB then return nil end end
	return top
end

local function flood(list, x0, y0, z0)
	local at, seen, spots = grid(list), {}, {}
	local queue, head = { { math.floor(x0 / CELL + 0.5), math.floor(z0 / CELL + 0.5), y0 } }, 1
	local cache = {}
	while queue[head] do
		local i, j, y = queue[head][1], queue[head][2], queue[head][3]
		head += 1
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local a, b = i + d[1], j + d[2]
			local k = a * 100000 + b
			local spans = cache[k]
			if not spans then spans = at(a * CELL, b * CELL) cache[k] = spans end
			local top = stand(spans, y)
			if top then
				local level = k .. ":" .. math.floor(top / 3)
				if not seen[level] then
					seen[level] = true
					table.insert(queue, { a, b, top })
					local bucket = math.floor(a * CELL / 16) * 100000 + math.floor(b * CELL / 16)
					spots[bucket] = spots[bucket] or {}
					table.insert(spots[bucket], Vector3.new(a * CELL, top, b * CELL))
				end
			end
		end
	end
	return function(p, reach, tall) -- can a walker get within reach of p?
		local bi, bj = math.floor(p.X / 16), math.floor(p.Z / 16)
		for i = bi - 1, bi + 1 do for j = bj - 1, bj + 1 do
			for _, s in spots[i * 100000 + j] or {} do
				if math.abs(s.Y - p.Y) <= (tall or 7) and (s.X - p.X) ^ 2 + (s.Z - p.Z) ^ 2 <= reach * reach then return true end
			end
		end end
		return false
	end, #queue
end

return function(map, assets)
	local errors, info = {}, {}
	local function check(ok, ...) if not ok then table.insert(errors, string.format(...)) end return ok end
	local function note(...) table.insert(info, string.format(...)) end

	-- structure, budgets, sanity of every part
	local total, shadows, zones, tags, ids = 0, 0, {}, {}, {}
	for _, name in { "Lobby", "Forest", "Desert", "Frost", "Arena", "Secret", "Sky" } do
		local zone = map:FindFirstChild(name)
		if check(zone, "Map.%s missing", name) then
			local parts = Coplanar.parts(zone)
			zones[name] = parts
			total += #parts
			if name ~= "Lobby" then check(#parts <= BUDGET.biome, "%s has %d parts, budget %d", name, #parts, BUDGET.biome) end
			local cast = 0
			for _, p in parts do if p.CastShadow then cast += 1 end end
			shadows += cast
			note("%-7s %5d parts, %4d cast shadows", name, #parts, cast)
		end
	end
	check(total <= BUDGET.map, "map has %d parts, budget %d", total, BUDGET.map)
	note("Map     %5d parts, %4d cast shadows", total, shadows)
	for _, root in { map, assets } do
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") then
				local p, s = d.CFrame.Position, d.Size
				check(d.Anchored, "%s is not anchored", d:GetFullName())
				check(p.X == p.X and p.Y == p.Y and p.Z == p.Z and p.Magnitude < 4000, "%s has a bad position", d:GetFullName())
				check(math.min(s.X, s.Y, s.Z) >= 0.05 and math.max(s.X, s.Y, s.Z) <= 2048 and s.X == s.X, "%s has a bad size %s", d:GetFullName(), tostring(s))
			end
		end
	end
	for _, p in Coplanar.parts(assets.IslandTemplate) do if p.CastShadow then ids.shadow = (ids.shadow or 0) + 1 end end

	-- tags
	for _, d in map:GetDescendants() do
		for _, t in d:GetTags() do tags[t] = tags[t] or {} table.insert(tags[t], d) end
	end
	local function tagged(t, attr, v, zone)
		local out = {}
		for _, d in tags[t] or {} do if (not attr or d:GetAttribute(attr) == v) and (not zone or d:IsDescendantOf(map[zone])) then table.insert(out, d) end end
		return out
	end
	local kinds, nodeIds = {}, {}
	for _, n in tags.ResourceNode or {} do
		local id, kind = n:GetAttribute("NodeId"), n:GetAttribute("Kind")
		check(n:IsA("Model") and n.PrimaryPart, "node %s has no PrimaryPart", tostring(id))
		check(id and not nodeIds[id], "duplicate NodeId %s", tostring(id))
		nodeIds[id or ""] = true
		local zone = string.lower(n.Parent.Parent.Name)
		check(KINDS[zone] and table.find(KINDS[zone], kind), "node %s: kind %s does not belong in %s", tostring(id), tostring(kind), zone)
		kinds[zone] = (kinds[zone] or 0) + 1
		local parts, fruit = Coplanar.parts(n), 0
		for _, p in parts do if p:GetAttribute("Fruit") then fruit += 1 end end
		check(#parts <= 14 and fruit > 0 and fruit < #parts, "node %s: %d parts, %d fruit", id, #parts, fruit)
	end
	for _, z in { "forest", "desert", "frost", "secret" } do check((kinds[z] or 0) >= 25 and kinds[z] <= 40, "%s has %d resource nodes, want 25-40", z, kinds[z] or 0) end
	for _, z in { "Forest", "Desert", "Frost", "Arena", "Secret" } do check(#tagged("Portal", "To", "lobby", z) == 1, "%s needs exactly one portal to the lobby", z) end
	for _, to in { "forest", "desert", "frost", "arena", "secret" } do check(#tagged("Portal", "To", to, "Lobby") == 1, "the lobby needs exactly one portal to %s", to) end
	check(#tagged("Portal", "To", "secret", "Forest") == 1, "the forest cave portal is missing")
	for _, panel in PANELS do check(#tagged("Stand", "Panel", panel, "Lobby") >= 1, "no %s stand in the lobby", panel) end
	check(#tagged("Stand", "Panel", "altar", "Secret") == 1, "no altar stand in the secret zone")
	for _, id in { "forest", "desert", "frost" } do check(#tagged("Rune", "RuneId", id) == 1, "rune %s must exist once", id) end
	for zone, folder in { lobby = "Lobby", forest = "Forest", arena = "Arena" } do check(#tagged("EventSpot", "Zone", zone, folder) >= 24, "%s has %d event spots, want 24", zone, #tagged("EventSpot", "Zone", zone, folder)) end
	check(#(tags.BossSpot or {}) == 1, "exactly one BossSpot")
	for _, t in { "Portal", "Stand", "Rune", "EventSpot", "BossSpot" } do for _, d in tags[t] or {} do check(d:IsA("BasePart"), "%s tag on a %s", t, d.ClassName) end end
	for _, l in tags.LocKey or {} do check(l:IsA("TextLabel") and l:GetAttribute("LocKey"), "LocKey tag on %s", l:GetFullName()) end
	for _, a in tags.Ambient or {} do check(table.find({ "Spin", "Bob", "Sway", "Pulse", "Flow" }, a:GetAttribute("Anim")) and (a:IsA("BasePart") or a.PrimaryPart), "bad Ambient %s", a:GetFullName()) end
	local spawns = {}
	for _, d in map.Lobby:GetDescendants() do if d:IsA("SpawnLocation") then table.insert(spawns, d) end end
	if check(#spawns > 0, "no SpawnLocation") then check((spawns[1].CFrame.Position - Vector3.new(World.LOBBY_SPAWN.X, World.LOBBY_SPAWN.Y, World.LOBBY_SPAWN.Z)).Magnitude < 20, "spawn is far from World.LOBBY_SPAWN") end

	-- assets
	local isl = assets.IslandTemplate
	local islandParts = Coplanar.parts(isl)
	check(#islandParts <= BUDGET.island, "island template has %d parts, budget %d", #islandParts, BUDGET.island)
	note("IslandTemplate %d parts, %d cast shadows", #islandParts, ids.shadow or 0)
	check(isl.PrimaryPart and isl.PrimaryPart.Name == "Origin", "template PrimaryPart must be Origin")
	for _, n in { "TreeSpot", "Gate", "Shield", "CollectPad", "SpawnPad", "UpgradeBoard", "KudosBox", "NameSign", "Slots", "Nests", "Decor" } do check(isl:FindFirstChild(n), "template.%s missing", n) end
	local slots, nearest = {}, 1e9
	for i = 1, 12 do
		local s = isl.Slots:FindFirstChild("Slot" .. i)
		if check(s and isl.Nests:FindFirstChild("Nest" .. i), "slot or nest %d missing", i) then table.insert(slots, s) end
	end
	for i, a in slots do for j = i + 1, #slots do nearest = math.min(nearest, (a.CFrame.Position - slots[j].CFrame.Position).Magnitude) end end
	check(nearest >= 13, "nests are %.1f studs apart, want 13", nearest)
	note("Nests: nearest pair %.1f studs centre to centre", nearest)
	for i = 1, 6 do check(isl.Decor:FindFirstChild("Decor" .. i), "Decor%d missing", i) end
	for i = 1, 5 do check(assets:FindFirstChild("WorldTree" .. i) and assets["WorldTree" .. i].PrimaryPart, "WorldTree%d missing", i) end
	for _, id in DECOR do check(assets.Decor:FindFirstChild(id) and assets.Decor[id].PrimaryPart, "Decor.%s missing", id) end

	-- walking: lobby plus the eight islands from the spawn, every biome from where the portal drops you
	local reachable = 0
	local function reach(walk, inst, pos, r, tall)
		if check(walk(pos, r, tall), "cannot walk to %s (%.0f, %.0f, %.0f)", inst:GetFullName(), pos.X, pos.Y, pos.Z) then reachable += 1 end
	end
	local lobby = solids(zones.Lobby)
	local origin = isl.PrimaryPart.CFrame:Inverse()
	for i = 1, World.ISLANDS do table.move(solids(islandParts, World.islandCFrame(i) * origin), 1, 1e5, #lobby + 1, lobby) end
	local walk, steps = flood(lobby, World.LOBBY_SPAWN.X, World.LOBBY_SPAWN.Y, World.LOBBY_SPAWN.Z)
	note("Lobby + islands: %d walkable cells", steps)
	for i = 1, World.ISLANDS do
		local cf = World.islandCFrame(i) * origin
		for _, n in { "Gate", "CollectPad", "SpawnPad", "UpgradeBoard", "KudosBox" } do
			local d = isl[n]
			local p = if d:IsA("BasePart") then d else d.PrimaryPart or d:FindFirstChildWhichIsA("BasePart", true)
			reach(walk, d, cf * p.CFrame.Position, 8)
		end
		for _, s in slots do reach(walk, s, cf * s.CFrame.Position, 8) end
	end
	local walks = { Lobby = walk }
	for name, id in { Forest = "forest", Desert = "desert", Frost = "frost", Arena = "arena", Secret = "secret" } do
		local c = World.Biomes[id]
		local gate = tagged("Portal", "To", "lobby", name)[1]
		if gate then
			local dir = Vector3.new(c.X - gate.CFrame.Position.X, 0, c.Z - gate.CFrame.Position.Z)
			check(dir.Magnitude > 30, "%s: the portal is too close to the centre", name)
			local a = Vector3.new(gate.CFrame.Position.X, c.Y, gate.CFrame.Position.Z) + dir.Unit * 14
			local list = solids(zones[name])
			local floor = stand(grid(list)(a.X, a.Z), c.Y + 4 - 2)
			check(floor and math.abs(floor - c.Y) < 2, "%s: arrivals land at %s, want %d", name, tostring(floor), c.Y)
			walks[name], steps = flood(list, a.X, c.Y + 3, a.Z)
			note("%s: %d walkable cells", name, steps)
		end
	end
	for _, t in { "Portal", "Stand", "Rune", "EventSpot", "BossSpot", "ResourceNode" } do
		for _, d in tags[t] or {} do
			for name, w in walks do
				if d:IsDescendantOf(map[name]) then
					reach(w, d, if t == "ResourceNode" then d.PrimaryPart.CFrame.Position else d.CFrame.Position, if t == "Portal" then 4 elseif t == "EventSpot" or t == "BossSpot" then 5 else 9, 9)
				end
			end
		end
	end
	-- every area must be walkable from the portal with the next wall still closed
	for name, id in { Forest = "forest", Desert = "desert", Frost = "frost" } do
		local c = World.Biomes[id]
		for area = 1, 3 do
			local list = table.clone(zones[name])
			if area < 3 then table.insert(list, { CanCollide = true, ClassName = "Part", Size = Vector3.new(460, 300, 2), CFrame = roblox.CFrame.new(c.X, 0, c.Z + World.AREA_Z[area]) }) end
			local inside = flood(solids(list), c.X, c.Y + 3, c.Z + 143)
			local n = 0
			for _, t in { "EggSpot", "EventSpot", "ResourceNode" } do for _, d in tags[t] or {} do
				if d:IsDescendantOf(map[name]) then
					local p = if t == "ResourceNode" then d.PrimaryPart.CFrame.Position elseif t == "EggSpot" then d.Parent.CFrame * d.CFrame.Position else d.CFrame.Position
					local at = if p.Z - c.Z > World.AREA_Z[1] then 1 elseif p.Z - c.Z > World.AREA_Z[2] then 2 else 3
					if t == "EventSpot" then check(at == 1, "event spot of %s is behind a wall", name) end
					if at == area then n += if t == "EggSpot" then 1 else 0 check(inside(p, 7, 9), "%s area %d: cannot walk to %s (%.0f, %.0f)", name, area, d.Name, p.X - c.X, p.Z - c.Z) end
				end
			end end
			check(n >= 10, "%s area %d has %d egg spots", name, area, n)
			note("%s area %d: %d egg spots", name, area, n)
		end
	end
	note("%d targets reachable on foot; %d nodes, %d event spots", reachable, #tags.ResourceNode, #tags.EventSpot)
	for k, h in Coplanar.sweep(Coplanar.parts(isl)) do check(false, "island coplanar: %s / %s", h[1].p:GetFullName(), h[2].p:GetFullName()) if k > 5 then break end end
	return errors, info
end
