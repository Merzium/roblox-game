--!strict
-- The shop window: one module per tab in UI/Shop.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Locale = require(Shared.Locale)
local T = Locale.t

return {
	icon = "cart",
	title = function()
		return T("ui_title_shop")
	end,
	tabs = function()
		return {
			{ id = "seeds", icon = "seed", label = T("ui_tab_seeds") }, { id = "sell", icon = "tag", label = T("ui_tab_sell") },
			{ id = "cosmetics", icon = "crown", label = T("ui_tab_cosmetics") }, { id = "robux", icon = "basket", label = T("ui_tab_robux") },
		}
	end,
	build = function(ctx)
		(require(UI.Shop:FindFirstChild(ctx.tab)) :: any)(ctx)
	end,
}
