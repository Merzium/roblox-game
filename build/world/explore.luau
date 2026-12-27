-- What makes a zone worth exploring: chest places, memories, lookouts, races, floating rocks, caves behind falling light, climbing towers.
-- Measures that matter: a jump clears 6.5 studs, a double jump 13, a dash 26; gliding loses 1 stud of height every 1.5 studs of ground.
local B = require("../lib/brick")
local N = require("../lib/nature")
local P = require("../lib/props")
local roblox = require("@lune/roblox")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local part, model, at = B.part, B.model, B.at
local X = {}

-- A place for a chest standing on y, its front turned to yaw (0 = -Z).
function X.chest(parent, x, y, z, yaw)
	local host = parent:FindFirstChild("ChestSpots") or B.ghost(parent, "ChestSpots", 1, 1, 1, at(x, y, z))
	local spot = roblox.Instance.new("Attachment")
	spot.Name = "Chest_" .. #host:GetChildren() + 1
	spot.CFrame = host.CFrame:ToObjectSpace(at(x, y, z, yaw or 0))
	spot:AddTag("ChestSpot")
	spot.Parent = host
end

-- A memory floating over the floor at y.
function X.fragment(parent, id, x, y, z)
	local folder = parent:FindFirstChild("Fragments") or model(parent, "Fragments", "Folder")
	return B.ghost(folder, "Fragment", 2.4, 2.4, 2.4, at(x, y + 2.6, z), { tag = "Fragment", attr = { FragmentId = id } })
end

-- A lookout: a round floor with a lamp, so that it is also seen from below. key = Locale key of its name.
function X.vista(parent, key, x, y, z, o)
	local m = model(parent, "Lookout")
	N.oct(m, "Floor", at(x, y + 0.3, z), 9, 0.7, o.stone, { pat = "S" })
	if o.lamp then P.put(m, o.lamp, x - 3.4, y + 0.6, z + 2.4, 0, 0.8, { light = { o.glow, 22, 1.3 } }) end
	return B.ghost(m, "View", 9, 7, 9, at(x, y + 4, z), { tag = "Vista", attr = { Name = key } })
end

-- The altar and its rings. points = { x, y (floor), z } in order; every ring looks along the way through it.
function X.trial(parent, id, altar, points)
	local m = model(parent, "Trial", "Folder")
	local a = P.place(m, "TrialAltar", altar, 1, { streaming = "Persistent" })
	a:SetAttribute("TrialId", id)
	a:AddTag("TrialAltar")
	local from = altar.Position
	for k, p in points do
		local here = Vector3.new(p[1], p[2] + 5.4, p[3])
		local nxt = points[k + 1]
		local way = here - Vector3.new(from.X, here.Y, from.Z)
		way = way.Unit
		if nxt then way += (Vector3.new(nxt[1], here.Y, nxt[3]) - here).Unit end
		B.ghost(m, "TrialRing", 14, 14, 1, CFrame.lookAt(here, here + way), { tag = "TrialRing", attr = { TrialId = id, Order = k } })
		from = here
	end
end

-- A floating rock with a flat top at y, w wide. Returns y.
function X.drift(parent, x, y, z, w, o)
	local m = model(parent, "DriftRock")
	local yaw = (x * 7 + z * 3) // 1 % 6 * 15
	m.PrimaryPart = part(m, "Cap", w, 1.4, w * 0.8, at(x, y - 0.7, z, yaw), o.cap, { pat = "S" })
	part(m, "Cap", w * 0.76, 1.3, w, at(x, y - 0.72, z, yaw), o.cap, { pat = "S" })
	part(m, "Rock", w * 0.72, w * 0.5, w * 0.7, at(x, y - 1.2 - w * 0.25, z, yaw + 30), o.rock[1], { pat = "R" })
	part(m, "Rock", w * 0.36, w * 0.8, w * 0.36, at(x, y - 1.2 - w * 0.4, z, yaw + 60), o.rock[2], { pat = "R", deco = true })
	return y
end
-- Several of them: { x, y, z, w }.
function X.drifts(parent, list, o) for _, q in list do X.drift(parent, q[1], q[2], q[3], q[4], o) end end

-- A cave: rock on three sides, a roof to stand on and a curtain of falling light over the mouth (players walk through it).
-- cf = ground centre of the mouth, looking out (-Z). w, h = inside; d = depth. Returns the CFrame of the middle of its floor.
function X.hollow(parent, cf, w, h, d, r, o)
	local m = model(parent, "Hollow", "Model", "Atomic")
	for _, s in { -1, 1 } do
		part(m, "Side", 5, h + 2, d + 4, cf * at(s * (w / 2 + 2.3), h / 2 + 1, d / 2, s * 4), o.rock[1], { pat = "R" })
		part(m, "Boulder", 7, h * 0.5, 6, cf * at(s * (w / 2 + 4), h * 0.25, 0.4, s * 30), o.rock[2], { pat = "R" })
	end
	part(m, "Back", w + 6, h + 2.4, 5, cf * CFrame.new(0, h / 2 + 1.2, d + 2.4), o.rock[2], { pat = "R" })
	part(m, "Roof", w + 9, 3, d + 5, cf * CFrame.new(0, h + 1.7, d / 2 + 0.6), o.rock[1], { pat = "R" })
	part(m, "RoofCap", w + 10.4, 1.2, d + 6, cf * CFrame.new(0, h + 3.5, d / 2 + 0.6), o.cap, { pat = "S" })
	N.waterfall(m, cf * CFrame.new(0, h + 1.2, -2.4), w + 1, h + 1.4, r, { color = o.fall, streaks = 5, foam = o.foam })
	local glow = part(m, "Seam", w * 0.7, 0.6, 0.6, cf * CFrame.new(0, h * 0.75, d - 0.3), o.glow, { neon = true, deco = true })
	B.light(glow, o.glow, 24, 1.6)
	return cf * CFrame.new(0, 0, d * 0.55)
end

-- A broken tower climbed by jumping from block to block (steps of 5.6). Returns the height of its top above cf.
function X.tower(parent, cf, w, steps, o)
	local m = model(parent, "BrokenTower")
	local h = steps * 5.6
	part(m, "Shaft", w, h, w, cf * CFrame.new(0, h / 2, 0), o.stone, { pat = "U" })
	part(m, "Foot", w + 2.6, 2.4, w + 2.6, cf * CFrame.new(0, 1.2, 0), o.stoneD, { pat = "U" })
	part(m, "Band", w + 1, 1, w + 1, cf * CFrame.new(0, h * 0.62, 0), o.stoneD, { deco = true })
	part(m, "Crown", w + 2, 1.6, w + 2, cf * CFrame.new(0, h - 0.76, 0), o.stoneD, { pat = "S" })
	for k = 1, steps - 1 do -- one ledge on each side, going round
		part(m, "Ledge", w * 0.62, 1.6, 5.4, cf * CFrame.Angles(0, math.rad(k * 90), 0) * CFrame.new(w * 0.12, k * 5.6 - 0.8, -w / 2 - 2.4), if k % 2 == 0 then o.stone else o.stoneD, { pat = "S" })
	end
	for k = 0, 3 do part(m, "Window", 1.4, 3.4, 0.4, cf * CFrame.Angles(0, math.rad(k * 90), 0) * CFrame.new(-w * 0.2, h * 0.76, -w / 2 - 0.06), o.glow, { neon = true, deco = true }) end
	return h
end

-- A landmark far behind the edge of the land: a big prop on its own island. Never reached.
function X.horizon(parent, name, x, y, z, k, yaw, r, o)
	N.islet(parent, "Horizon", x, y, z, k * 9, r, { cap = o.cap, rock = o.rock, deep = o.deep }, function(m) P.put(m, name, x, y, z, yaw, k, { ghost = true }) end)
end

return X
