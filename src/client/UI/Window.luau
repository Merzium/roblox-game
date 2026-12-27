--!strict
-- The one window every panel lives in: an obsidian plate with an eclipse badge, title, wallet and close button,
-- a rail of tabs on the left and a dark page. Panels only fill the page.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.Format)
local Count = require(script.Parent.Count)
local Flights = require(script.Parent.Flights)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Screen = require(script.Parent.Screen)
local Store = require(script.Parent.Parent.Store)
local Theme = require(script.Parent.Theme)

export type Tab = { id: string, icon: string, label: string }
local Window = {}
Window.__index = Window

-- Black sun with twelve gold rays; the icon of the panel sits in the dark.
local function eclipse(header: Frame, icon: string)
	local g = Kit.group(header, { Name = "Badge", Position = UDim2.fromOffset(-20, -28), Size = UDim2.fromOffset(104, 104) })
	for i = 0, 5 do
		Kit.box(g, { Name = "Ray", BackgroundColor3 = Theme.gold, Rotation = i * 30, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, if i % 3 == 0 then 9 else 6, 1, if i % 3 == 0 then 0 else -10), radius = 3, line = 3 })
	end
	local disc = Kit.box(g, { BackgroundColor3 = Theme.ink, ZIndex = 2, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(78, 78), radius = 39, line = 5, lineColor = Theme.gold })
	Icons.new(disc, icon, 50, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
end

local function chip(parent: Frame, icon: string, key: string, maid: Kit.Maid)
	local f = Kit.box(parent, { Name = key, BackgroundColor3 = Theme.ink, Size = UDim2.fromOffset(if Screen.compact then 104 else 126, 38), radius = 8, line = 1.5, lineColor = Theme.navyEdge, LayoutOrder = if key == "coins" then 1 else 2 })
	Icons.new(f, icon, 34, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 3, 0.5, 0) })
	local pic = f:FindFirstChild("Icon") :: Frame
	maid.add(Flights.at(icon, pic))
	local label = Kit.text(f, "0", 22, { outlined = true, align = "right", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 40, 0.5, 0), Size = UDim2.new(1, -52, 0, 22) })
	local shown: number? = nil
	maid.add(Store.changed(key, function(v: number)
		local from = shown or v
		shown = v
		Count(label, from, v, Format.number)
	end))
end

-- o: title, icon, tabs, active, onTab, onClose
function Window.new(root: Frame, o: { [string]: any })
	local compact = Screen.compact
	local maid = Kit.maid()
	local w = if compact then Screen.w - 16 else math.min(1040, Screen.w - 40)
	local headerH = if compact then math.max(56, Screen.top - 2) else 64
	local h = if compact then Screen.h - 12 else math.min(640, Screen.h - 2 * Screen.top - 12)
	local tabs = o.tabs :: { Tab }?
	local rail = if tabs then (if compact then 102 else 104) else 12

	local scrim = Kit.new("TextButton", { Name = "Scrim", Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = Theme.ink, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.4, 1.4), ZIndex = 20 }, root)
	scrim.Activated:Connect(o.onClose)
	local frame = Kit.group(root, { Name = "Window", ZIndex = 21, AnchorPoint = Vector2.new(0.5, 0.5), Position = if compact then UDim2.fromScale(0.5, 0.5) else UDim2.new(0.5, 0, 0.5, 6), Size = UDim2.fromOffset(w, h) })
	local pop = Kit.new("UIScale", { Scale = 0.88 }, frame)
	if not compact then
		Kit.box(frame, { Name = "Shadow", BackgroundColor3 = Theme.ink, BackgroundTransparency = 0.5, Position = UDim2.fromOffset(0, 12), Size = UDim2.fromScale(1, 1), radius = 18 })
	end
	-- Active: clicks inside the window must not reach the scrim or the world
	local plate = Kit.plate(frame, { Name = "Plate", Active = true, Size = UDim2.fromScale(1, 1), radius = 16, line = 4, gems = true })
	local header = Kit.group(plate, { Name = "Header", ZIndex = 7, Size = UDim2.new(1, 0, 0, headerH) })

	local titleX
	if compact then
		titleX = math.max(12, Screen.left - 8 + 10)
		Icons.new(header, o.icon, 40, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, titleX, 0.5, 0) })
		titleX += 48
	else
		eclipse(header, o.icon)
		titleX = 94
	end
	local chips = if compact then 218 else 262
	local rightPad = 12 + math.max(0, if compact then Screen.w - 8 - Screen.right else 0)
	local close = Kit.button(header, { Name = "Close", icon = "close", iconSize = 30, color = "red", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -rightPad, 0.5, 0), Size = UDim2.fromOffset(54, 54), onClick = o.onClose })
	local wallet = Kit.group(header, { Name = "Wallet", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -rightPad - 64, 0.5, 0), Size = UDim2.fromOffset(chips, 38) })
	Kit.list(wallet, 8, true, "right")
	chip(wallet, "coin", "coins", maid)
	chip(wallet, "gem", "gems", maid)
	Kit.text(header, o.title, if compact then 32 else 42, { Name = "Title", title = true, outlined = true, TextColor3 = Theme.gold, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, titleX, 0.5, 0), Size = UDim2.new(1, -titleX - rightPad - 72 - chips, 0, if compact then 32 else 42) })

	local page = Kit.box(plate, { Name = "Page", BackgroundColor3 = Theme.cream, Position = UDim2.fromOffset(rail, headerH), Size = UDim2.new(1, -rail - 12, 1, -headerH - 12), radius = 10, line = 2, lineColor = Theme.edge })
	local self = setmetatable({ frame = frame, scrim = scrim, pop = pop, page = page, maid = maid, tabs = {} :: any, width = w - rail - 12 - (if compact then 20 else 28), height = h - headerH - 12 - (if compact then 16 else 28), firstButton = close.root }, Window)

	if tabs then
		local column = Kit.group(plate, { Name = "Rail", Position = UDim2.fromOffset(10, headerH + 6), Size = UDim2.new(0, rail - 6, 1, -headerH - 24) })
		Kit.list(column, 8)
		local tabH = math.min(if compact then 74 else 88, (h - headerH - 24) / #tabs - 8)
		for i, tab in tabs do
			local b = Kit.new("TextButton", { Name = "Tab_" .. tab.id, Text = "", AutoButtonColor = false, LayoutOrder = i, BackgroundColor3 = Theme.navyUp, Size = UDim2.new(1, 0, 0, tabH) }, column)
			Kit.corner(b, 9)
			local mark = Kit.box(b, { Name = "Mark", Visible = false, BackgroundColor3 = Theme.gold, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(0, 5, 1, -16), radius = 2 })
			local pic = Icons.new(b, tab.icon, math.min(if compact then 36 else 44, tabH - 34), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, -3, 0, if compact then 6 else 10) })
			Kit.feel(b, { pic })
			local label = Kit.text(b, tab.label, 17, { center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -8), Size = UDim2.new(1, -10, 0, 17) })
			self.tabs[tab.id] = { button = b, label = label, mark = mark }
			b.Activated:Connect(function()
				Kit.clicked:Fire()
				o.onTab(tab.id)
			end)
		end
		self:select(o.active)
	end
	Kit.tween(pop, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	Kit.tween(scrim, 0.18, { BackgroundTransparency = 0.35 })
	return self
end

function Window:select(id: string)
	for tabId, tab in self.tabs do
		local on = tabId == id
		tab.button.BackgroundColor3 = if on then Theme.cream else Theme.navyUp
		tab.button.ZIndex = if on then 2 else 1
		tab.label.TextColor3 = if on then Theme.gold else Theme.mist
		tab.mark.Visible = on
		-- the active tab runs into the page
		tab.button.Size = UDim2.new(1, if on then 0 else -8, 0, tab.button.Size.Y.Offset)
	end
end

-- Fresh padded page for a panel or a tab.
function Window:clear(): Frame
	for _, child in self.page:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local x, y = if Screen.compact then 10 else 14, if Screen.compact then 8 else 14
	return Kit.group(self.page, { Name = "Body", Position = UDim2.fromOffset(x, y), Size = UDim2.new(1, -2 * x, 1, -2 * y) })
end

function Window:close()
	self.maid.clean()
	self.frame.Name = "WindowClosing"
	self.scrim:Destroy()
	Kit.tween(self.pop, 0.13, { Scale = 0.86 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.13, function()
		self.frame:Destroy()
	end)
end

return Window
