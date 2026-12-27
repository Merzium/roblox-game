-- Terraced floating land from a height function: grass caps, bodies, overhanging lips, faceted cliff columns, hanging underside.
local B = require("./brick")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at, C = B.part, B.model, B.at, B.C
local T = {}

-- Greedy rectangles over an nx * nz grid. key(i, j) -> any | nil. fn(i0, j0, i1, j1, key), inclusive.
function T.rects(nx, nz, key, maxW, maxH, fn)
	local done = table.create(nx * nz, false)
	for j = 0, nz - 1 do
		for i = 0, nx - 1 do
			local k = key(i, j)
			if k ~= nil and not done[j * nx + i + 1] then
				local i1 = i
				while i1 + 1 < nx and i1 - i + 1 < maxW and not done[j * nx + i1 + 2] and key(i1 + 1, j) == k do i1 += 1 end
				local j1 = j
				while j1 + 1 < nz and j1 - j + 1 < maxH do
					local ok = true
					for x = i, i1 do
						if done[(j1 + 1) * nx + x + 1] or key(x, j1 + 1) ~= k then ok = false break end
					end
					if not ok then break end
					j1 += 1
				end
				for y = j, j1 do for x = i, i1 do done[y * nx + x + 1] = true end end
				fn(i, j, i1, j1, k)
			end
		end
	end
end

-- spec: name, center Vector3, half (or halfX/halfZ), cell, height(x, z) -> studs | nil (local coords), cap = {colors} | fn(x, z, h) -> color,
--       lip = color | fn(h, x, z), dirt = {2 colors}, rock = {..}, deep = {..}, seed, coarse (underside cell), depth (max), noEdge(x, z) -> bool, body (depth of the solid slab)
function T.land(parent, s)
	local r = B.rng(s.seed or 1)
	local root = model(parent, s.name or "Land")
	local caps, bodies, edges, under = model(root, "Caps"), model(root, "Bodies"), model(root, "Cliffs"), model(root, "Underside")
	local cell, hx, hz = s.cell, s.halfX or s.half, s.halfZ or s.half
	local nx, nz = math.floor(hx * 2 / cell + 0.5), math.floor(hz * 2 / cell + 0.5)
	local ox, oy, oz = s.center.X, s.center.Y, s.center.Z
	local x0, z0 = -nx * cell / 2, -nz * cell / 2
	local H, K, colors, bodyDepth = {}, {}, {}, s.body or 12
	local rock, deep, dirt = s.rock or C.rock, s.deep or C.deep, s.dirt or { C.dirt, C.dirt2 }
	for j = 0, nz - 1 do
		for i = 0, nx - 1 do
			local x, z = x0 + (i + 0.5) * cell, z0 + (j + 0.5) * cell
			local h = s.height(x, z)
			H[j * nx + i + 1] = h or false
			if h then
				local c
				if type(s.cap) == "function" then c = s.cap(x, z, h) else
					local n = B.noise(x, z, cell * 5, (s.seed or 1) + 7)
					c = s.cap[if n > 0.35 then 3 elseif n < -0.3 then 2 else 1]
				end
				local id = c:ToHex()
				colors[id] = c
				K[j * nx + i + 1] = string.format("%g|%s", h, id)
			end
		end
	end
	-- Two smoothing passes: a cell that sticks out alone joins its neighbours (cleaner cliffs, fewer parts).
	for _ = 1, 4 do
		for j = 1, nz - 2 do for i = 1, nx - 2 do
			local h, count = H[j * nx + i + 1], {}
			for _, d in { 1, -1, nx, -nx } do local v = H[j * nx + i + 1 + d] count[v] = (count[v] or 0) + 1 end
			for v, c in count do
				if c >= 3 and v ~= h and (not s.keep or not s.keep(x0 + (i + 0.5) * cell, z0 + (j + 0.5) * cell)) then
					H[j * nx + i + 1] = v
					for _, d in { 1, -1, nx, -nx } do if H[j * nx + i + 1 + d] == v then K[j * nx + i + 1] = if v then K[j * nx + i + 1 + d] else nil end end
				end
			end
		end end
	end
	local function get(i, j)
		if i < 0 or j < 0 or i >= nx or j >= nz then return nil end
		return H[j * nx + i + 1] or nil
	end
	local lowest = 0
	for _, h in H do if h then lowest = math.min(lowest, h) end end
	local capT = s.capThick or 2
	T.rects(nx, nz, function(i, j) return K[j * nx + i + 1] end, 40, 40, function(i, j, i1, j1, k)
		local h, id = string.match(k, "^(.-)|(.+)$")
		h = tonumber(h)
		local w, d = (i1 - i + 1) * cell, (j1 - j + 1) * cell
		part(caps, "Cap", w, capT, d, at(ox + x0 + i * cell + w / 2, oy + h - capT / 2, oz + z0 + j * cell + d / 2), colors[id], { pat = "S", shadow = false })
	end)
	local bottom = lowest - bodyDepth
	T.rects(nx, nz, get, 60, 60, function(i, j, i1, j1, h)
		local w, d = (i1 - i + 1) * cell, (j1 - j + 1) * cell
		local X, Z = ox + x0 + i * cell + w / 2, oz + z0 + j * cell + d / 2
		part(bodies, "Body", w, h - capT - bottom, d, at(X, oy + (h - capT + bottom) / 2, Z), if h > 1 then rock[2] else dirt[1])
	end)

	-- Edge runs: dir 1 = +x, 2 = -x, 3 = +z, 4 = -z (outward from the high side)
	local lip = s.lip or C.lip
	local function edge(dir, line, a, b, hi, lo)
		local along = dir >= 3
		local out = if dir % 2 == 1 then 1 else -1
		local plane = (if along then z0 else x0) + line * cell
		local pos = (if along then x0 else z0) + a * cell
		local stop = (if along then x0 else z0) + b * cell
		local function place(name, len, ht, thick, mid, y, off, color, o, yaw)
			local px, pz = mid, plane + out * off
			if not along then px, pz = pz, px end
			local cf = at(ox + px, oy + y, oz + pz, (if along then 0 else 90) + (yaw or 0))
			return part(edges, name, len, ht, thick, cf, color, o)
		end
		local drop = if lo then hi - lo else 99
		if drop < 0.9 then return end
		while pos < stop - 0.01 do
			local len = math.min(stop - pos, r.f(3, 5) * math.max(cell, 12))
			if stop - pos - len < cell * 0.6 then len = stop - pos end
			local mid = pos + len / 2
			local mx, mz = if along then mid else plane, if along then plane else mid
			if not (s.noEdge and s.noEdge(mx, mz, hi, lo)) and not (lo and hi > 0 and r.f() < 0.42) then -- bare stretches keep ledges irregular
				local o1 = r.f(0.5, 1.3)
				local lt = math.min(r.f(1.5, 2.6), drop * 0.8)
				local col = if type(lip) == "function" then lip(hi, mx, mz) else lip
				place("Lip", len, lt, o1 + 0.9, mid, hi + (if along then 0.12 else 0.2) - lt / 2, (o1 - 0.9) / 2, col, { pat = "S", shadow = false })
				if drop >= 3 then
					local p2 = pos
					while p2 < pos + len - 1 do
						local w = pos + len - p2 -- low ledges get one block per lip, tall cliffs a row of columns
						if drop > 6 then w = math.min(r.f(8, 15) * (s.chunk or 1), w) end
						local dpt = r.f(2.4, 4.2) * (if lo then 0.8 else 1.3) * math.min(s.chunk or 1, 1.4)
						local top = hi - lt - r.f(-0.3, if lo then drop * 0.35 else 3)
						local bot = if lo then lo - 0.6 else -r.f(9, 24) * (s.hang or 1)
						if top - bot > 1.5 and r.f() > (if lo then 0.68 else 0.3) then -- the body behind is rock too: gaps read as relief
							local tone = if lo then r.pick(rock) else (if r.f() < 0.4 then r.pick(dirt) else r.pick(rock))
							place("Rock", w + 0.8, top - bot, dpt, p2 + w / 2, (top + bot) / 2, dpt * r.f(0.05, 0.3), tone, { pat = "R", deco = lo ~= nil and drop < 5, shadow = lo ~= nil }, r.pick({ 0, 15, -15, 0 }))
						end
						p2 += w
					end
				end
			end
			pos += len
		end
	end
	for _, d in { { 1, 1, 0 }, { 2, -1, 0 }, { 3, 0, 1 }, { 4, 0, -1 } } do
		local dir, dx, dz = d[1], d[2], d[3]
		local outer, inner = if dx ~= 0 then nx else nz, if dx ~= 0 then nz else nx
		for l = 0, outer - 1 do
			local runStart, hi0, lo0
			for k = 0, inner do
				local i, j = if dx ~= 0 then l else k, if dx ~= 0 then k else l
				local hi, lo = nil, nil
				if k < inner then
					hi = get(i, j)
					lo = get(i + dx, j + dz)
					if hi and lo and lo >= hi then hi = nil end
				end
				if hi ~= hi0 or lo ~= lo0 then
					if hi0 then edge(dir, l + (if dx + dz > 0 then 1 else 0), runStart, k, hi0, lo0) end
					runStart, hi0, lo0 = k, hi, lo
				end
			end
		end
	end

	-- Underside: hanging faceted columns, deeper towards the middle.
	local cc = s.coarse or 26
	local mx, mz = math.ceil(hx * 2 / cc), math.ceil(hz * 2 / cc)
	local function solid(i, j)
		return s.height((i + 0.5) * cc - mx * cc / 2, (j + 0.5) * cc - mz * cc / 2) ~= nil
	end
	for j = 0, mz - 1 do
		for i = 0, mx - 1 do
			if solid(i, j) then
				local dist = 99
				for a = -4, mx + 3 do for b = -4, mz + 3 do
					if (a < 0 or b < 0 or a >= mx or b >= mz or not solid(a, b)) then dist = math.min(dist, math.sqrt((a - i) ^ 2 + (b - j) ^ 2)) end
				end end
				local depth = math.min(8 + dist * (s.slope or 13), s.depth or 70) * r.f(0.8, 1.25)
				local X, Z = ox + (i + 0.5) * cc - mx * cc / 2, oz + (j + 0.5) * cc - mz * cc / 2
				local yaw = r.i(-2, 3) * 15
				local top = bottom + 3
				local big = 1.12
				if dist < 1.5 then -- rim blocks shrink and slide inwards so they never show a shelf from above
					big = 0.9
					local L = math.max(1, math.sqrt((X - ox) ^ 2 + (Z - oz) ^ 2))
					X, Z = X - (X - ox) / L * cc * 0.2, Z - (Z - oz) / L * cc * 0.2
				end
				part(under, "Hang", cc * big, depth * 0.6, cc * big, at(X, oy + top - depth * 0.3, Z, yaw), r.pick(rock), { pat = "R", shadow = false })
				part(under, "Hang", cc * big * 0.72, depth, cc * big * 0.72, at(X, oy + top - depth * 0.5, Z, yaw + 30), r.pick(deep), { pat = "R", shadow = false })
				if dist > 2 then part(under, "Hang", cc * 0.45, depth * 0.5, cc * 0.45, at(X, oy + top - depth * 1.2, Z, yaw + 15), r.pick(deep), { pat = "R", shadow = false }) end
			end
		end
	end

	local land = { model = root }
	-- One slab per merged rectangle of cells at the given level (water, ice, lava). top/thick relative to the land's Y 0.
	function land.fill(target, level, name, top, thick, color, o)
		T.rects(nx, nz, function(i, j) return if H[j * nx + i + 1] == level then 1 else nil end, 60, 60, function(i, j, i1, j1)
			local w, d = (i1 - i + 1) * cell, (j1 - j + 1) * cell
			part(target, name, w, thick, d, at(ox + x0 + i * cell + w / 2, oy + top - thick / 2, oz + z0 + j * cell + d / 2), color, o)
		end)
	end
	-- World-space ground height at world x, z.
	function land.y(x, z)
		local i, j = math.floor((x - ox - x0) / cell), math.floor((z - oz - z0) / cell)
		local h = get(i, j)
		return if h then oy + h else nil
	end
	-- True when every cell within rad is at the same height (safe spot for a prop).
	function land.flat(x, z, rad)
		local y = land.y(x, z)
		if not y then return false end
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 0.7, 0.7 }, { -0.7, 0.7 }, { 0.7, -0.7 }, { -0.7, -0.7 } } do
			if land.y(x + d[1] * rad, z + d[2] * rad) ~= y then return false end
		end
		return true
	end
	if require("@lune/process").env.HEIGHTS and s.half and s.half > 200 then
		for z = -210, 210, 14 do
			local row = string.format("%5d ", z)
			for x = -210, 210, 14 do local y = land.y(ox + x, oz + z) row ..= if y then string.format("%4d", y - oy) else "   ." end
			print(row)
		end
	end
	return land
end

-- Stairs climbing along cf's look direction (-Z). cf = bottom front centre at the low ground.
function T.stairs(parent, cf, width, rise, color, opts)
	opts = opts or {}
	local m = model(parent, "Stairs")
	local n = math.max(1, math.ceil(rise / 1.05))
	local h, run = rise / n, opts.run or 1.7
	for k = 1, n do
		local len = (n - k + 1) * run + 1
		part(m, "Step" .. k, width - k * 0.08, h * k + 0.5 - k * 0.002, len, cf * CFrame.new(0, (h * k - 0.5) / 2, -((k - 1) * run + len / 2)), if k % 2 == 0 then opts.color2 or color else color, { pat = "S" })
	end
	if opts.cheeks ~= false then
		for _, sx in { -1, 1 } do
			local len = n * run + 1.2
			part(m, "Cheek", 1.6, rise * 0.5 + 1.2, len * 0.55, cf * CFrame.new(sx * (width / 2 + 0.6), (rise * 0.5 + 0.2) / 2, -len * 0.27 + 0.5), opts.cheek or C.curb, { pat = "W" })
			part(m, "Cheek", 1.7, rise + 1.4, len * 0.5, cf * CFrame.new(sx * (width / 2 + 0.6), (rise + 0.4) / 2, -len * 0.75 + 0.5), opts.cheek or C.curb, { pat = "W" })
		end
	end
	return m, n * run
end

-- Worn track of overlapping slabs along a polyline of {x, z}. Climbs level changes with stairs.
-- opts: colors, thick, edge = {colors} loose stones, stair colors, y(x, z)
function T.path(parent, name, pts, width, yAt, r, opts)
	opts = opts or {}
	local m = model(parent, name)
	local colors = opts.colors or { C.path, C.path2 }
	local samples = {}
	for k = 1, #pts - 1 do
		local a, b = pts[k], pts[k + 1]
		local d = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		local n = math.max(1, math.floor(d / 1 + 0.5))
		for q = (if k == 1 then 0 else 1), n do table.insert(samples, { a[1] + (b[1] - a[1]) * q / n, a[2] + (b[2] - a[2]) * q / n, k }) end
	end
	local count = 0
	local function slab(i, j)
		local a, b = samples[i], samples[j]
		local y = yAt(a[1], a[2])
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local len = math.sqrt(dx * dx + dz * dz)
		if len < 0.5 or not y then return end
		count += 1
		local w = width + r.f(-1.2, 1.2)
		local side = r.f(-0.5, 0.5)
		local cf = CFrame.lookAt(Vector3.new(a[1], 0, a[2]), Vector3.new(b[1], 0, b[2]))
		local top = 0.22 + (count % 3) * 0.05
		cf = cf + Vector3.new((a[1] + b[1]) / 2 - a[1], y + top - 0.4, (a[2] + b[2]) / 2 - a[2])
		part(m, "Slab", w, 0.8, len + 1.6, cf * CFrame.new(side, 0, 0), colors[count % #colors + 1], { pat = "U", shadow = false })
		if opts.edge and count % 3 == 0 then
			local sx = r.pick({ -1, 1 })
			local e = r.f(1.4, 2.6)
			part(m, "EdgeStone", e, 0.9, e * 0.8, cf * CFrame.new(sx * (w / 2 + 0.4), 0.2, r.f(-len / 3, len / 3)) * CFrame.Angles(0, math.rad(r.yaw()), 0), r.pick(opts.edge), { pat = "R", deco = true })
		end
	end
	local i, seg = 1, opts.seg or 9
	while i < #samples do
		local y = yAt(samples[i][1], samples[i][2])
		local j = i
		while j < #samples and j - i < seg do
			local y2 = yAt(samples[j + 1][1], samples[j + 1][2])
			if y2 ~= y then break end
			if samples[j + 1][3] ~= samples[i][3] and j - i > 2 then break end
			j += 1
		end
		if j > i then slab(i, j) end
		if j < #samples then
			local a, b = samples[j], samples[j + 1]
			local ya, yb = yAt(a[1], a[2]), yAt(b[1], b[2])
			if ya ~= yb then j += 1 end
			if ya and yb and math.abs(yb - ya) >= 0.9 then
				local hi, lo = if yb > ya then b else a, if yb > ya then a else b
				local yl, yh = math.min(ya, yb), math.max(ya, yb)
				local dir = Vector3.new(hi[1] - lo[1], 0, hi[2] - lo[2]).Unit
				local n = math.max(1, math.ceil((yh - yl) / 1.05))
				local run = n * 1.7
				local face = Vector3.new((hi[1] + lo[1]) / 2, yl, (hi[2] + lo[2]) / 2) - dir * (run + (opts.overhang or 1.6)) + Vector3.new(0, 0.002, 0)
				T.stairs(m, CFrame.lookAt(face, face + dir), width + 0.5, yh - yl + 0.22, opts.step or C.stone, { color2 = opts.step2 or C.pave[2], cheek = opts.cheek })
			end
		end
		i = j
	end
	return m
end

return T
