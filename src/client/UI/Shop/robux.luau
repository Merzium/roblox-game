--!strict
-- Robux: passes and products with their exact contents. No offers, no timers, nothing random.
-- robloxId 0 = the product does not exist yet, so the button only says "Soon".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Products = require(Shared.Config.Products)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local ROBUX = "\u{E002}" -- Robux glyph of the Roblox fonts
local ICON = { vip = "crown", den = "den", themes = "home", effects = "star", decor = "statue", fireworks = "firework", looks = "bag", gems1 = "gem", gems2 = "gem", gems3 = "gem" }
local prices: { [string]: number } = {} -- what Roblox charges this player (regional prices)

local function askPrice(key: string, id: number, kind: Enum.InfoType, done: (number) -> ())
	if prices[key] then
		done(prices[key])
		return
	end
	task.spawn(function()
		local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, kind)
		if ok and info and info.PriceInRobux then
			prices[key] = info.PriceInRobux :: any
			done(prices[key])
		end
	end)
end

return function(ctx: any)
	Kit.text(ctx.body, T("ui_robux_note"), 17, { Name = "Note", wrap = true, TextYAlignment = Enum.TextYAlignment.Center, TextColor3 = Theme.soft, Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 38) })
	local holder = Kit.group(ctx.body, { Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46) })
	local scroll = Kit.scroll(holder, {})
	Kit.grid(scroll, 2, if ctx.compact then 142 else 112, 10)
	local owned = {}
	local function card(p: any, order: number, pass: boolean)
		local prefix = if pass then "pass" else "product"
		local c = Kit.card(scroll, { Name = "Robux_" .. p.key, LayoutOrder = order })
		local well = Kit.box(c, { BackgroundColor3 = Theme.navy, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, 76, 1, -16), radius = 12 })
		Icons.new(well, ICON[p.key], 56, {
			tint = if ICON[p.key] == "star" then Theme.coin else nil,
		 AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		Kit.text(c, T(`{prefix}_{p.key}`), 21, { Position = UDim2.fromOffset(94, 12), Size = UDim2.new(1, -94 - 12, 0, 21) })
		Kit.text(c, T(`{prefix}_desc_{p.key}`), 17, { Name = "Contents", wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(94, 38), Size = UDim2.new(1, -94 - 122, 1, -44) })
		local ready = p.robloxId ~= 0
		local buy = Kit.button(c, { Name = "Robux_" .. p.key .. "_Buy", text = if ready then `{ROBUX}{p.robux}` else T("ui_soon"), textSize = 22, color = "green", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -10), Size = UDim2.fromOffset(106, 56), onClick = function()
			if pass then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, p.robloxId)
			else
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, p.robloxId)
			end
		end })
		buy.setEnabled(ready)
		if ready then
			askPrice(prefix .. p.key, p.robloxId, if pass then Enum.InfoType.GamePass else Enum.InfoType.Product, function(price)
				if not (pass and (Store.get("passes") or {})[p.key]) then
					buy.setText(`{ROBUX}{price}`)
				end
			end)
		end
		if pass then
			owned[p.key] = buy
		end
	end
	for i, p in Products.passes do
		card(p, i, true)
	end
	for i, p in Products.products do
		card(p, 100 + i, false)
	end
	ctx.maid.add(Store.changed("passes", function(passes)
		for key, button in owned do
			if passes[key] then
				button.setText(T("ui_yours"))
				button.setEnabled(false)
			end
		end
	end))
end
