-- Part factory, palette, seeded randomness and tagging shared by every world builder (Lune only).
local roblox = require("@lune/roblox")
local Instance, CFrame, Vector3, Color3, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local World = require("../../src/shared/Locale/World")

local B = {}
-- The place has no MaterialVariants yet. Set this to e.g. "Universal" once MaterialService carries them.
B.MATERIAL_VARIANT = ""

local rgb = Color3.fromRGB
B.rgb = rgb
B.C = {
	grass = rgb(118, 196, 72), grass2 = rgb(104, 182, 66), grass3 = rgb(134, 208, 84), lip = rgb(92, 168, 58),
	leaf = { rgb(74, 160, 58), rgb(92, 178, 62), rgb(58, 142, 62), rgb(112, 190, 66) },
	pink = { rgb(255, 150, 206), rgb(244, 124, 190), rgb(255, 176, 220) },
	pine = { rgb(42, 124, 84), rgb(52, 140, 88), rgb(36, 108, 82) },
	dirt = rgb(196, 128, 102), dirt2 = rgb(174, 108, 92), path = rgb(222, 178, 132), path2 = rgb(210, 162, 118),
	rock = { rgb(152, 134, 172), rgb(136, 118, 160), rgb(168, 150, 184) }, deep = { rgb(128, 104, 142), rgb(110, 90, 130), rgb(142, 114, 146) },
	pave = { rgb(204, 190, 206), rgb(192, 178, 200), rgb(214, 202, 212) }, curb = rgb(132, 122, 158), stone = rgb(150, 142, 178), stoneD = rgb(108, 100, 138),
	slate = rgb(74, 70, 104), trunk = rgb(142, 90, 70), trunk2 = rgb(124, 76, 62),
	wood = rgb(172, 112, 68), wood2 = rgb(150, 94, 58), woodD = rgb(110, 68, 50), plank = rgb(196, 134, 82),
	white = rgb(248, 246, 250), red = rgb(232, 66, 76), cream = rgb(255, 236, 204), gold = rgb(255, 200, 60), goldD = rgb(226, 158, 40),
	water = rgb(72, 190, 240), foam = rgb(226, 248, 255), cyan = rgb(96, 226, 255), blue = rgb(58, 128, 232), purple = rgb(176, 84, 255), warm = rgb(255, 206, 110),
	ink = rgb(44, 38, 66), crystal = { rgb(110, 214, 255), rgb(150, 230, 255), rgb(74, 176, 250) }, violet = { rgb(196, 104, 255), rgb(164, 82, 240), rgb(222, 140, 255) },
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
