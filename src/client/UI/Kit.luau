--!strict
-- Building blocks shared by every screen. Sizes are design pixels; Scale.luau fits them to the device.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Icons = require(script.Parent.Icons)
local Pen = require(script.Parent.Drawings.Pen)
local Theme = require(script.Parent.Theme)

local Kit = {}
export type Maid = { add: (any) -> any, clean: () -> () }
export type Button = {
	root: TextButton,
	face: Frame,
	label: TextLabel,
	setText: (string) -> (),
	setColor: (string) -> (),
	setEnabled: (boolean) -> (),
	setBusy: (boolean) -> (),
	onClick: (() -> ())?,
}

Kit.clicked = Instance.new("BindableEvent") -- the audio lane plays the click

function Kit.maid(): Maid
	local jobs: { any } = {}
	return {
		add = function(job: any)
			table.insert(jobs, job)
			return job
		end,
		clean = function()
			local list = jobs
			jobs = {}
			for _, job in list do
				local kind = typeof(job)
				if kind == "function" then
					local run: () -> () = job
					run()
				elseif kind == "thread" then
					pcall(task.cancel, job)
				elseif kind == "RBXScriptConnection" then
					job:Disconnect()
				else
					(job :: any):Destroy()
				end
			end
		end,
	}
end

function Kit.new(class: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	for key, value in props do
		(inst :: any)[key] = value
	end
	inst.Parent = parent
	return inst
end
local new = Kit.new

function Kit.corner(inst: Instance, radius: number)
	new("UICorner", { CornerRadius = UDim.new(0, radius) }, inst)
end

function Kit.stroke(inst: Instance, thickness: number, color: Color3?): UIStroke
	return new("UIStroke", {
		Thickness = thickness,
		Color = color or Theme.ink,
		ApplyStrokeMode = if inst:IsA("TextLabel") then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, inst)
end

function Kit.pad(inst: Instance, x: number, y: number)
	new("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	}, inst)
end

-- Invisible container.
function Kit.group(parent: Instance?, props: { [string]: any }): Frame
	props.BackgroundTransparency = 1
	return new("Frame", props, parent)
end

-- Rounded box. radius and line are taken out of props.
function Kit.box(parent: Instance?, props: { [string]: any }): Frame
	local radius, line, lineColor = props.radius, props.line, props.lineColor
	props.radius, props.line, props.lineColor = nil, nil, nil
	local f = new("Frame", props, parent)
	if radius then
		Kit.corner(f, radius)
	end
	if line then
		Kit.stroke(f, line, lineColor)
	end
	return f
end

function Kit.card(parent: Instance?, props: { [string]: any }): Frame
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.card
	props.radius, props.line, props.lineColor = 10, 2, Theme.edge
	local f = Kit.box(parent, props)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Theme.white, Color3.fromRGB(196, 190, 208)) }, f)
	return f
end

-- Obsidian plate with a gold hairline. gems = a small cut stone on each corner (only outside scrolling lists: they are rotated).
function Kit.plate(parent: Instance?, props: { [string]: any }): Frame
	local gems, radius = props.gems, props.radius or 12
	props.gems = nil
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.navy
	props.radius, props.line = radius, props.line or 3
	local f = Kit.box(parent, props)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Theme.white, Color3.fromRGB(168, 160, 188)) }, f)
	local hair = Kit.box(f, { Name = "Hairline", BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), radius = math.max(radius - 4, 2) })
	Kit.stroke(hair, 1.5, Theme.gold).Transparency = if gems then 0.35 else 0.6
	if gems then
		for i = 0, 3 do
			Kit.box(f, { Name = "Gem", BackgroundColor3 = Theme.gold, Rotation = 45, ZIndex = 6, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(i % 2, if i % 2 == 0 then 5 else -5, i // 2, if i < 2 then 5 else -5), Size = UDim2.fromOffset(11, 11), radius = 2, line = 3 })
		end
	end
	return f
end

function Kit.list(parent: Instance, gap: number, horizontal: boolean?, align: string?): UIListLayout
	return new("UIListLayout", {
		Padding = UDim.new(0, gap),
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = if align == "center" then Enum.HorizontalAlignment.Center elseif align == "right" then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left,
		VerticalAlignment = if horizontal then Enum.VerticalAlignment.Center else Enum.VerticalAlignment.Top,
	}, parent)
end

-- One line of text that shrinks to its box: the box height is the text size.
-- outlined = display text with an ink outline, for the world and coloured plates; title = the carved letters.
function Kit.text(parent: Instance?, text: string, size: number, props: { [string]: any }): TextLabel
	local outlined, wrap, align, center, title = props.outlined, props.wrap, props.align, props.center, props.title
	props.outlined, props.wrap, props.align, props.center, props.title = nil, nil, nil, nil, nil
	-- the sans has tall lines: a slightly larger box shows letters of the asked size, centred where the caller put them
	local box = props.Size
	if not wrap and (box == nil or (box.Y.Scale == 0 and box.Y.Offset == size)) then
		local more, anchor, at = math.floor(size * 0.2 + 0.5), props.AnchorPoint, props.Position or UDim2.new()
		props.Size = if box then UDim2.new(box.X.Scale, box.X.Offset, 0, size + more) else UDim2.new(1, 0, 0, size + more)
		props.Position = UDim2.new(at.X.Scale, at.X.Offset, at.Y.Scale, at.Y.Offset - more * (0.5 - (if anchor then anchor.Y else 0)))
		size += more
	end
	local color = props.TextColor3 or (if outlined then Theme.bone else Theme.text)
	props.TextColor3 = color
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or (if title then Theme.title elseif wrap then Theme.body else Theme.display)
	props.Text = text
	props.TextSize = if wrap then math.floor(size * 1.14 + 0.5) else size
	props.TextWrapped = wrap == true
	props.TextScaled = not wrap and props.AutomaticSize == nil
	props.Size = props.Size or UDim2.new(1, 0, 0, size)
	props.TextXAlignment = if center or align == "center" then Enum.TextXAlignment.Center elseif align == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	props.TextYAlignment = props.TextYAlignment or (if wrap then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center)
	local label = new("TextLabel", props, parent)
	if outlined then
		Kit.stroke(label, if size >= 44 then 4 elseif size >= 30 then 3 elseif size >= 22 then 2.5 else 2, Theme.ink)
	end
	return label
end

-- Paragraph that grows down with its content.
function Kit.para(parent: Instance?, text: string, size: number, props: { [string]: any }): TextLabel
	props.wrap = true
	props.Size = props.Size or UDim2.new(1, 0, 0, 0)
	props.AutomaticSize = Enum.AutomaticSize.Y
	return Kit.text(parent, text, size, props)
end

-- The player asked Roblox for less motion: things appear in place, nothing bounces or loops.
function Kit.still(): boolean
	return GuiService.ReducedMotionEnabled == true
end

function Kit.tween(inst: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	if Kit.still() then
		seconds, style = math.min(seconds, 0.12), Enum.EasingStyle.Quad
	end
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- Scale of `inst`, made the first time it moves: a screen at rest pays nothing for it.
function Kit.scale(inst: GuiObject, to: number, seconds: number, style: Enum.EasingStyle?)
	local s = inst:FindFirstChild("Feel") :: UIScale?
	if not s then
		if Kit.still() then
			return
		end
		s = new("UIScale", { Name = "Feel" }, inst)
	end
	Kit.tween(s :: UIScale, seconds, { Scale = to }, style)
end

-- Hover, press and release on whatever part of a button should answer to them.
function Kit.feel(button: GuiButton, parts: { GuiObject })
	local function all(to: number, seconds: number, style: Enum.EasingStyle?)
		if button.Selectable then
			for _, part in parts do
				Kit.scale(part, to, seconds, style)
			end
		end
	end
	local over = false
	button.MouseEnter:Connect(function()
		over = true
		all(1.1, 0.16, Enum.EasingStyle.Back)
	end)
	button.MouseLeave:Connect(function()
		over = false
		all(1, 0.12)
	end)
	button.MouseButton1Down:Connect(function()
		all(0.9, 0.06)
	end)
	button.MouseButton1Up:Connect(function()
		all(if over then 1.1 else 1, 0.28, Enum.EasingStyle.Back)
	end)
end

-- Two-tone button with a light rim. Hover brightens the rim, pressing sinks the face into its lip, disabled goes grey and faint.
-- o: name, text, icon, color, textSize, iconSize, onClick + any TextButton property (Size, Position...)
function Kit.button(parent: Instance?, o: { [string]: any }): Button
	local text, icon, color, textSize, iconSize = o.text or "", o.icon, o.color or "orange", o.textSize or 24, o.iconSize or 30
	local radius = o.radius or 9
	local self = { onClick = o.onClick } :: any
	for _, k in { "text", "icon", "color", "textSize", "iconSize", "onClick", "radius" } do
		o[k] = nil
	end
	o.Text, o.AutoButtonColor = "", false
	local root: TextButton = new("TextButton", o, parent)
	Kit.corner(root, radius)
	Kit.stroke(root, 3)
	local face = Kit.box(root, { Name = "Face", Size = UDim2.new(1, 0, 1, -5), radius = radius })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Theme.white, Color3.fromRGB(186, 180, 200)) }, face)
	local gloss = Kit.box(face, { Name = "Gloss", BackgroundColor3 = Theme.white, BackgroundTransparency = 0.86, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 0.5, -3), radius = radius - 3 })
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 0.6) }, gloss)
	local rim = Kit.stroke(Kit.box(face, { Name = "Rim", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), radius = radius - 3 }), 1.5, Theme.white)
	local left = if icon then iconSize + 14 else 10
	local moving: { GuiObject } = {}
	if icon then
		local alone = text == ""
		moving[1] = Icons.new(face, icon, iconSize, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = if alone then UDim2.fromScale(0.5, 0.5) else UDim2.new(0, 7 + iconSize / 2, 0.5, 0),
		})
	end
	local label = Kit.text(face, text, textSize, {
		outlined = true, center = true, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, (left - 10) / 2, 0.5, 0), Size = UDim2.new(1, -left - 10, 0, textSize),
	})
	table.insert(moving, label)
	self.root, self.face, self.label = root, face, label

	local enabled, busy, ramp = true, false, color
	local function paint(hover: boolean?)
		local r = Theme.ramp[if enabled and not busy then ramp else "grey"]
		root.BackgroundColor3 = r.lip
		face.BackgroundColor3 = if hover then r.face:Lerp(Theme.white, 0.14) else r.face
		rim.Color = r.face:Lerp(Theme.white, 0.6)
		rim.Transparency = if hover then 0 elseif enabled then 0.45 else 0.8
		label.TextTransparency = if enabled then 0 else 0.35
	end
	local function sink(down: boolean)
		Kit.tween(face, if down then 0.05 else 0.12, { Position = UDim2.new(0, 0, 0, if down then 4 else 0) })
	end
	paint()
	root.MouseEnter:Connect(function()
		if enabled and not busy then
			paint(true)
		end
	end)
	root.MouseLeave:Connect(function()
		paint()
		sink(false)
	end)
	root.MouseButton1Down:Connect(function()
		if enabled and not busy then
			sink(true)
		end
	end)
	root.MouseButton1Up:Connect(function()
		sink(false)
	end)
	Kit.feel(root, moving)
	root.Activated:Connect(function()
		local run: (() -> ())? = self.onClick
		if enabled and not busy and run then
			Kit.clicked:Fire()
			run()
		end
	end)
	function self.setText(t: string)
		label.Text = t
	end
	function self.setColor(c: string)
		if ramp ~= c then
			ramp = c
			paint()
		end
	end
	function self.setEnabled(on: boolean)
		if enabled ~= on then
			enabled = on
			root.Selectable = on
			paint()
		end
	end
	function self.setBusy(on: boolean)
		busy = on
		paint()
	end
	return self
end

-- Progress bar. Returns the frame and set(fraction, text?).
function Kit.bar(parent: Instance?, color: Color3, props: { [string]: any }): (Frame, (number, string?) -> ())
	local dark = props.dark
	props.dark = nil
	props.BackgroundColor3 = Theme.ink
	props.radius, props.line, props.lineColor = 6, 2, if dark then Theme.navyEdge else Theme.edge
	local root = Kit.box(parent, props)
	local fill = Kit.box(root, { Name = "Fill", BackgroundColor3 = color, Size = UDim2.fromScale(0, 1), radius = 6 })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Theme.white, Color3.fromRGB(170, 160, 190)) }, fill)
	Kit.box(fill, { BackgroundColor3 = Theme.white, BackgroundTransparency = 0.6, Position = UDim2.new(0, 5, 0, 3), Size = UDim2.new(1, -10, 0, 2), radius = 2 })
	local label: TextLabel? = nil
	return root, function(f: number, text: string?)
		f = if f ~= f then 0 else math.clamp(f, 0, 1)
		fill.Visible = f > 0
		-- never narrower than its own rounding
		fill.Size = UDim2.new(f, 0, 1, 0)
		if text then
			if not label then
				label = Kit.text(root, text, 16, { outlined = true, center = true, ZIndex = 3, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 17) })
			end
			(label :: TextLabel).Text = text
		end
	end
end

function Kit.scroll(parent: Instance, props: { [string]: any }): ScrollingFrame
	props.BackgroundTransparency = 1
	props.ScrollBarThickness = 8
	props.ScrollBarImageColor3 = Theme.navyEdge
	props.CanvasSize = UDim2.new()
	props.AutomaticCanvasSize = Enum.AutomaticSize.Y
	props.ScrollingDirection = Enum.ScrollingDirection.Y
	props.Size = props.Size or UDim2.fromScale(1, 1)
	local s = new("ScrollingFrame", props, parent)
	-- room for outlines and for the scrollbar
	new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8) }, s)
	return s
end

-- Grid of `columns` equal columns that follow the width of the parent.
function Kit.grid(parent: Instance, columns: number, height: number, gap: number): UIGridLayout
	return new("UIGridLayout", {
		CellSize = UDim2.new(1 / columns, -math.ceil(gap * (columns - 1) / columns), 0, height),
		CellPadding = UDim2.fromOffset(gap, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, parent)
end

-- Keyed list updated in place. make(item) -> { root = GuiObject, ... }; update(row, item).
-- items need a unique `key`. Rows appear in the order given.
function Kit.keyed(make: (any) -> any, update: (any, any) -> ()): ({ any }) -> ()
	local rows: { [string]: any } = {}
	return function(items: { any })
		local alive: { [string]: boolean } = {}
		for i, item in items do
			alive[item.key] = true
			local row = rows[item.key]
			if not row then
				row = make(item)
				rows[item.key] = row
			end
			row.root.LayoutOrder = i
			update(row, item)
		end
		for key, row in rows do
			if not alive[key] then
				rows[key] = nil
				row.root:Destroy()
			end
		end
	end
end

-- Friendly empty state: a little spirit next to what is missing, and one line.
function Kit.empty(parent: Instance, icon: string, text: string): Frame
	local g = Kit.group(parent, { Name = "Empty", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(1, -40, 0, 190) })
	local bed = Kit.box(g, { BackgroundColor3 = Theme.well, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(170, 124), radius = 62 })
	local spirit = Icons.cartoon(bed, Pen.spirit(4, 3, 18, Color3.fromRGB(182, 150, 255)), 108)
	spirit.Position = UDim2.new(0.5, -30, 0.5, 2)
	Icons.new(bed, icon, 58, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 44, 0.5, 14), ZIndex = 3 })
	Kit.text(g, text, 20, { wrap = true, center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 136), Size = UDim2.new(1, 0, 0, 54) })
	return g
end

return Kit
