-- Modelling kit for the entities. +X = the entity's right, -Z = front, y 0 = ground.
-- Inside `pair` you model the right side only; the left one is mirrored for you.
-- Everything belongs to a limb; `move` gives that limb a life of its own (Client CreatureController plays it).
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum

local Kit = {}
Kit.__index = Kit
export type V = { number }

local DARK = "2A2238"
local function hex(h: string)
	return Color3.fromRGB(tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16))
end

-- palette: { P = Primary, S = Secondary, A = Accent, G = Glow } as hex
function Kit.new(id: string, palette: { [string]: string })
	local model = Instance.new("Model")
	model.Name = id
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency = "Root", Vector3.new(0.2, 0.2, 0.2), 1
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = true, false, false, false, false
	root.Parent = model
	model.PrimaryPart = root
	for key, role in { P = "Primary", S = "Secondary", A = "Accent", G = "Glow" } do
		model:SetAttribute("Base_" .. role, hex(palette[key]))
	end
	return setmetatable({ model = model, palette = palette, stage = 1, side = 0, limbName = "Body", count = 0 }, Kit)
end

local ROLES = { P = "Primary", S = "Secondary", A = "Accent", G = "Glow", E = "Eye" }

-- Wings and arms ("Wing", "MidWing", "Arm"...) get their own joint on each side; any other limb of a pair is shared.
local function sided(name: string): boolean
	return string.match(name, "Wing$") ~= nil or string.match(name, "Arm$") ~= nil
end

-- Current group of parts. The pivot is where it rotates (neck, shoulder, tail root...).
function Kit:limb(name: string, x: number, y: number, z: number)
	self.mirrored = false
	if self.side ~= 0 then
		if sided(name) then
			self.mirrored = self.side < 0
			name ..= if self.side < 0 then "L" else "R"
			x *= self.side
		else
			x = 0
		end
	end
	self.limbName = name
	self.model:SetAttribute("Pivot_" .. name, Vector3.new(x, y, z))
end
-- Movements of the current limb, "kind,x,y,z,speed,amount,phase;...":
--   spin (turns about the axis, `speed` rad/s) · tick (same, in steps of `amount` rad) · sway (`amount` rad to and fro)
--   bob (`amount` studs along the axis) · beat (parts breathe away from the pivot by `amount`) · glitch (jumps, `amount` studs)
--   gaze (turns to whoever is near) · blink (pulls back `amount` studs for a moment)
function Kit:move(spec: string)
	if self.mirrored then
		local out = {}
		for _, one in string.split(spec, ";") do
			local f = string.split(one, ",")
			if #f > 1 then
				for _, i in if f[1] == "bob" or f[1] == "glitch" then { 2 } else { 3, 4 } do
					f[i] = tostring(-(tonumber(f[i]) :: number))
				end
			end
			table.insert(out, table.concat(f, ","))
		end
		spec = table.concat(out, ";")
	end
	self.model:SetAttribute("Move_" .. self.limbName, spec)
end
-- How high it hovers, in shares of its height.
function Kit:float(amount: number)
	self.model:SetAttribute("Float", amount)
end
function Kit:pair(fn)
	local before = self.limbName
	for _, s in { -1, 1 } do
		self.side = s
		fn(s)
		self.limbName = before
	end
	self.side = 0
end
-- Parts created inside fn only exist from this stage on.
function Kit:from(stage: number, fn)
	local before = self.stage
	self.stage = stage
	fn()
	self.stage = before
end

function Kit:frame(pos: V, rot: V?)
	local s = if self.side < 0 then -1 else 1
	local r = rot or { 0, 0, 0 }
	return CFrame.new(pos[1] * s, pos[2], pos[3]) * CFrame.Angles(math.rad(r[1]), math.rad((r[2] or 0) * s), math.rad((r[3] or 0) * s))
end

-- role: "P" | "S" | "A" | "G" | "E", optionally with its own colour: "P:FFAA00"
function Kit:part(class: string, role: string, size, cf, shape, name: string?)
	local r, own = string.sub(role, 1, 1), string.sub(role, 3)
	local p = Instance.new(class)
	p.Name = name or self.limbName
	p.Size, p.CFrame = size, cf
	p.Color = hex(if own ~= "" then own else self.palette[r] or DARK)
	p.Material = if r == "G" then Enum.Material.Neon else Enum.Material.Plastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
	p.CastShadow = r ~= "E" and size.X * size.Y * size.Z > 0.4
	if shape then
		p.Shape = shape
	end
	if self.clear then
		p.Transparency, p.CastShadow = self.clear, false
	end
	p:SetAttribute("Limb", self.limbName)
	p:SetAttribute("Role", ROLES[r])
	p:SetAttribute("MinStage", self.stage)
	p.Parent = self.model
	self.count += 1
	return p
end

function Kit:box(role: string, size: V, pos: V, rot: V?, name: string?)
	return self:part("Part", role, Vector3.new(size[1], size[2], size[3]), self:frame(pos, rot), nil, name)
end
-- Slope rises towards the back (+Z) before rotating.
function Kit:wedge(role: string, size: V, pos: V, rot: V?)
	return self:part("WedgePart", role, Vector3.new(size[1], size[2], size[3]), self:frame(pos, rot))
end
function Kit:ball(role: string, d: number, pos: V, name: string?)
	return self:part("Part", role, Vector3.new(d, d, d), self:frame(pos), Enum.PartType.Ball, name)
end
-- Axis = X before rotating.
function Kit:cyl(role: string, len: number, d: number, pos: V, rot: V?, name: string?)
	return self:part("Part", role, Vector3.new(len, d, d), self:frame(pos, rot), Enum.PartType.Cylinder, name)
end
-- Disc that faces forward.
function Kit:disc(role: string, d: number, pos: V, name: string?, depth: number?)
	return self:part("Part", role, Vector3.new(depth or 0.12, d, d), self:frame(pos) * CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder, name)
end
-- Rounded box: three crossed boxes with a stepped bevel.
function Kit:round(role: string, size: V, pos: V, bevel: number?, rot: V?)
	local x, y, z = size[1], size[2], size[3]
	local b = bevel or 0.5
	local v = math.min(b, y * 0.45)
	self:box(role, { x, y - v, z - b }, pos, rot)
	self:box(role, { x - b, y, z - b }, pos, rot)
	self:box(role, { x - b, y - v, z }, pos, rot)
end
-- Upright triangle seen from the front (ears, spikes, crystals tips). `apex` 0..1 = where the tip is, 1 = outer side.
function Kit:tri(role: string, size: V, pos: V, rot: V?, apex: number?)
	local w, h, d, a = size[1], size[2], size[3], apex or 0.5
	local s = if self.side < 0 then -1 else 1
	local f = self:frame(pos, rot)
	if a > 0.02 then
		self:part("WedgePart", role, Vector3.new(d, h, w * a), f * CFrame.new(s * (w * a - w) / 2, 0, 0) * CFrame.Angles(0, s * math.pi / 2, 0))
	end
	if a < 0.98 then
		self:part("WedgePart", role, Vector3.new(d, h, w * (1 - a)), f * CFrame.new(s * (w * a) / 2, 0, 0) * CFrame.Angles(0, -s * math.pi / 2, 0))
	end
end
-- Boxes along a polyline. `width` = list of thicknesses (one per segment) or a number.
function Kit:chain(role: string | { string }, points: { V }, width: number | { number }, flat: number?)
	local s = if self.side < 0 then -1 else 1
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local from, to = Vector3.new(a[1] * s, a[2], a[3]), Vector3.new(b[1] * s, b[2], b[3])
		local w = if type(width) == "table" then width[i] else width
		local up = if math.abs((to - from).Unit.Y) > 0.98 then Vector3.new(0, 0, 1) else Vector3.new(0, 1, 0)
		self:part(
			"Part",
			if type(role) == "table" then role[i] else role,
			Vector3.new(w, w * (flat or 1), (to - from).Magnitude + w * 0.35),
			CFrame.lookAt((from + to) / 2, to, up)
		)
	end
end

-- Thin parts inside fn are see-through.
function Kit:glass(clear: number, fn)
	self.clear = clear
	fn()
	self.clear = nil
end

-- A tapering blade from its base to its tip: feathers, horns, claws, flames, rays.
function Kit:blade(role: string, from: V, to: V, width: number, thick: number?, up: V?)
	local s = if self.side < 0 then -1 else 1
	local a, b = Vector3.new(from[1] * s, from[2], from[3]), Vector3.new(to[1] * s, to[2], to[3])
	local u = if up then Vector3.new(up[1] * s, up[2], up[3]) elseif math.abs((b - a).Unit.Y) > 0.95 then Vector3.new(s, 0, 0) else Vector3.new(0, 1, 0)
	return self:part("WedgePart", role, Vector3.new(thick or width * 0.6, width, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b, u))
end

-- Circle of `n` blocks that faces forward before rotating. from/to in degrees leave it broken (0 = right, 90 = top).
function Kit:ring(role: string, r: number, wide: number, deep: number, n: number, pos: V, rot: V?, from: number?, to: number?)
	local f, a, b = self:frame(pos, rot), from or 0, to or 360
	local step = (b - a) / n
	local length = 2 * (r + wide / 2) * math.tan(math.rad(math.abs(step) / 2)) + 0.02
	for i = 0, n - 1 do
		self:part("Part", role, Vector3.new(wide, length, deep), f * CFrame.Angles(0, 0, math.rad(a + step * (i + 0.5))) * CFrame.new(r, 0, 0))
	end
end
-- Blades pointing out of a circle.
function Kit:rays(role: string, r: number, length: number, width: number, n: number, pos: V, rot: V?, first: number?, arc: number?, thick: number?)
	local f = self:frame(pos, rot)
	for i = 0, n - 1 do
		local a = math.rad((first or 0) + (arc or 360) / (if arc then math.max(n - 1, 1) else n) * i)
		local out = f * CFrame.Angles(0, 0, a)
		self:part("WedgePart", role, Vector3.new(thick or 0.2, width, length), out * CFrame.lookAt(Vector3.new(r + length / 2, 0, 0), Vector3.new(r + length, 0, 0), Vector3.new(0, 1, 0)))
	end
end

-- An eye on a stalk of nothing: globe, iris and slit pupil, looking to -Z before rotating.
function Kit:eye(d: number, pos: V, iris: string, rot: V?, white: string?)
	local f = self:frame(pos, rot)
	self:part("Part", "E:" .. (white or "F6EFE2"), Vector3.new(d, d, d), f, Enum.PartType.Ball, "Globe")
	self:part("Part", "E:" .. iris, Vector3.new(d * 0.22, d * 0.62, d * 0.62), f * CFrame.new(0, 0, -d * 0.42) * CFrame.Angles(0, math.pi / 2, 0), Enum.PartType.Cylinder, "Iris")
	self:part("Part", "E:0B0812", Vector3.new(d * 0.16, d * 0.44, d * 0.1), f * CFrame.new(0, 0, -d * 0.53), nil, "Pupil")
end
-- A slanted slit of light.
function Kit:slit(role: string, w: number, h: number, pos: V, tilt: number?)
	return self:box(role, { w, h, 0.12 }, pos, { 0, 0, tilt or 0 })
end

-- Robe: slabs { y, width, depth } from the top down, each reaching the next one.
function Kit:robe(role: string, levels: { V }, last: number)
	for i, l in levels do
		local below = if levels[i + 1] then levels[i + 1][1] else last
		self:box(if i % 2 == 0 and self.palette.R then "P:" .. self.palette.R else role, { l[2], l[1] - below + 0.12, l[3] }, { 0, (l[1] + below) / 2, 0 })
	end
end
-- Torn hem: tips hanging from the edge of a rectangle.
function Kit:hem(role: string, y: number, w: number, d: number, long: number)
	for i, x in { -0.36, 0, 0.36 } do
		local drop = long * (if i == 2 then 1 else 0.7)
		self:blade(role, { x * w, y, -d / 2 + 0.12 }, { x * w + 0.1, y - drop, -d / 2 }, w * 0.34, 0.2, { 1, 0, 0 })
		self:blade(role, { x * w, y, d / 2 - 0.12 }, { x * w - 0.1, y - drop * 0.85, d / 2 + 0.1 }, w * 0.34, 0.2, { 1, 0, 0 })
	end
end

-- Palm and three long fingers. `s` = size, fingers point to -Z before rotating.
function Kit:hand(role: string, pos: V, rot: V?, s: number)
	local side = if self.side < 0 then -1 else 1
	local f = self:frame(pos, rot)
	self:part("Part", role, Vector3.new(s * 0.8, s * 0.3, s * 0.8), f)
	for i = -1, 1 do
		local from = Vector3.new(side * i * s * 0.28, 0, -s * 0.35)
		local tip = Vector3.new(side * i * s * 0.42, -s * 0.25, -s * (1.35 - math.abs(i) * 0.2))
		self:part("WedgePart", role, Vector3.new(s * 0.2, s * 0.26, (tip - from).Magnitude), f * CFrame.lookAt((from + tip) / 2, tip, Vector3.new(0, 1, 0)))
	end
end
-- Pointed prism: shaft + gable tip (three parts), base at pos.
function Kit:crystal(role: string, w: number, h: number, pos: V, rot: V?)
	local f, tip = self:frame(pos, rot), w * 0.9
	self:part("Part", role, Vector3.new(w, h - tip, w * 0.8), f * CFrame.new(0, (h - tip) / 2, 0))
	for _, s in { -1, 1 } do
		self:part("WedgePart", role, Vector3.new(w * 0.8, tip, w / 2), f * CFrame.new(-s * w / 4, h - tip / 2, 0) * CFrame.Angles(0, s * math.pi / 2, 0))
	end
end
-- Cheaper crystal / flame / thorn: a slab with one slanted tip pointing up, base at pos.
function Kit:spike(role: string, w: number, h: number, pos: V, rot: V?)
	local f = self:frame(pos, rot)
	self:part("WedgePart", role, Vector3.new(w * 0.8, h, w), f * CFrame.new(0, h / 2, 0))
end

-- Fan of blades from a shoulder. `feathers` = { { role, angle above the horizon, length, width }, ... }, swept back in degrees.
function Kit:wing(root: V, sweep: number, feathers: { { any } })
	for i, o in feathers do
		local a, back = math.rad(o[2]), math.sin(math.rad(sweep)) * o[3]
		local z = root[3] + i * 0.09
		local flat = math.cos(math.rad(sweep))
		self:blade(o[1], { root[1], root[2], z }, { root[1] + math.cos(a) * o[3] * flat, root[2] + math.sin(a) * o[3], z + back }, o[4], 0.18, { -math.sin(a), math.cos(a), 0 })
	end
end

-- Two differently coloured faces in one plane flicker in game: the later (decorative) part grows a little.
-- shortcut: only checks unrotated blocks, rotated parts practically never share a plane.
function Kit:finish()
	local parts = {}
	for _, p in self.model:GetChildren() do
		if p.ClassName == "Part" and p.Name ~= "Root" and p.Shape == Enum.PartType.Block and p.CFrame.Rotation == CFrame.new() then
			table.insert(parts, p)
		end
	end
	local AXES = { "X", "Y", "Z" }
	for _ = 1, 4 do
		local fixed = 0
		for i, b in parts do
			for j = 1, i - 1 do
				local a = parts[j]
				if a.Color ~= b.Color then
					local grow = { X = 0, Y = 0, Z = 0 }
					for _, axis in AXES do
						local gap = math.abs(a.CFrame.Position[axis] - b.CFrame.Position[axis])
						local shared = math.abs(gap - math.abs(a.Size[axis] - b.Size[axis]) / 2) < 0.008
						for _, o in AXES do
							if o ~= axis and math.abs(a.CFrame.Position[o] - b.CFrame.Position[o]) > (a.Size[o] + b.Size[o]) / 2 - 0.05 then
								shared = false
							end
						end
						if shared then
							grow[axis] = 0.04
							fixed += 1
						end
					end
					b.Size += Vector3.new(grow.X, grow.Y, grow.Z)
				end
			end
		end
		if fixed == 0 then
			break
		end
	end
	return self
end

return Kit
