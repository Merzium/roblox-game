--!strict
-- The gift of the day: three large cards in plain sight, one to keep. Afterwards, when the next one comes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Flights = require(UI.Flights)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Progress = require(UI.Progress)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Tasks = require(Shared.Config.Tasks)
local Theme = require(UI.Theme)
local T = Locale.t

local MID = Vector2.new(0.5, 0.5)
local LOOK: { [string]: { any } } = { coins = { "coin", "orange" }, gems = { "gem", "blue" }, charm = { "clover", "green" } }
local DAY = 86400

local function amount(gift: any): string
	if gift.coins then
		return Format.number(math.max(gift.coins, math.floor((Store.get("income") or 0) * 60 * gift.minutes)))
	end
	return if gift.gems then tostring(gift.gems) else T("ui_gift_finds", { n = gift.finds })
end

local function choose(ctx: any, taken: (string) -> ())
	local small = ctx.compact
	Kit.text(ctx.body, T("ui_gift_note"), if small then 18 else 20, { Name = "Note", center = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(6, 3), Size = UDim2.new(1, -12, 0, if small then 18 else 20) })
	local buttons: { Kit.Button } = {}
	for i, gift: any in Tasks.GIFTS do
		local n = #Tasks.GIFTS
		local icon, color = LOOK[gift.id][1], LOOK[gift.id][2]
		local card = Kit.card(ctx.body, { Name = "Gift_" .. gift.id, Position = UDim2.new((i - 1) / n, if i == 1 then 2 else 6, 0, 32), Size = UDim2.new(1 / n, -8, 1, -34) })
		local foot = if small then 158 else 226
		local bed = Kit.box(card, { Name = "Bed", BackgroundColor3 = Theme.ramp[color].face:Lerp(Theme.ink, 0.45), ClipsDescendants = true, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -foot), radius = 9 })
		local px = if small then 76 else 150
		for k = 0, 2 do -- light behind it
			Kit.box(bed, { BackgroundColor3 = Theme.ramp[color].face, BackgroundTransparency = 0.45, Rotation = k * 60 + 15, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(px * 3.4, px * 0.24) })
		end
		local pic = Icons.new(bed, icon, px, { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), ZIndex = 2 })
		local y, big, text = -foot + 12, if small then 26 else 38, if small then 15 else 18
		Kit.text(card, amount(gift), big, { Name = "Amount", outlined = true, center = true, TextColor3 = Theme.gold, Position = UDim2.new(0, 6, 1, y), Size = UDim2.new(1, -12, 0, big) })
		Kit.text(card, T("gift_desc_" .. gift.id), text, { Name = "What", wrap = true, center = true, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.new(0, 8, 1, y + big + 2), Size = UDim2.new(1, -16, 0, if small then 52 else 80) })
		local button: Kit.Button
		button = Kit.button(card, { Name = "Choose_" .. gift.id, text = T("ui_gift_choose"), textSize = if small then 20 else 24, color = color, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, if small then 54 else 64), onClick = function()
			for _, other in buttons do
				other.setEnabled(other == button)
			end
			local data = Request(button, "ClaimGift", gift.id)
			if data then
				Flights.go(pic, "coin", if gift.coins then 6 else 0)
				Flights.go(pic, "gem", gift.gems or 0)
				Kit.scale(pic, 1.35, 0.1)
				task.delay(0.1, Kit.scale, pic, 0, 0.35, Enum.EasingStyle.Quad)
				task.wait(0.5)
				taken(gift.id)
			else
				for _, other in buttons do
					other.setEnabled(true)
				end
			end
		end })
		table.insert(buttons, button)
	end
end

local function wait(ctx: any, got: string?)
	local small = ctx.compact
	local g = Kit.group(ctx.body, { Name = "Taken", AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.new(1, -20, 0, if small then 230 else 330) })
	local px = if small then 110 else 170
	local bed = Kit.box(g, { BackgroundColor3 = Theme.well, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(px * 1.7, px * 1.05), radius = px })
	local pic = Icons.new(bed, if got then LOOK[got][1] else "gift", px * 0.8, { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5) })
	if got then
		Kit.scale(pic, 0.3, 0)
		Kit.scale(pic, 1, 0.45, Enum.EasingStyle.Back)
	end
	local y, title, text = px * 1.05 + 12, if small then 30 else 40, if small then 18 else 22
	Kit.text(g, T("ui_gift_taken"), title, { Name = "Title", title = true, center = true, TextColor3 = Theme.gold, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, title) })
	local now = workspace:GetServerTimeNow()
	Kit.text(g, T("ui_gift_next", { time = Format.time((now // DAY + 1) * DAY - now) }), text, { Name = "Next", center = true, TextColor3 = Theme.text, Position = UDim2.fromOffset(0, y + title + 8), Size = UDim2.new(1, 0, 0, text) })
	local charm = Store.get("charm") or 0
	if charm > 0 then
		Kit.text(g, T("ui_gift_charm", { n = charm }), text, { Name = "Charm", center = true, TextColor3 = Theme.good, Position = UDim2.fromOffset(0, y + title + text + 18), Size = UDim2.new(1, 0, 0, text) })
	end
end

return function(ctx: any)
	local function draw(got: string?)
		ctx.body:ClearAllChildren()
		if got or not Progress.gift() then
			wait(ctx, got)
		else
			choose(ctx, draw)
		end
	end
	draw(nil)
end
