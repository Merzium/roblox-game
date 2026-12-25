-- Small modelling kit for the Wildlings. +X = the creature's right, -Z = front, y 0 = feet.
-- Inside `pair` you model the right side only; the left one is mirrored for you.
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

local SIDED = { Ear = true, Wing = true, Arm = true, LegF = true, LegB = true }

-- Current group of parts. The pivot is where it rotates (neck, shoulder, tail root...).
function Kit:limb(name: string, x: number, y: number, z: number)
	if self.side ~= 0 and SIDED[name] then
		name ..= if self.side < 0 then "L" else "R"
		x *= self.side
	end
	self.limbName = name
	self.model:SetAttribute("Pivot_" .. name, Vector3.new(x, y, z))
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
	p:SetAttribute("Limb", self.limbName)
	p:SetAttribute("Role", ROLES[r])
	p:SetAttribute("MinStage", self.stage)
	if self.spin then
		p:SetAttribute("Spin", true)
	end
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

-- The face all Wildlings share: glossy eyes that can close, blush, nose and mouth.
-- o: x, y, z (z = front plane of the head), d = eye size, iris, cheek, mouth = "cat"|"smile"|"open", my = mouth y, mz = mouth z
function Kit:face(o)
	self:pair(function(s)
		local x, y, z, d = o.x, o.y, o.z, o.d
		if o.white then
			self:disc("E:FFFFFF", d * 1.3, { x, y, z }, "Sclera", 0.1)
		end
		self:box("E:" .. DARK, { d * 0.85, d * 0.13, 0.1 }, { x, y - d * 0.1, z - 0.02 }, { 0, 0, -8 }, "Lid")
		self:disc("E:" .. (o.pupil or "1D1630"), d, { x, y, z - 0.05 }, "Pupil")
		self:disc("E:" .. o.iris, d * 0.56, { x, y - d * 0.19, z - 0.1 }, "Iris")
		-- both highlights sit on the same side of each eye, like a real light
		self:disc("E:FFFFFF", d * 0.36, { x + s * -d * 0.17, y + d * 0.21, z - 0.15 }, "Shine")
		if o.cheek then
			self:box("E:" .. o.cheek, { d * 0.55, d * 0.3, 0.1 }, { (o.cx or x + d * 0.25), o.cy or y - d * 0.74, (o.cz or z) }, nil, "Cheek")
		end
	end)
	local my, mz = o.my or o.y - o.d * 0.7, (o.mz or o.z) - 0.02
	if o.mouth == "cat" then
		self:pair(function()
			self:box("E:" .. DARK, { 0.3, 0.09, 0.1 }, { 0.12, my, mz }, { 0, 0, 28 }, "Mouth")
		end)
	elseif o.mouth == "smile" then
		self:box("E:" .. DARK, { 0.36, 0.09, 0.1 }, { 0, my, mz }, nil, "Mouth")
		self:pair(function()
			self:box("E:" .. DARK, { 0.2, 0.09, 0.1 }, { 0.23, my + 0.05, mz }, { 0, 0, 40 }, "Mouth")
		end)
	elseif o.mouth == "open" then
		self:box("E:7A2438", { 0.5, 0.34, 0.1 }, { 0, my - 0.05, mz }, nil, "Mouth")
		self:box("E:FF8FA3", { 0.3, 0.14, 0.1 }, { 0, my - 0.14, mz - 0.02 }, nil, "Tongue")
	end
	if o.nose then
		self:box("E:" .. o.nose, { 0.32, 0.2, 0.2 }, { 0, o.ny or my + 0.25, o.nz or mz }, nil, "Nose")
	end
end

-- Five-part flower facing `rot`; petals use the accent role.
function Kit:flower(d: number, pos: V, rot: V?, petal: string?, center: string?)
	local s = if self.side < 0 then -1 else 1
	local f = self:frame(pos, rot)
	for i = 0, 1 do
		self:part("Part", petal or "A", Vector3.new(d, d * 0.22, d * 0.42), f * CFrame.Angles(0, s * (i * math.pi / 2 + 0.4), 0) * CFrame.new(0, i * 0.01, 0))
	end
	self:part("Part", center or "S:FFE27A", Vector3.new(d * 0.36, d * 0.34, d * 0.36), f * CFrame.new(0, d * 0.05, 0))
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

-- Feather fan from a shoulder. `feathers` = { { role, angle above the horizon, length, width }, ... }, swept back in degrees.
function Kit:wing(root: V, sweep: number, feathers: { { any } })
	local s = if self.side < 0 then -1 else 1
	local f = self:frame(root) * CFrame.Angles(0, -s * math.rad(sweep), 0)
	for i, o in feathers do
		local length = o[3]
		local thick = if string.sub(o[1], 1, 1) == "G" then 0.12 else 0.24
		self:part("Part", o[1], Vector3.new(length, o[4], thick), f * CFrame.Angles(0, 0, s * math.rad(o[2])) * CFrame.new(s * length / 2, 0, i * 0.07))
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
