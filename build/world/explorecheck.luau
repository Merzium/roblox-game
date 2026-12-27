-- Checks of what is hidden around the map: every chest place, memory and lookout can be reached with the player's movement,
-- some of them with a plain jump; the races are ordered, spaced and fair; the landmarks stand in sight.
local fs, luau, roblox = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local Vector3 = roblox.Vector3
local World = require("./worldconfig")
local Props = require("../lib/props")
local Locale = require("../../src/shared/Locale/World")
local function config(name) return luau.load(fs.readFile("src/shared/Config/" .. name .. ".luau"), { debugName = name })() end
local Secrets, Trials = config("Secrets"), config("Trials")

local ZONES = { { "Lobby", "lobby", "UmbralGate" }, { "Forest", "forest", "RuinHead" }, { "Desert", "desert", "AbyssSkull" }, { "Frost", "frost", "SpireOrrery" } }
local CELL, BODY = 2, 5
local JUMP, LEAP, DASH, GLIDE = 6.2, 12.5, 26, 1.5 -- height of a jump and of a double one, length of a dash, studs glided per stud of height
local PACE = 18 -- plain running; dashes make up for corners and jumps
local WAYS = {}
for _, d in { { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 }, { 0, -1 }, { 1, -1 } } do for n = 1, 3 do table.insert(WAYS, { d[1] * n, d[2] * n, n }) end end

-- The places to stand of a zone: at(i, j) = list of heights of that cell. free(x, z, low, high) = nothing solid there.
local function surfaces(column)
	local spans, tops = {}, {}
	local function key(i, j) return i * 100000 + j end
	local function col(i, j)
		local k = key(i, j)
		local s = spans[k]
		if not s then s = column(i * CELL, j * CELL) spans[k] = s end
		return s
	end
	local function free(i, j, low, high)
		for _, s in col(i, j) do if s[1] < high and s[2] > low then return false end end
		return true
	end
	local function at(i, j)
		local k = key(i, j)
		local t = tops[k]
		if t then return t end
		t = {}
		for _, s in col(i, j) do
			local ok = not table.find(t, s[2])
			for _, o in col(i, j) do if o[2] > s[2] + 1.2 and o[1] < s[2] + BODY then ok = false break end end
			if ok then table.insert(t, s[2]) end
		end
		tops[k] = t
		return t
	end
	return { at = at, free = free, key = key }
end

-- Everything reached with a plain jump from x, y, z: set of cell key -> { height = true }.
local function jumpFlood(land, x, y, z)
	local seen, queue, head = {}, {}, 1
	local function add(i, j, top)
		local k = land.key(i, j)
		seen[k] = seen[k] or {}
		if not seen[k][top] then seen[k][top] = true table.insert(queue, { i, j, top }) end
	end
	local i0, j0 = math.floor(x / CELL + 0.5), math.floor(z / CELL + 0.5)
	for _, top in land.at(i0, j0) do if math.abs(top - y) < 4 then add(i0, j0, top) end end
	while queue[head] do
		local i, j, from = table.unpack(queue[head])
		head += 1
		for _, w in WAYS do
			local a, b = i + w[1], j + w[2]
			local old = seen[land.key(a, b)]
			for _, top in land.at(a, b) do
				if top - from <= JUMP and not (old and old[top]) then
					local high = math.max(top, from)
					local ok = land.free(i, j, from + 1.3, high + 4.4)
					for n = 1, w[3] do ok = ok and land.free(i + w[1] / w[3] * n, j + w[2] / w[3] * n, high + 0.6, high + 4.4) end
					if ok then add(a, b, top) end
				end
			end
		end
	end
	return seen
end

local function near(land, p, reach, below, above, fn)
	local n = math.ceil(reach / CELL)
	local i0, j0 = math.floor(p.X / CELL + 0.5), math.floor(p.Z / CELL + 0.5)
	for i = i0 - n, i0 + n do for j = j0 - n, j0 + n do
		if (i * CELL - p.X) ^ 2 + (j * CELL - p.Z) ^ 2 <= reach * reach then
			for _, top in land.at(i, j) do if top >= p.Y - below and top <= p.Y + above and fn(i, j, top) then return true end end
		end
	end end
	return false
end

-- Walks back from p over leaps, dashes and glides until it meets the ground that a plain jump reaches. Returns "jump", "leap", "glide" or nil.
local function wayTo(land, seen, p)
	local function reached(i, j, top) local s = seen[land.key(i, j)] return s ~= nil and s[top] == true end
	if near(land, p, 5, 5, 1.5, reached) then return "jump" end
	for _, mode in { "leap", "glide" } do
		local queue, head, been = {}, 1, {}
		near(land, p, 5, 5, 1.5, function(i, j, top) table.insert(queue, { i, j, top }) return false end)
		while queue[head] and head < 1500 do
			local i, j, y = table.unpack(queue[head])
			head += 1
			local R = if mode == "glide" then 30 else DASH / CELL
			for a = i - R, i + R do for b = j - R, j + R do
				local far = R > 13 and math.max(math.abs(a - i), math.abs(b - j)) > 13
				if far and (a % 2 ~= 0 or b % 2 ~= 0) then continue end
				local dist = math.sqrt((a - i) ^ 2 + (b - j) ^ 2) * CELL
				for _, from in land.at(a, b) do
					local rise = y - from
					local k = land.key(a, b) * 512 + math.floor(from * 2) % 512
					local limit = if rise > JUMP then 16 elseif rise > -2 or mode == "leap" then DASH else DASH - GLIDE * rise
					if been[k] or rise > LEAP or dist > limit then continue end
					local ok, n = true, math.max(1, math.floor(dist / 4))
					for q = 0, n do
						local u = q / n
						local h = from + rise * (if rise > 0 then math.min(1, u * 2) else u ^ 1.5) + 1.5
						if not land.free(math.floor(a + (i - a) * u + 0.5), math.floor(b + (j - b) * u + 0.5), h, h + 3) then ok = false break end
					end
					if ok then
						if reached(a, b, from) then return mode end
						been[k] = true
						table.insert(queue, { a, b, from })
					end
				end
			end end
		end
	end
	return nil
end

return function(map, zones, tagged, solids, grid, check, note)
	local AREA1 = World.AREA_Z[1]
	local count = {}
	for _, d in map:GetDescendants() do
		if d:HasTag("MeshProp") then
			local name, fallback = d:GetAttribute("Mesh"), d:FindFirstChild("Fallback")
			check(Props.library[name] and type(d:GetAttribute("MeshScale")) == "number" and d.PrimaryPart and d.PrimaryPart.Name == "Root" and d.PrimaryPart.Transparency == 1, "%s is not a proper MeshProp", d:GetFullName())
			if check(fallback and #fallback:GetChildren() > 0, "%s has no Fallback", d:GetFullName()) then
				for _, p in fallback:GetDescendants() do if p:IsA("BasePart") and p.CanCollide then check(false, "%s collides", p:GetFullName()) break end end
			end
			count[name] = (count[name] or 0) + 1
		end
	end
	check(count.EclipseThrone == 1, "the throne of the Colosseum is missing")
	local kinds, all = 0, 0
	for _, n in count do kinds += 1 all += n end
	note("%d sculpted props of %d kinds", all, kinds)

	for _, z in ZONES do
		local name, id, landmark = table.unpack(z)
		local biome = World.Biomes[id]
		local c = biome or Vector3.new(0, 0, 0)
		local start = if biome then Vector3.new(c.X, c.Y, c.Z + 143) else Vector3.new(0, 0, World.LOBBY_SPAWN.Z)
		local list = solids(zones[name])
		local land = surfaces(grid(list))
		local open = jumpFlood(land, start.X, start.Y, start.Z)
		local first, firstLand = open, land
		if biome then
			local walled = table.clone(zones[name])
			table.insert(walled, { CanCollide = true, ClassName = "Part", Size = Vector3.new(460, 300, 2), CFrame = roblox.CFrame.new(c.X, 0, c.Z + AREA1) })
			firstLand = surfaces(grid(solids(walled)))
			first = jumpFlood(firstLand, start.X, start.Y, start.Z)
		end
		local how = { chest = {}, memory = {}, lookout = {} }
		local early = 0
		local function visit(kind, p, label)
			check(math.sqrt((p.X - c.X) ^ 2 + (p.Z - c.Z) ^ 2) < 232, "%s is outside %s", label, name)
			local way = wayTo(land, open, p)
			if check(way, "nobody can reach %s (%.0f, %.0f, %.0f)", label, p.X - c.X, p.Y - c.Y, p.Z - c.Z) then how[kind][way] = (how[kind][way] or 0) + 1 end
			if near(firstLand, p, 5, 5, 1.5, function(i, j, top) local s = first[firstLand.key(i, j)] return s and s[top] end) and kind ~= "lookout" then early += 1 end
		end

		-- chests
		local chests, high, plain = tagged("ChestSpot", nil, nil, name), 0, 0
		check(#chests >= 9, "%s has %d chest places, want 9", name, #chests)
		for _, a in chests do
			if check(a:IsA("Attachment"), "ChestSpot tag on a %s", a.ClassName) then
				local cf = a.Parent.CFrame * a.CFrame
				local p = cf.Position
				local label = name .. "." .. a.Name
				check(near(land, p, 1.5, 0.7, 0.7, function() return true end), "%s does not stand on the ground (%.0f, %.1f, %.0f)", label, p.X - c.X, p.Y - c.Y, p.Z - c.Z)
				visit("chest", p, label)
				if p.Y > c.Y + 5 then high += 1 end
				if not biome and (p - Vector3.new(World.LOBBY_SPAWN.X, 0, World.LOBBY_SPAWN.Z)).Magnitude < 60 and p.Z < World.LOBBY_SPAWN.Z then plain += 1 end
			end
		end
		check(high * 3 >= #chests, "%s has only %d of %d chests up high", name, high, #chests)
		check(biome or plain >= 1, "no chest in sight of the spawn")

		-- memories
		local want, ids = Secrets.FRAGMENTS[id], {}
		local memories = tagged("Fragment", nil, nil, name)
		check(#memories == want, "%s has %d memories, want %d", name, #memories, want)
		for _, f in memories do
			local key, p = f:GetAttribute("FragmentId"), f.CFrame.Position
			ids[key or ""] = true
			check(f:IsA("BasePart") and f.Transparency == 1 and not f.CanCollide, "memory %s must be an invisible part", tostring(key))
			for _, s in grid(list)(p.X, p.Z) do check(s[2] < p.Y - 1 or s[1] > p.Y + 1, "memory %s is inside a solid", tostring(key)) end
			visit("memory", p, "memory " .. tostring(key))
		end
		for n = 1, want do check(ids[id .. n], "memory %s%d missing", id, n) end
		check(early >= 2, "%s: only %d finds with a plain jump in the first area", name, early)

		-- lookouts
		local views, named = tagged("Vista", nil, nil, name), {}
		check(#views == 2, "%s has %d lookouts, want 2", name, #views)
		for _, v in views do
			local key = v:GetAttribute("Name")
			check(key and Locale[key] and not named[key], "lookout %s has no name of its own", tostring(key))
			named[key or ""] = true
			visit("lookout", v.CFrame.Position, tostring(key))
		end

		-- the landmark, in sight of the arrival
		local mark
		for _, d in map[name]:GetDescendants() do if d:HasTag("MeshProp") and d:GetAttribute("Mesh") == landmark and (not mark or d:GetAttribute("MeshScale") < mark:GetAttribute("MeshScale")) then mark = d end end
		if check(mark, "%s has no %s", name, landmark) then
			local tall = Props.height(landmark, mark:GetAttribute("MeshScale"))
			local eye, to = start + Vector3.new(0, 5.5, 0), mark.PrimaryPart.CFrame.Position + Vector3.new(0, tall * 0.7, 0)
			local way = to - eye
			local column = grid(list)
			for s = 4, way.Magnitude - tall * 0.6, 2 do
				local p = eye + way.Unit * s
				local hit = false
				for _, q in column(p.X, p.Z) do hit = hit or (q[1] < p.Y and q[2] > p.Y) end
				if not check(not hit, "%s: something hides the landmark at (%.0f, %.0f, %.0f)", name, p.X - c.X, p.Y - c.Y, p.Z - c.Z) then break end
			end
		end

		-- the race
		local race = Trials.byId[id]
		if race then
			local altars, rings = tagged("TrialAltar", "TrialId", id, name), tagged("TrialRing", "TrialId", id, name)
			if check(#altars == 1 and altars[1].PrimaryPart, "%s needs one trial altar", name) and check(#rings >= 9 and #rings <= 12, "%s has %d rings, want 9 to 12", name, #rings) then
				local last = altars[1].PrimaryPart.CFrame.Position
				check((last - start).Magnitude < 40, "%s: the altar is %.0f studs from the arrival", name, (last - start).Magnitude)
				table.sort(rings, function(a, b) return a:GetAttribute("Order") < b:GetAttribute("Order") end)
				local length = 0
				for k, r in rings do
					local p = r.CFrame.Position
					local step = (p - last).Magnitude
					check(r:GetAttribute("Order") == k, "%s: ring %d is out of order", name, k)
					check(step >= 18 and step <= 72, "%s: ring %d is %.0f studs from the one before", name, k, step)
					check(p.Z - c.Z > AREA1 + 5, "%s: ring %d is behind the first wall", name, k)
					check(near(firstLand, p, 5, 9, 1, function(i, j, top) local s = first[firstLand.key(i, j)] return s and s[top] end), "%s: ring %d cannot be reached with a plain jump (%.0f, %.0f, %.0f)", name, k, p.X - c.X, p.Y - c.Y, p.Z - c.Z)
					for _, s in grid(list)(p.X, p.Z) do check(s[2] < p.Y - 1 or s[1] > p.Y + 1, "%s: ring %d at %.0f is blocked (%.0f to %.0f)", name, k, p.Y - c.Y, s[1] - c.Y, s[2] - c.Y) end
					length += step
					last = p
				end
				local share = length / PACE / race.times[3]
				check(share > 0.85 and share < 1.25, "%s: the course takes %.0f%% of the gold time at a plain run", name, share * 100)
				note("%s trial: %d rings, %.0f studs, about %.0f s (gold %d s)", name, #rings, length, length / PACE, race.times[3])
			end
		end
		local text = {}
		for kind, ways in how do table.insert(text, `{kind} {ways.jump or 0}+{ways.leap or 0}+{ways.glide or 0}`) end
		table.sort(text)
		note("%s: %s (plain jump + double jump or dash + glide), %d of %d chests up high, %d finds for beginners", name, table.concat(text, ", "), high, #chests, early)
	end
end
