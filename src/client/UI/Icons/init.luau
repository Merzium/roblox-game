--!strict
-- Cartoon icons drawn from Frames on a 24 x 24 grid: no images to upload, sharp at any size.
-- Shapes: { kind, x, y, w, h, ... , color, cut? }
--   o = ellipse   r = rounded rect (radius)   s = outline (radius, thickness)   g = glyph (text)
-- cut = { angle, from, to } keeps only that band of the shape (a hard-edged transparent UIGradient).
-- Cuts replace rotated frames, which scrolling lists do not clip. Angled cuts need square shapes.
local Shapes = require(script.Shapes)
local Pen = require(script.Parent.Drawings.Pen)
local Theme = require(script.Parent.Theme)

local Icons = {}

local function cutGradient(cut: { number }, sizePx: number): UIGradient
	local g = Instance.new("UIGradient")
	g.Rotation = cut[1]
	local a, b = cut[2], cut[3]
	local soft = math.clamp(0.7 / sizePx, 0.004, 0.03) -- about one pixel of anti-aliasing
	local keys = { NumberSequenceKeypoint.new(0, if a > 0 then 1 else 0) }
	if a > 0 then
		table.insert(keys, NumberSequenceKeypoint.new(a - soft, 1))
		table.insert(keys, NumberSequenceKeypoint.new(a + soft, 0))
	end
	if b < 1 then
		table.insert(keys, NumberSequenceKeypoint.new(b - soft, 0))
		table.insert(keys, NumberSequenceKeypoint.new(b + soft, 1))
	end
	table.insert(keys, NumberSequenceKeypoint.new(1, if b < 1 then 1 else 0))
	g.Transparency = NumberSequence.new(keys)
	return g
end

local function draw(root: Frame, shapes: { any }, px: number, tint: Color3, zindex: number, ink: number?)
	for _, s in ipairs(shapes) do
		local kind = s[1]
		local n = #s
		local cut = if type(s[n]) == "table" then s[n] else nil
		local color: any = s[if cut then n - 1 else n]
		local c: Color3 = if color == "tint" then tint else color
		local f: any = Instance.new(if kind == "g" then "TextLabel" else "Frame")
		f.BorderSizePixel = 0
		f.ZIndex = zindex
		f.Position = UDim2.fromScale(s[2] / 24, s[3] / 24)
		f.Size = UDim2.fromScale(s[4] / 24, s[5] / 24)
		local target: Instance = f
		if kind == "g" then
			f.BackgroundTransparency = 1
			f.FontFace = Theme.display
			f.Text = s[6]
			f.TextScaled = true
			f.TextColor3 = c
			if ink then
				local stroke = Instance.new("UIStroke")
				stroke.Thickness = ink * 0.75 * px / 24
				stroke.Color = Pen.INK
				stroke.Parent = f
			end
		else
			if kind == "o" or s[6] > 0 then
				local corner = Instance.new("UICorner")
				corner.CornerRadius = if kind == "o" then UDim.new(0.5, 0) else UDim.new(s[6] / math.min(s[4], s[5]), 0)
				corner.Parent = f
			end
			if kind == "s" then
				f.BackgroundTransparency = 1
				local stroke = Instance.new("UIStroke")
				stroke.Thickness = s[7] * px / 24
				stroke.Color = c
				stroke.Parent = f
				target = stroke
			else
				f.BackgroundColor3 = c
			end
		end
		if cut then
			cutGradient(cut, px * s[4] / 24).Parent = target
		end
		f.Parent = root
	end
end

-- The same shape grown by `t` on every side, in ink: drawn behind, it becomes the outline.
local function grown(s: any, t: number): any
	local n = table.clone(s)
	local last = #n
	local cut = if type(n[last]) == "table" then n[last] else nil
	n[if cut then last - 1 else last] = Pen.INK
	if s[1] == "s" then -- a stroke grows outwards from its frame
		n[2], n[3], n[4], n[5], n[6], n[7] = s[2] + t, s[3] + t, s[4] - 2 * t, s[5] - 2 * t, math.max(s[6] - t, 0), s[7] + 2 * t
	else
		n[2], n[3], n[4], n[5] = s[2] - t, s[3] - t, s[4] + 2 * t, s[5] + 2 * t
		if s[1] == "r" then
			n[6] = s[6] + t
		end
	end
	if cut then
		-- length of the gradient line before and after growing; the cut edge moves out by t too
		local a = math.rad(cut[1])
		local cos, sin = math.abs(math.cos(a)), math.abs(math.sin(a))
		local old, new = s[4] * cos + s[5] * sin, n[4] * cos + n[5] * sin
		local function edge(at: number, out: number): number
			return math.clamp(0.5 + ((at - 0.5) * old + out * t) / new, 0, 1)
		end
		n[last] = { cut[1], if cut[2] > 0 then edge(cut[2], -1) else 0, if cut[3] < 1 then edge(cut[3], 1) else 1 }
	end
	return n
end

-- Groups of shapes, each with an ink line `line` thick (grid units) around it; flat groups have none. Text strokes itself.
-- No rotated frames, for the same reason as above.
local function paint(root: Frame, groups: { any }, px: number, tint: Color3, line: number)
	for i, g in groups do
		local group: any = g
		if not group.flat then
			local outline = {}
			for _, s: any in ipairs(group) do
				if s[1] ~= "g" then
					table.insert(outline, grown(s, line))
				end
			end
			draw(root, outline, px, tint, i * 2 - 1)
		end
		draw(root, group, px, tint, i * 2, if group.flat then nil else line)
	end
end

function Icons.cartoon(parent: Instance, groups: { any }, px: number): Frame
	local root = Instance.new("Frame")
	root.Name = "Cartoon"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.fromScale(0.5, 0.5)
	root.Size = UDim2.fromOffset(px, px)
	root.ZIndex = 2
	paint(root, groups, px, Theme.white, 0.42)
	root.Parent = parent
	return root
end

function Icons.has(name: string): boolean
	return Shapes[name] ~= nil
end

-- Swaps the drawing inside an icon frame made by Icons.new.
function Icons.set(root: Frame, name: string, tint: Color3?)
	local key = name .. (if tint then tint:ToHex() else "")
	if root:GetAttribute("Icon") == key then
		return
	end
	root:SetAttribute("Icon", key)
	root:ClearAllChildren()
	local px = root:GetAttribute("Px") :: number
	if not Shapes[name] then
		warn("No icon called " .. name)
	end
	paint(root, Shapes[name] or Shapes.eye, px, tint or Theme.white, 0.84 + 14.4 / px) -- 1.4 px of ink on a 24 px icon, 3 on a big one
end

-- props: Position, AnchorPoint, ... and optional tint (colour of single-colour icons).
function Icons.new(parent: Instance?, name: string, px: number, props: { [string]: any }?): Frame
	local root = Instance.new("Frame")
	root.Name = "Icon"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(px, px)
	root:SetAttribute("Px", px)
	local tint: Color3? = nil
	for k, v in props or {} do
		if k == "tint" then
			tint = v
		else
			(root :: any)[k] = v
		end
	end
	Icons.set(root, name, tint)
	root.Parent = parent
	return root
end

return Icons
