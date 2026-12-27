--!strict
-- The keeper: talents to spend points on, the road of powers and ranks, and the trials with their medals.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UI = script.Parent.Parent
local Locale = require(ReplicatedStorage.Shared.Locale)
local Road = require(UI.Growth.Road)
local Talents = require(UI.Growth.Talents)
local Trials = require(UI.Growth.Trials)
local T = Locale.t

return {
	icon = "star",
	title = function()
		return T("ui_title_growth")
	end,
	tabs = function()
		return { { id = "path", icon = "boot", label = T("ui_tab_path") }, { id = "talents", icon = "tree", label = T("ui_tab_talents") }, { id = "trials", icon = "ring", label = T("ui_tab_trials") } }
	end,
	build = function(ctx)
		(if ctx.tab == "talents" then Talents elseif ctx.tab == "trials" then Trials else Road :: any)(ctx)
	end,
}
