--!strict
-- The entrance of a Legendary or better entity just picked up. The world darkens between two bars, the entity comes out
-- of its own light and its name is carved below. It never takes the controls away: it leaves by itself, or with a tap.
--   Legendary, Mythic: turning rays · Divine, Celestial: rings of light · Forbidden: red cuts, trembling
--   Secret: total eclipse, a black figure among stars, and only then its real look
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Logic.Economy)
local Kit = require(script.Parent.Kit)
local Known = require(script.Parent.Known)
local Locale = require(Shared.Locale)
local Origins = require(Shared.Config.Origins)
local Parts = require(script.Parent.Parts)
local Portrait = require(script.Parent.Portrait)
local Screen = require(script.Parent.Screen)
local Species = require(Shared.Config.Species)
local Theme = require(script.Parent.Theme)
local T = Locale.t

local Reveal = {}
Reveal.FROM = 5 -- rarity order
local DIVINE, FORBIDDEN, SECRET = 7, 9, 10
local OUT = 0.25
local TAP = { [Enum.UserInputType.MouseButton1] = true, [Enum.UserInputType.Touch] = true, [Enum.UserInputType.Gamepad1] = true }
local current: (() -> ())? = nil

local function middle(parent: Instance, props: { [string]: any }): Frame
	props.AnchorPoint, props.Position = Vector2.new(0.5, 0.5), props.Position or UDim2.fromScale(0.5, 0.5)
	return Kit.box(parent, props)
end

-- n beams through the centre, each fading towards its ends.
local function rays(parent: Frame, n: number, color: Color3, length: number, width: number): Frame
	local g = Kit.group(parent, { Name = "Rays", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(2, 2) })
	for i = 1, n do
		local ray = middle(g, { BackgroundColor3 = color, Rotation = (i - 1) * 180 / n, Size = UDim2.fromOffset(length, if i % 2 == 0 then width else width * 0.45) })
		Kit.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.72), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.65, 0.72), NumberSequenceKeypoint.new(1, 1) }) }, ray)
	end
	return g
end

-- Empty circles that grow out of the centre.
local function ring(parent: Frame, color: Color3, size: number, delay: number, thickness: number)
	local r = middle(parent, { Name = "Ring", BackgroundTransparency = 1, Size = UDim2.fromOffset(size * 0.3, size * 0.3), radius = 1000 })
	local line = Kit.stroke(r, thickness, color)
	line.Transparency = 1
	task.delay(delay, function()
		line.Transparency = 0.1
		Kit.tween(r, 0.7, { Size = UDim2.fromOffset(size, size) }, Enum.EasingStyle.Quint)
		Kit.tween(line, 1.6, { Transparency = 0.55 })
	end)
end

function Reveal.close()
	if current then
		current()
	end
end

function Reveal.show(root: Frame, id: string, mutation: string)
	Reveal.close()
	local species = Species.byId[id]
	local rarity = Economy.rarityOf(id)
	local order, color, small = rarity.order, rarity.color, Screen.compact
	local secret = order == SECRET
	local stay = if secret then 5 else 2.6 + (order - Reveal.FROM) * 0.2
	local size = if small then 190 else 320 -- of the entity
	local maid = Kit.maid()

	local layer = Kit.group(root, { Name = "FoundCard", ZIndex = 40, Size = UDim2.fromScale(1, 1) })
	local dark = middle(layer, { BackgroundColor3 = if secret then Theme.ink else rarity.deep:Lerp(Theme.ink, 0.55), BackgroundTransparency = 1, Size = UDim2.fromScale(1.4, 1.4) })
	Kit.tween(dark, 0.25, { BackgroundTransparency = if secret then 0.06 elseif small then 0.18 else 0.24 })
	local bars = {}
	for i = 0, 1 do
		local bar = Kit.box(layer, { Name = "Bar", BackgroundColor3 = Theme.ink, ZIndex = 3, AnchorPoint = Vector2.new(0.5, 1 - i), Position = UDim2.fromScale(0.5, i), Size = UDim2.new(1.4, 0, 0, 0) })
		Kit.box(bar, { BackgroundColor3 = color, AnchorPoint = Vector2.new(0, 1 - i), Position = UDim2.fromScale(0, 1 - i), Size = UDim2.new(1, 0, 0, 3) })
		bar.AnchorPoint = Vector2.new(0.5, i)
		Kit.tween(bar, 0.35, { Size = UDim2.new(1.4, 0, 0, if small then 34 else 74) }, Enum.EasingStyle.Quint)
		bars[i + 1] = bar
	end

	local stage = Kit.group(layer, { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if small then 0.36 else 0.4), Size = UDim2.fromOffset(size, size), ZIndex = 2 })
	local pop = Kit.new("UIScale", { Scale = 0.2 }, stage)
	Kit.tween(pop, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)

	if order == FORBIDDEN then
		for i, a in { 24, 58, 117, 151 } do -- cuts through reality
			local cut = middle(stage, { Name = "Cut", BackgroundColor3 = Theme.ink, Rotation = a, Size = UDim2.fromOffset(0, 22), line = 3, lineColor = color })
			task.delay(i * 0.09, function()
				Kit.tween(cut, 0.18, { Size = UDim2.fromOffset(size * 3.4, if i % 2 == 0 then 10 else 20) }, Enum.EasingStyle.Quint)
			end)
		end
	else
		local wheel = rays(stage, if order >= DIVINE then 8 else 6, color:Lerp(Theme.white, 0.25), size * 3.6, size * 0.2)
		if secret then -- the light only escapes once the eclipse breaks
			wheel.Visible = false
			task.delay(1.6, function()
				wheel.Visible = true
			end)
		end
		Kit.tween(wheel, stay + 1, { Rotation = 50 }, Enum.EasingStyle.Linear)
	end
	if order == DIVINE or order == DIVINE + 1 then
		for i = 1, 3 do
			ring(stage, color:Lerp(Theme.white, 0.3), size * (0.9 + i * 0.32), 0.15 + i * 0.14, 6 - i)
		end
	end

	-- the disc the entity comes out of; for a secret one, a black sun
	local disc = middle(stage, { Name = "Disc", BackgroundColor3 = if secret or order == FORBIDDEN then Theme.ink else color, Size = UDim2.fromScale(0.94, 0.94), radius = 1000, line = 6, lineColor = if order >= FORBIDDEN then color else Theme.ink })
	if not (secret or order == FORBIDDEN) then
		Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rarity.deep:Lerp(color, 0.25), Theme.white) }, disc)
	end
	if secret then
		for i = 1, 16 do
			local a, r = i * 2.4, 0.62 + (i * 37 % 60) / 100
			local star = middle(stage, { Name = "Star", BackgroundColor3 = Theme.white, BackgroundTransparency = 1, Position = UDim2.fromScale(0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r * 0.8), Size = UDim2.fromOffset(3 + i % 3 * 2, 3 + i % 3 * 2), radius = 6 })
			task.delay(0.3 + i * 0.05, function()
				Kit.tween(star, 0.4, { BackgroundTransparency = 0.1 })
			end)
		end
	end
	local view = Portrait.new(stage, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.12, 1.12), ZIndex = 4 })
	Portrait.set(view, id, 1, mutation, secret)
	local flash = middle(stage, { Name = "Flash", BackgroundColor3 = Theme.white, BackgroundTransparency = if secret then 1 else 0, ZIndex = 5, Size = UDim2.fromScale(0.94, 0.94), radius = 1000 })
	Kit.tween(flash, 0.45, { BackgroundTransparency = 1 })
	if secret then
		task.delay(1.6, function()
			flash.BackgroundTransparency = 0
			Portrait.set(view, id, 1, mutation)
			Kit.tween(flash, 0.7, { BackgroundTransparency = 1, Size = UDim2.fromScale(2.4, 2.4) })
			ring(stage, Theme.white, size * 2.2, 0, 5)
		end)
	elseif order == FORBIDDEN then
		for i = 1, 8 do
			task.delay(i * 0.06, function()
				stage.Rotation = if i == 8 then 0 else (if i % 2 == 0 then 1 else -1) * (2.4 - i * 0.28)
			end)
		end
	end

	-- the name
	local titleSize = if small then 50 else 86
	local text = Kit.group(layer, { Name = "Text", ZIndex = 4, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if small then -40 else -92), Size = UDim2.new(0.9, 0, 0, if small then 142 else 214), Visible = false })
	local lift = Kit.new("UIScale", { Scale = 0 }, text)
	local tag = Kit.group(text, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(if small then 240 else 320, if small then 26 else 34) })
	Parts.rarity(tag, rarity.id, { Position = UDim2.fromScale(0, 0), Size = UDim2.new(0.5, -5, 1, 0) }, if small then 16 else 21)
	local origin = Origins.byId[species.origin]
	local born = Kit.box(tag, { BackgroundColor3 = origin.color:Lerp(Theme.ink, 0.72), Position = UDim2.new(0.5, 5, 0, 0), Size = UDim2.new(0.5, -5, 1, 0), radius = 6, line = 2, lineColor = origin.color })
	Kit.text(born, T("origin_" .. origin.id), if small then 16 else 21, { center = true, TextColor3 = origin.color:Lerp(Theme.white, 0.35), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, if small then 16 else 21) })
	local o = { species = id, mutation = mutation, level = 1, echo = false }
	Kit.text(text, Parts.name(o), titleSize, { Name = "Name", title = true, outlined = true, center = true, TextColor3 = color:Lerp(Theme.white, 0.45), Position = UDim2.fromOffset(0, if small then 34 else 44), Size = UDim2.new(1, 0, 0, titleSize) })
	Kit.text(text, Parts.rate(Economy.objectIncome(o)), if small then 26 else 36, { Name = "Rate", outlined = true, center = true, TextColor3 = Theme.money, Position = UDim2.fromOffset(0, if small then 88 else 138), Size = UDim2.new(1, 0, 0, if small then 26 else 36) })
	Kit.text(text, T(if Known(id) then "ui_reveal_skip" else "ui_reveal_new"), if small then 16 else 19, { Name = "Hint", outlined = true, center = true, TextColor3 = Theme.mist, Position = UDim2.fromOffset(0, if small then 122 else 184), Size = UDim2.new(1, 0, 0, if small then 16 else 19) })
	task.delay(if secret then 1.7 else 0.35, function()
		text.Visible = true
		Kit.tween(lift, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)

	local ending = false
	local function close()
		if ending then
			return
		end
		ending = true
		current = nil
		maid.clean()
		Kit.tween(dark, OUT, { BackgroundTransparency = 1 })
		for _, bar in bars do
			Kit.tween(bar, OUT, { Size = UDim2.new(1.4, 0, 0, 0) })
		end
		text:Destroy()
		Kit.tween(pop, OUT, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(OUT, layer.Destroy, layer)
	end
	current = close
	task.delay(stay, close)
	task.delay(if secret then 2 else 0.7, function()
		if not ending then
			maid.add(UserInputService.InputBegan:Connect(function(input)
				if TAP[input.UserInputType] then
					close()
				end
			end))
		end
	end)
end

return Reveal
