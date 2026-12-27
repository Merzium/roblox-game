--!strict
-- Buttons of the powers you press: Dash, Sense and Veil (Leap and Glide are the jump button). Each appears when it is won.
-- Fingers: an arc around the jump button. Keyboard: a row in the corner with the key on each one.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Dial = require(script.Parent.Dial)
local Icons = require(UI.Icons)
local Keeper = require(Shared.Config.Keeper)
local Kit = require(UI.Kit)
local Screen = require(UI.Screen)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local Unlocks = require(script.Parent.Unlocks)

local Powers = {}
local ORDER = { "dash", "sense", "veil" }
local COLOR = { dash = "red", sense = "blue", veil = "purple" }
local pressed = Instance.new("BindableEvent")
local buttons: { [string]: any } = {}
local ready: { [string]: { at: number, seconds: number } } = {} -- survives a redraw

function Powers.pressed(fn: (id: string) -> ()): () -> ()
	local connection = pressed.Event:Connect(fn)
	return function()
		connection:Disconnect()
	end
end

-- Where the Roblox jump button is, in design pixels from the bottom right corner: centre and radius.
local function jump(): (number, number, number)
	local s = Screen.scale
	if Screen.compact then
		return 60 / s, 55 / s, 35 / s
	end
	return 110 / s, 150 / s, 60 / s
end

local function place(i: number, size: number): UDim2
	if not Screen.touch() then
		return UDim2.new(1, -20 - (size + 12) * (#ORDER - i) - size / 2, 1, -24 - size / 2)
	end
	local x, y, r = jump()
	local reach = r + size / 2 + 20
	local a = math.rad(({ 184, 233, 282 })[i]) -- clockwise from the right: left of the button, then up and over it
	return UDim2.new(1, -x + math.cos(a) * reach, 1, -y + math.sin(a) * reach)
end

local function sweep(id: string)
	local b, r = buttons[id], ready[id]
	if not b then
		return
	end
	local left = if r then r.at - os.clock() else 0
	b.token += 1
	local mine = b.token
	b.dial.run(if r and left > 0 then left / r.seconds else 0, math.max(left, 0))
	b.icon.Visible = not (left > 5) -- long ones count down in numbers
	b.time.Visible = left > 5
	while left > 0 and b.token == mine and b.root.Parent do
		b.time.Text = tostring(math.ceil(left))
		task.wait(math.min(left, 0.25))
		left = r.at - os.clock()
		if left <= 5 then
			b.icon.Visible, b.time.Visible = true, false
		end
		if left <= 0 and b.token == mine then
			Kit.scale(b.root, 1.18, 0.07)
			task.delay(0.07, Kit.scale, b.root, 1, 0.35, Enum.EasingStyle.Back)
		end
	end
end

function Powers.cooldown(id: string, seconds: number)
	ready[id] = if seconds > 0 then { at = os.clock() + seconds, seconds = seconds } else nil
	task.spawn(sweep, id)
end

local function make(f: Frame, i: number, id: string)
	local size = if Screen.compact then 60 else 68
	local ramp = Theme.ramp[COLOR[id]]
	local root = Kit.new("TextButton", { Name = "Power_" .. id, Text = "", AutoButtonColor = false, BackgroundColor3 = ramp.lip, AnchorPoint = Vector2.new(0.5, 0.5), Position = place(i, size), Size = UDim2.fromOffset(size, size) }, f)
	Kit.corner(root, size)
	Kit.stroke(root, 3)
	local face = Kit.box(root, { Name = "Face", BackgroundColor3 = ramp.face, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 1, -5), radius = size })
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Theme.white, Color3.fromRGB(176, 168, 196)) }, face)
	Kit.stroke(Kit.box(face, { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), radius = size }), 2, ramp.face:Lerp(Theme.white, 0.6))
	local icon = Icons.new(face, Unlocks.ICON[id], math.floor(size * 0.66), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	local dial = Dial(root, size, Theme.ink, nil, { ZIndex = 4 })
	for _, clip in dial.root:GetChildren() do
		(clip:FindFirstChildOfClass("Frame") :: Frame).BackgroundTransparency = 0.35
	end
	local time = Kit.text(root, "", math.floor(size * 0.4), { Name = "Time", Visible = false, ZIndex = 5, outlined = true, center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.new(1, 0, 0, math.floor(size * 0.4)) })
	if not Screen.touch() then
		local cap = Kit.box(root, { Name = "Key", ZIndex = 6, BackgroundColor3 = Theme.ramp.cream.face, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 6, 1, 4), Size = UDim2.fromOffset(26, 26), radius = 6, line = 2.5 })
		Kit.text(cap, Unlocks.KEY[id], 17, { center = true, TextColor3 = Theme.ink, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 17) })
	end
	Kit.feel(root, { icon })
	root.MouseButton1Down:Connect(function()
		Kit.tween(face, 0.05, { Position = UDim2.fromOffset(0, 4) })
	end)
	local function up()
		Kit.tween(face, 0.12, { Position = UDim2.fromOffset(0, 0) })
	end
	root.MouseButton1Up:Connect(up)
	root.MouseLeave:Connect(up)
	-- a power answers when the finger goes down, not when it leaves
	root.InputBegan:Connect(function(input)
		if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not (ready[id] and ready[id].at > os.clock()) then
			pressed:Fire(id)
		end
	end)
	buttons[id] = { root = root, icon = icon, dial = dial, time = time, token = 0 }
	task.spawn(sweep, id)
end

function Powers.build(f: Frame, maid: Kit.Maid)
	table.clear(buttons)
	maid.add(Store.changed("xp", function(xp: number)
		local level = Keeper.level(xp)
		for i, id in ORDER do
			if Keeper.has(level, id) and not buttons[id] then
				make(f, i, id)
			end
		end
	end))
end

return Powers
