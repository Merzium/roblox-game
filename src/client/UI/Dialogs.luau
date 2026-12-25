--!strict
-- Small centred dialogs above everything: a yes/no question and the "you discovered..." reward card.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Forms = require(Shared.Config.Forms)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Locale = require(Shared.Locale)
local Portrait = require(script.Parent.Portrait)
local Rarities = require(Shared.Config.Rarities)
local Species = require(Shared.Config.Species)
local Theme = require(script.Parent.Theme)
local T = Locale.t

local Dialogs = {}
local root: Frame
local current: (() -> ())? = nil -- closes the open dialog
local rewards: { { [string]: any } } = {} -- reward cards wait for each other

function Dialogs.start(r: Frame)
	root = r
end
function Dialogs.isOpen(): boolean
	return current ~= nil
end
function Dialogs.close()
	if current then
		current()
	end
end

local showReward: () -> ()

local function shell(w: number, h: number): (Frame, () -> ())
	Dialogs.close()
	local scrim = Kit.new("TextButton", { Name = "Scrim", Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = Theme.ink, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.4, 1.4), ZIndex = 30 }, root)
	local plate = Kit.box(root, { Name = "Dialog", Active = true, ZIndex = 31, BackgroundColor3 = Theme.navy, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), radius = 24, line = 4 })
	local pop = Kit.new("UIScale", { Scale = 0.8 }, plate)
	Kit.tween(pop, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	Kit.tween(scrim, 0.15, { BackgroundTransparency = 0.45 })
	local function close()
		if current == nil then
			return
		end
		current = nil
		scrim:Destroy()
		plate:Destroy()
		task.defer(showReward)
	end
	current = close
	scrim.Activated:Connect(close)
	return plate, close
end

-- o: title, text, yes, no?, color? ("green" | "red"), icon?, onYes
function Dialogs.confirm(o: { [string]: any })
	local plate, close = shell(460, 264)
	Kit.text(plate, o.title, 30, { Name = "Title", outlined = true, center = true, Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -40, 0, 30) })
	local page = Kit.box(plate, { BackgroundColor3 = Theme.cream, Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -24, 1, -70), radius = 16, line = 3 })
	Kit.text(page, o.text, 21, { Name = "Text", wrap = true, center = true, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -36, 1, -90) })
	Kit.button(page, { Name = "No", text = o.no or T("ui_cancel"), color = "navy", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(0.5, -20, 0, 58), onClick = close })
	Kit.button(page, { Name = "Yes", text = o.yes, color = o.color or "green", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.new(0.5, -20, 0, 58), onClick = function()
		close()
		o.onYes()
	end })
end

function showReward()
	local r = if current then nil else table.remove(rewards, 1)
	if not r then
		return -- nothing new, or one is on screen: its close button calls this again
	end
	local species = Species.byId[r.species]
	local rarity = Rarities.byId[species.rarity]
	local plate, close = shell(400, 420)
	Kit.text(plate, T(r.title), 32, { Name = "Title", outlined = true, center = true, TextColor3 = Theme.coin, Position = UDim2.fromOffset(16, 16), Size = UDim2.new(1, -32, 0, 32) })
	local page = Kit.box(plate, { BackgroundColor3 = Theme.cream, Position = UDim2.fromOffset(12, 60), Size = UDim2.new(1, -24, 1, -72), radius = 16, line = 3 })
	local stage = Kit.box(page, { BackgroundColor3 = rarity.color:Lerp(Theme.white, 0.45), Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 186), radius = 12 })
	Kit.box(stage, { BackgroundColor3 = Theme.white, BackgroundTransparency = 0.55, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.54), Size = UDim2.fromOffset(164, 164), radius = 82 })
	for _, at in { { 0.14, 0.24, 26 }, { 0.86, 0.2, 32 }, { 0.1, 0.74, 20 }, { 0.9, 0.7, 24 } } do
		Icons.new(stage, "star", at[3], { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(at[1], at[2]), tint = Theme.coin })
	end
	Portrait.set(Portrait.new(stage, { Size = UDim2.fromScale(1, 1), ZIndex = 2 }), r.species, r.stage or (if r.form == "base" then 3 else 4), r.form, r.mutation)
	Kit.text(page, T("species_" .. r.species), 30, { Name = "Name", center = true, Position = UDim2.fromOffset(12, 206), Size = UDim2.new(1, -24, 0, 30) })
	local line = if r.form == "base" then T("rarity_" .. species.rarity) else T("ui_form_line", { form = T("form_" .. r.form), n = Forms.byId[r.form].income })
	Kit.text(page, line, 20, { Name = "Line", center = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(12, 240), Size = UDim2.new(1, -24, 0, 20) })
	Kit.button(page, { Name = "Yes", text = T("ui_great"), color = "green", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(220, 58), onClick = close })
end

-- r: title (Locale key), species, form, stage?, mutation?
function Dialogs.reward(r: { [string]: any })
	table.insert(rewards, r)
	showReward()
end

return Dialogs
