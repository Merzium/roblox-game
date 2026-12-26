-- Part factory, palette, seeded randomness and tagging shared by every world builder (Lune only).
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local World = require("../../src/shared/Locale/World")

local B = {}
-- The place has no MaterialVariants yet. Set this to e.g. "Universal" once MaterialService carries them.
B.MATERIAL_VARIANT = ""

local rgb = Color3.fromRGB
B.rgb = rgb
B.C = { -- dusk palette: teal moss, violet stone, coral leaves, bone and gold, spectral light
	grass = rgb(86, 150, 124), grass2 = rgb(74, 134, 114), grass3 = rgb(104, 170, 134), lip = rgb(64, 118, 104),
	leaf = { rgb(214, 74, 88), rgb(236, 100, 96), rgb(186, 58, 92), rgb(244, 128, 104) }, -- canopies
	shrub = { rgb(66, 140, 124), rgb(84, 160, 134), rgb(56, 120, 118), rgb(108, 176, 140) },
	pink = { rgb(186, 234, 255), rgb(150, 214, 250), rgb(222, 246, 255) }, -- ghost lilies
	pine = { rgb(52, 84, 112), rgb(62, 100, 122), rgb(46, 72, 104) },
	dirt = rgb(134, 98, 114), dirt2 = rgb(112, 82, 104), path = rgb(202, 184, 176), path2 = rgb(186, 168, 166),
	rock = { rgb(116, 102, 146), rgb(102, 88, 132), rgb(132, 116, 160) }, deep = { rgb(88, 72, 116), rgb(74, 60, 102), rgb(100, 82, 126) },
	pave = { rgb(166, 156, 190), rgb(152, 142, 178), rgb(180, 168, 200) }, curb = rgb(100, 90, 132), stone = rgb(132, 122, 164), stoneD = rgb(88, 78, 118),
	slate = rgb(62, 54, 90), trunk = rgb(84, 62, 84), trunk2 = rgb(70, 50, 74),
	wood = rgb(134, 86, 88), wood2 = rgb(114, 72, 80), woodD = rgb(70, 46, 64), plank = rgb(160, 108, 98),
	white = rgb(244, 242, 250), red = rgb(255, 77, 94), cream = rgb(244, 234, 215), gold = rgb(255, 196, 78), goldD = rgb(212, 144, 52),
	water = rgb(64, 170, 206), foam = rgb(206, 240, 248), cyan = rgb(92, 225, 230), blue = rgb(74, 122, 224), purple = rgb(155, 107, 255), warm = rgb(255, 200, 112),
	ink = rgb(34, 27, 50), crystal = { rgb(104, 222, 232), rgb(150, 238, 240), rgb(70, 184, 220) }, violet = { rgb(178, 112, 255), rgb(146, 84, 236), rgb(208, 156, 255) },
}

-- 32-bit xorshift: same seed, same map on every machine.
function B.rng(seed)
	local s = bit32.bxor(seed * 2654435 + 88675123, 0x5bd1e995)
	if s == 0 then s = 1 end
	local r = {}
	function r.f(a, b)
		s = bit32.bxor(s, bit32.lshift(s, 13))
		s = bit32.bxor(s, bit32.rshift(s, 17))
		s = bit32.bxor(s, bit32.lshift(s, 5))
		local u = s / 4294967296
		return if a then a + (b - a) * u else u
	end
	function r.i(a, b) return math.min(b, math.floor(r.f(a, b + 1))) end
	function r.pick(t) return t[r.i(1, #t)] end
	function r.yaw() return r.i(0, 5) * 15 end
	for _ = 1, 4 do r.f() end
	return r
end

-- Smooth value noise in -1..1.
local function hash(ix, iz, seed)
	local n = bit32.band(ix * 374761393 % 4294967296 + iz * 668265263 % 4294967296 + seed * 144665, 0xffffffff)
	n = bit32.bxor(n, bit32.rshift(n, 13))
	n = (n % 65536) * 60493 % 4294967296
	return bit32.band(bit32.bxor(n, bit32.rshift(n, 16)), 0xffff) / 65535
end
function B.noise(x, z, scale, seed)
	x, z = x / scale, z / scale
	local ix, iz = math.floor(x), math.floor(z)
	local fx, fz = x - ix, z - iz
	fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
	local a = hash(ix, iz, seed) * (1 - fx) + hash(ix + 1, iz, seed) * fx
	local b = hash(ix, iz + 1, seed) * (1 - fx) + hash(ix + 1, iz + 1, seed) * fx
	return (a * (1 - fz) + b * fz) * 2 - 1
end

-- at(x, y, z, yaw, pitch, roll): degrees, yaw applied first.
function B.at(x, y, z, yaw, pitch, roll)
	local cf = CFrame.new(x, y, z)
	if yaw and yaw ~= 0 then cf *= CFrame.Angles(0, math.rad(yaw), 0) end
	if (pitch and pitch ~= 0) or (roll and roll ~= 0) then cf *= CFrame.Angles(math.rad(pitch or 0), 0, math.rad(roll or 0)) end
	return cf
end

-- CFrame at x, y, z whose front (-Z) looks at tx, tz.
function B.face(x, y, z, tx, tz) return CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(tx, y, tz)) end

local S = Enum.SurfaceType
local PATTERN = { U = { S.Universal, S.Universal, S.Inlet }, S = { S.Studs, S.Studs, S.Inlet }, W = { S.Weld, S.Weld, S.Weld }, R = { S.Inlet, S.Smooth, S.Smooth }, N = { S.Smooth, S.Smooth, S.Smooth } }
local CLASS = { Wedge = "WedgePart", Corner = "CornerWedgePart", Truss = "TrussPart" }

-- part(parent, name, sx, sy, sz, cframe, color, opts)
-- opts: kind Wedge|Corner|Truss|Cyl|Ball, pat U|S|W|R|N, neon, t (transparency), deco (no physics), touch, shadow, anim {Anim, Speed, Amount}, attr, tag
function B.part(parent, name, sx, sy, sz, cf, color, o)
	o = o or {}
	local p = Instance.new(CLASS[o.kind] or "Part")
	p.Name = name
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = cf
	p.Color = color
	p.Anchored = true
	p.Material = if o.neon then Enum.Material.Neon elseif o.field then Enum.Material.ForceField else Enum.Material.Plastic
	if o.kind == "Cyl" then p.Shape = Enum.PartType.Cylinder elseif o.kind == "Ball" then p.Shape = Enum.PartType.Ball end
	if o.t then p.Transparency = o.t end
	local big = math.max(sx, sy, sz)
	local tiny = big < 0.5 or o.neon
	local pat = PATTERN[if tiny then "N" else o.pat or "U"]
	p.TopSurface, p.BottomSurface = pat[1], pat[3]
	p.FrontSurface, p.BackSurface, p.LeftSurface, p.RightSurface = pat[2], pat[2], pat[2], pat[2]
	if B.MATERIAL_VARIANT ~= "" and not tiny and o.pat ~= "R" then p.MaterialVariant = B.MATERIAL_VARIANT end
	if o.deco then p.CanCollide, p.CanQuery = false, false end
	p.CanTouch = o.touch == true
	if o.neon or o.shadow == false or (o.t or 0) >= 0.5 or (o.shadow == nil and o.deco and big < 5.5) then p.CastShadow = false end
	if o.anim then B.anim(p, o.anim[1], o.anim[2], o.anim[3]) end
	if o.attr then for k, v in o.attr do p:SetAttribute(k, v) end end
	if o.tag then p:AddTag(o.tag) end
	p.Parent = parent
	return p
end

function B.model(parent, name, class, streaming)
	local m = Instance.new(class or "Model")
	m.Name = name
	if streaming then m.ModelStreamingMode = Enum.ModelStreamingMode[streaming] end
	m.Parent = parent
	return m
end

-- Invisible helper part (collider when solid, anchor otherwise).
function B.ghost(parent, name, sx, sy, sz, cf, o)
	o = o or {}
	local p = B.part(parent, name, sx, sy, sz, cf, B.C.white, { t = 1, deco = not o.solid, touch = o.touch, tag = o.tag, attr = o.attr, pat = "N", shadow = false, kind = o.kind })
	return p
end

function B.anim(inst, anim, speed, amount)
	inst:AddTag("Ambient")
	inst:SetAttribute("Anim", anim)
	inst:SetAttribute("Speed", speed or 1)
	inst:SetAttribute("Amount", amount or 1)
end

function B.light(part, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range or 16, brightness or 1.2, false
	l.Parent = part
	part:AddTag("Glow")
	return l
end

-- Text on the Front (-Z) face of a part. key = Locale key ("sign_*"), nil = plain label named Label.
function B.text(part, key, color, face, stroke)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId[face or "Front"]
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.MaxDistance = 260
	gui.Parent = part
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.Size = roblox.UDim2.fromScale(0.94, 0.86)
	l.Position = roblox.UDim2.fromScale(0.03, 0.07)
	l.BackgroundTransparency = 1
	l.FontFace = roblox.Font.new("rbxasset://fonts/families/FredokaOne.json")
	l.TextScaled = true
	l.TextColor3 = color or B.C.white
	l.TextStrokeColor3 = stroke or B.C.ink
	l.TextStrokeTransparency = 0
	l.Text = ""
	if key then
		l.Text = assert(World[key], "missing World locale key " .. key).es
		l:SetAttribute("LocKey", key)
		l:AddTag("LocKey")
	end
	l.Parent = gui
	return l
end

function B.setPrimary(model, part) model.PrimaryPart = part return part end

return B
