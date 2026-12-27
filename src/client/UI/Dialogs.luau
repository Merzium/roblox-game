--!strict
-- Above everything: a yes/no question, and the card of what was just picked up.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Logic.Economy)
local Kit = require(script.Parent.Kit)
local Known = require(script.Parent.Known)
local Locale = require(Shared.Locale)
local Moments = require(script.Parent.Adventure.Moments)
local Parts = require(script.Parent.Parts)
local Portrait = require(script.Parent.Portrait)
local Rarities = require(Shared.Config.Rarities)
local Reveal = require(script.Parent.Reveal)
local Screen = require(script.Parent.Screen)
local Species = require(Shared.Config.Species)
local Theme = require(script.Parent.Theme)
local T = Locale.t

local Dialogs = {}
local root: Frame
local current: (() -> ())? = nil -- closes the open dialog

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

local function shell(w: number, h: number): (Frame, () -> ())
	Dialogs.close()
	local scrim = Kit.new("TextButton", { Name = "Scrim", Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = Theme.ink, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.4, 1.4), ZIndex = 30 }, root)
	local plate = Kit.plate(root, { Name = "Dialog", Active = true, ZIndex = 31, gems = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), radius = 14, line = 4 })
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
	end
	current = close
	scrim.Activated:Connect(close)
	return plate, close
end

-- o: title, text, yes, no?, color? ("green" | "red"), icon?, onYes
function Dialogs.confirm(o: { [string]: any })
	local plate, close = shell(460, 264)
	Kit.text(plate, o.title, 34, { Name = "Title", title = true, outlined = true, TextColor3 = Theme.gold, center = true, Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -40, 0, 34) })
	local page = Kit.box(plate, { BackgroundColor3 = Theme.cream, Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -24, 1, -70), radius = 9, line = 2, lineColor = Theme.edge })
	Kit.text(page, o.text, 21, { Name = "Text", wrap = true, center = true, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(18, 10), Size = UDim2.new(1, -36, 1, -90) })
	Kit.button(page, { Name = "No", text = o.no or T("ui_cancel"), color = "navy", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -12), Size = UDim2.new(0.5, -20, 0, 58), onClick = close })
	Kit.button(page, { Name = "Yes", text = o.yes, color = o.color or "green", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12), Size = UDim2.new(0.5, -20, 0, 58), onClick = function()
		close()
		o.onYes()
	end })
end

-- What was just picked up: pops over the game, never blocks it, leaves by itself. Legendary and better: UI/Reveal.luau.
local foundCard: Frame? = nil
function Dialogs.found(id: string, mutation: string)
	if foundCard then
		foundCard:Destroy()
	end
	Reveal.close()
	if Rarities.byId[Species.byId[id].rarity].order >= Reveal.FROM then
		Moments.push({ key = "found", over = true, show = function(done)
			Reveal.show(root, id, mutation, done)
			return nil
		end })
		return
	end
	local species = Species.byId[id]
	local rarity = Rarities.byId[species.rarity]
	local o = { species = id, mutation = mutation, level = 1, echo = false }
	local card = Kit.group(root, { Name = "FoundCard", ZIndex = 9, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if Screen.compact then 0.575 else 0.45), Size = UDim2.fromOffset(340, 244) })
	foundCard = card
	local pop = Kit.new("UIScale", { Scale = 0.3 }, card)
	local disc = Kit.box(card, { BackgroundColor3 = Theme.white, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(140, 140), radius = 70, line = 5 })
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rarity.deep, rarity.color:Lerp(Theme.white, 0.3)) }, disc)
	Kit.stroke(Kit.box(disc, { BackgroundTransparency = 1, Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10), radius = 65 }), 3, rarity.color:Lerp(Theme.white, 0.35))
	Portrait.set(Portrait.new(disc, { Size = UDim2.fromScale(1, 1), ZIndex = 2 }), id, 1, mutation)
	if not Known(id) then
		local tag = Kit.box(card, { Name = "New", BackgroundColor3 = Theme.ramp.red.face, ZIndex = 3, Rotation = -8, Position = UDim2.fromOffset(38, 6), Size = UDim2.fromOffset(96, 30), radius = 7, line = 3 })
		Kit.text(tag, T("ui_new"), 20, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, 20) })
	end
	Kit.text(card, Parts.name(o), 34, { Name = "Name", title = true, outlined = true, center = true, Position = UDim2.fromOffset(0, 144), Size = UDim2.new(1, 0, 0, 34) })
	Kit.text(card, T("rarity_" .. species.rarity), 26, { Name = "Rarity", outlined = true, center = true, TextColor3 = rarity.color, Position = UDim2.fromOffset(0, 180), Size = UDim2.new(1, 0, 0, 26) })
	Kit.text(card, Parts.rate(Economy.objectIncome(o)), 28, { Name = "Rate", outlined = true, center = true, TextColor3 = Theme.money, Position = UDim2.fromOffset(0, 210), Size = UDim2.new(1, 0, 0, 28) })
	Kit.tween(pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(1.1 + 0.25 * rarity.order, function()
		if card.Parent then
			Kit.tween(pop, 0.15, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.15)
			card:Destroy()
		end
	end)
end

return Dialogs
