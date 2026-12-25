-- Finds visible faces that share a plane and overlap (they flicker), and grows the smaller part until none do.
-- Faces are bucketed by plane, so only candidates that can actually fight are compared.
local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local EPS, AREA, STEP = 0.004, 0.25, 0.016

local M = {}
local BOX = {
	{ 1, { { 1, -1, -1 }, { 1, 1, -1 }, { 1, 1, 1 }, { 1, -1, 1 } } }, { 1, { { -1, -1, -1 }, { -1, -1, 1 }, { -1, 1, 1 }, { -1, 1, -1 } } },
	{ 2, { { -1, 1, -1 }, { -1, 1, 1 }, { 1, 1, 1 }, { 1, 1, -1 } } }, { 2, { { -1, -1, -1 }, { 1, -1, -1 }, { 1, -1, 1 }, { -1, -1, 1 } } },
	{ 3, { { -1, -1, 1 }, { 1, -1, 1 }, { 1, 1, 1 }, { -1, 1, 1 } } }, { 3, { { -1, -1, -1 }, { -1, 1, -1 }, { 1, 1, -1 }, { 1, -1, -1 } } },
}
local WEDGE = {
	{ 1, { { 1, -1, -1 }, { 1, 1, 1 }, { 1, -1, 1 } } }, { 1, { { -1, -1, -1 }, { -1, -1, 1 }, { -1, 1, 1 } } },
	{ 2, { { -1, -1, -1 }, { 1, -1, -1 }, { 1, -1, 1 }, { -1, -1, 1 } } }, { 3, { { -1, -1, 1 }, { 1, -1, 1 }, { 1, 1, 1 }, { -1, 1, 1 } } },
	{ 2, { { -1, -1, -1 }, { -1, 1, 1 }, { 1, 1, 1 }, { 1, -1, -1 } } },
}
local CORNER = { { 2, BOX[4][2] } } -- slopes of pyramids never share a plane with a neighbour's by accident

local function clipArea(a, b, n) -- area of the overlap of two convex polygons in the same plane
	local poly = a
	for i = 1, #b do
		local p, q = b[i], b[i % #b + 1]
		local inward = n:Cross(q - p)
		if inward:Dot(b[(i + 1) % #b + 1] - p) < 0 then inward = -inward end
		local out = {}
		for k = 1, #poly do
			local c, d = poly[k], poly[k % #poly + 1]
			local dc, dd = inward:Dot(c - p), inward:Dot(d - p)
			if dc >= 0 then table.insert(out, c) end
			if (dc < 0) ~= (dd < 0) then table.insert(out, c + (d - c) * (dc / (dc - dd))) end
		end
		poly = out
		if #poly < 3 then return 0 end
	end
	local sum = Vector3.new(0, 0, 0)
	for k = 2, #poly - 1 do sum += (poly[k] - poly[1]):Cross(poly[k + 1] - poly[1]) end
	return sum.Magnitude / 2
end

function M.sweep(parts)
	local buckets, faces = {}, {}
	for _, p in parts do
		local class = p.ClassName
		if p.Transparency < 0.95 and not (class == "Part" and p.Shape.Name ~= "Block") then
			local cf, h = p.CFrame, p.Size / 2
			for _, f in if class == "WedgePart" then WEDGE elseif class == "CornerWedgePart" then CORNER else BOX do
				local v, lo, hi = {}, Vector3.new(1, 1, 1) * 1e9, Vector3.new(1, 1, 1) * -1e9
				for k, s in f[2] do
					v[k] = cf * Vector3.new(s[1] * h.X, s[2] * h.Y, s[3] * h.Z)
					lo, hi = lo:Min(v[k]), hi:Max(v[k])
				end
				local n = (v[2] - v[1]):Cross(v[3] - v[1]).Unit
				local mid = (lo + hi) / 2
				if n:Dot(mid - cf.Position) < 0 then n = -n end
				local face = { p = p, axis = f[1], v = v, n = n, d = n:Dot(v[1]), lo = lo, hi = hi, size = (hi - lo).Magnitude }
				-- the offset is measured near the part, so far-away zones keep full precision
				local slot = math.floor(face.d / 0.02 + 0.5)
				table.insert(faces, face)
				for o = -1, 1 do
					local key = string.format("%d,%d,%d,%d", math.floor(n.X * 200 + 0.5), math.floor(n.Y * 200 + 0.5), math.floor(n.Z * 200 + 0.5), slot + o)
					if o == 0 then face.key = key end
					local b = buckets[key]
					if not b then b = {} buckets[key] = b end
					table.insert(b, face)
				end
			end
		end
	end
	local hits, seen = {}, {}
	for _, a in faces do
		for _, b in buckets[a.key] do
			if a ~= b and a.p ~= b.p and a.lo.X < b.hi.X and b.lo.X < a.hi.X + 0.001 and a.lo.Z < b.hi.Z + 0.001 and b.lo.Z < a.hi.Z + 0.001 and a.lo.Y < b.hi.Y + 0.001 and b.lo.Y < a.hi.Y + 0.001
				and not (seen[b] and seen[b][a]) and a.n:Dot(b.n) > 0.99999 and math.abs(a.n:Dot(b.v[1] - a.v[1])) < EPS and clipArea(a.v, b.v, a.n) > AREA then
				seen[a] = seen[a] or {}
				seen[a][b] = true
				table.insert(hits, { a, b })
			end
		end
	end
	return hits
end

-- Grows the smaller part of each hit on the shared axis. Returns the hits left after the last pass.
function M.fix(parts)
	local first, hits
	for pass = 1, 14 do
		hits = M.sweep(parts)
		first = first or #hits
		if #hits == 0 then break end
		local grown = {}
		for k, h in hits do
			local f = if h[1].size < h[2].size or (h[1].size == h[2].size and k % 2 == 0) then h[1] else h[2]
			if not (grown[f.p] and grown[f.p][f.axis]) then
				grown[f.p] = grown[f.p] or {}
				grown[f.p][f.axis] = true
				local by = STEP * (1 + (k + pass) % 3)
				f.p.Size += Vector3.new(if f.axis == 1 then by else 0, if f.axis == 2 then by else 0, if f.axis == 3 then by else 0)
			end
		end
	end
	return first, hits
end

function M.parts(root)
	local list = {}
	for _, d in root:GetDescendants() do if d:IsA("BasePart") then table.insert(list, d) end end
	return list
end

return M
