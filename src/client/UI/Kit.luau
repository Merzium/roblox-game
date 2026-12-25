--!strict
-- Building blocks shared by every screen. Sizes are design pixels; Scale.luau fits them to the device.
local TweenService = game:GetService("TweenService")
local Icons = require(script.Parent.Icons)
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
	props.radius, props.line, props.lineColor = 14, 2, Theme.edge
	return Kit.box(parent, props)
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
-- outlined = white display text with an ink outline, for navy and coloured plates.
function Kit.text(parent: Instance?, text: string, size: number, props: { [string]: any }): TextLabel
	local outlined, wrap, align, center = props.outlined, props.wrap, props.align, props.center
	props.outlined, props.wrap, props.align, props.center = nil, nil, nil, nil
	local color = props.TextColor3 or (if outlined then Theme.white else Theme.text)
	props.TextColor3 = color
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or (if wrap then Theme.body else Theme.display)
	props.Text = text
	props.TextSize = size
	props.TextWrapped = wrap == true
	props.TextScaled = not wrap and props.AutomaticSize == nil
	props.Size = props.Size or UDim2.new(1, 0, 0, size)
	props.TextXAlignment = if center or align == "center" then Enum.TextXAlignment.Center elseif align == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	props.TextYAlignment = props.TextYAlignment or (if wrap then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center)
	local label = new("TextLabel", props, parent)
	if outlined then
		Kit.stroke(label, if size >= 44 then 5 elseif size >= 30 then 3.5 elseif size >= 22 then 2.5 else 2, Theme.ink)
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

function Kit.tween(inst: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local t = TweenService:Create(inst, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- Chunky two-tone button. The face sinks into its lip while pressed.
-- o: name, text, icon, color, textSize, iconSize, onClick + any TextButton property (Size, Position...)
function Kit.button(parent: Instance?, o: { [string]: any }): Button
	local text, icon, color, textSize, iconSize = o.text or "", o.icon, o.color or "orange", o.textSize or 24, o.iconSize or 30
	local radius = o.radius or 10
	local self = { onClick = o.onClick } :: any
	for _, k in { "text", "icon", "color", "textSize", "iconSize", "onClick", "radius" } do
		o[k] = nil
	end
	o.Text, o.AutoButtonColor = "", false
	local root: TextButton = new("TextButton", o, parent)
	Kit.corner(root, radius)
	Kit.stroke(root, if color == "cream" then 2 else 4, if color == "cream" then Color3.fromRGB(176, 146, 96) else nil)
	local face = Kit.box(root, { Name = "Face", Size = UDim2.new(1, 0, 1, -5), radius = radius })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Theme.white, Color3.fromRGB(214, 214, 224)) }, face)
	Kit.box(face, { Name = "Shine", BackgroundColor3 = Theme.white, BackgroundTransparency = 0.68, Position = UDim2.new(0, radius * 0.7, 0, 4), Size = UDim2.new(1, -radius * 1.4, 0, 4), radius = 2 })
	local left = if icon then iconSize + 14 else 10
	if icon then
		local alone = text == ""
		Icons.new(face, icon, iconSize, {
			AnchorPoint = Vector2.new(if alone then 0.5 else 0, 0.5),
			Position = if alone then UDim2.fromScale(0.5, 0.5) else UDim2.new(0, 10, 0.5, 0),
		})
	end
	local label = Kit.text(face, text, textSize, {
		outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, left, 0.5, 0), Size = UDim2.new(1, -left - 10, 0, textSize),
	})
	self.root, self.face, self.label = root, face, label

	local enabled, busy, ramp = true, false, color
	local function paint(hover: boolean?)
		local r = Theme.ramp[if enabled and not busy then ramp else "grey"]
		root.BackgroundColor3 = r.lip
		face.BackgroundColor3 = if hover then r.face:Lerp(Theme.white, 0.16) else r.face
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
	props.BackgroundColor3 = if dark then Theme.ink else Theme.well
	props.radius, props.line, props.lineColor = 9, 2, if dark then Theme.navyEdge else Theme.edge
	local root = Kit.box(parent, props)
	local fill = Kit.box(root, { Name = "Fill", BackgroundColor3 = color, Size = UDim2.fromScale(0, 1), radius = 9 })
	Kit.box(fill, { BackgroundColor3 = Theme.white, BackgroundTransparency = 0.65, Position = UDim2.new(0, 6, 0, 3), Size = UDim2.new(1, -12, 0, 3), radius = 2 })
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
	props.ScrollBarImageColor3 = Theme.soft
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

-- Friendly empty state: icon, one line, optional button.
function Kit.empty(parent: Instance, icon: string, text: string): Frame
	local g = Kit.group(parent, { Name = "Empty", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.new(1, -40, 0, 150) })
	local plate = Kit.box(g, { BackgroundColor3 = Theme.well, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(84, 84), radius = 42 })
	Icons.new(plate, icon, 50, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	Kit.text(g, text, 20, { wrap = true, center = true, TextColor3 = Theme.soft, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.new(1, 0, 0, 54) })
	return g
end

return Kit
