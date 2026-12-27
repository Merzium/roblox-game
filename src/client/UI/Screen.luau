--!strict
-- One UIScale for the whole interface. Everything is laid out in design pixels:
--   desktop / tablet: a canvas 768 tall and at least 1220 wide; phones ("compact"): 460 design px tall.
-- Screen.w, .h = size of the canvas; .left, .right, .top = free area next to the Roblox topbar.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local COMPACT_BELOW = 500 -- screen px; phones in landscape

local Screen = { w = 1366, h = 768, left = 0, right = 1366, top = 58, compact = false, scale = 1 }
local changed = Instance.new("BindableEvent")
Screen.changed = changed.Event -- fires after a resize that needs a new layout

function Screen.start(gui: ScreenGui): Frame
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	local ui = Instance.new("UIScale")
	ui.Parent = root
	root.Parent = gui

	local function fit()
		local size = gui.AbsoluteSize
		if size.X < 2 or size.Y < 2 then
			return
		end
		local compact = math.min(size.X, size.Y) < COMPACT_BELOW
		local s = if compact then math.min(size.Y / 460, size.X / 800) else math.min(size.X / 1220, size.Y / 768) -- 4:3 tablets get larger text
		ui.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
		local inset = GuiService.TopbarInset
		local free = inset.Max.X > inset.Min.X
		local w, h = size.X / s, size.Y / s
		local left = if free then math.max(0, inset.Min.X - gui.AbsolutePosition.X) / s else 0
		local right = if free then math.min(size.X, inset.Max.X - gui.AbsolutePosition.X) / s else w
		local top = math.max(36, if free then inset.Max.Y else 58) / s
		if w ~= Screen.w or h ~= Screen.h or left ~= Screen.left or right ~= Screen.right or compact ~= Screen.compact or top ~= Screen.top then
			Screen.w, Screen.h, Screen.left, Screen.right, Screen.top = w, h, left, right, top
			Screen.compact, Screen.scale = compact, s
			changed:Fire()
		end
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	return root
end

-- Fingers and no keyboard: hints speak of buttons, and the powers go around the jump button.
function Screen.touch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- Free lane under the topbar, between the menu and the goal card: centre x and width.
function Screen.lane(): (number, number)
	if Screen.compact then
		local from, to = 170, Screen.w - 278
		return (from + to) / 2, math.min(460, to - from)
	end
	return Screen.w / 2, 460
end

return Screen
