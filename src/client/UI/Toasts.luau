--!strict
-- Short messages. One line each, newest at the bottom, repeated messages pulse instead of stacking.
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Screen = require(script.Parent.Screen)
local Theme = require(script.Parent.Theme)

local MAX = 3
local Toasts = {}
local host: Frame
local list: UIListLayout
local shown: { { text: string, root: Frame, scale: UIScale, dies: number } } = {}
local order = 0

function Toasts.start(root: Frame)
	host = Kit.group(root, { Name = "Toasts", ZIndex = 40, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(0, 460, 0, 10) })
	list = Kit.list(host, 6, false, "center")
	Toasts.dock(false, 0)
end

-- Under the banners while playing; at the bottom while a panel is open, so it never hides a title.
function Toasts.dock(panelOpen: boolean, below: number)
	if panelOpen then
		host.Position = UDim2.new(0.5, 0, 1, -20)
		list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	else
		local x, w = Screen.lane()
		host.Position, host.Size = UDim2.fromOffset(x, Screen.top + 10 + below), UDim2.fromOffset(w, 10)
		list.VerticalAlignment = Enum.VerticalAlignment.Top
	end
end

local function drop(toast)
	local i = table.find(shown, toast)
	if i then
		table.remove(shown, i)
		Kit.tween(toast.scale, 0.12, { Scale = 0.6 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.12, function()
			toast.root:Destroy()
		end)
	end
end

local function expire(toast: any)
	local left = toast.dies - os.clock()
	if left <= 0.05 then
		drop(toast)
	else
		task.delay(left, expire, toast)
	end
end

function Toasts.show(kind: string, text: string)
	local life = if #text > 60 then 6 else 3.5
	for _, toast in shown do
		if toast.text == text then
			toast.dies = os.clock() + life
			toast.scale.Scale = 1.06
			Kit.tween(toast.scale, 0.18, { Scale = 1 })
			return
		end
	end
	if #shown >= MAX then
		drop(shown[1])
	end
	local look = Theme.toast[kind] or Theme.toast.info
	order += 1
	local two = #text > 44
	local plate = Kit.plate(host, { Name = "Toast", LayoutOrder = order, Size = UDim2.new(1, 0, 0, if two then 60 else 48), radius = 9 })
	local badge = Kit.box(plate, { BackgroundColor3 = look.color, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(0, 42, 1, -12), radius = 5, line = 1.5 })
	Icons.new(badge, look.icon, 28, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	Kit.text(plate, text, 20, {
		wrap = true, Name = "Message", TextColor3 = Theme.white, TextYAlignment = Enum.TextYAlignment.Center,
		Position = UDim2.fromOffset(60, 0), Size = UDim2.new(1, -72, 1, 0),
	})
	local scale = Kit.new("UIScale", { Scale = 0.7 }, plate)
	Kit.tween(scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	local toast = { text = text, root = plate, scale = scale, dies = os.clock() + life }
	table.insert(shown, toast)
	task.delay(life, expire, toast)
end

return Toasts
