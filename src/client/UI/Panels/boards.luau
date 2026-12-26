--!strict
-- Global rankings, one tab per board.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Players = game:GetService("Players")
local Request = require(UI.Request)
local Stats = require(UI.Stats)
local Theme = require(UI.Theme)
local T = Locale.t

local BOARD = { coins = { icon = "coin", note = "ui_board_coins" }, plot = { icon = "home", note = "ui_board_plot" }, best = { icon = "crown", note = "ui_board_best" }, defended = { icon = "shield", note = "ui_board_defended" } }
local MEDAL = { Color3.fromRGB(255, 196, 46), Color3.fromRGB(176, 190, 214), Color3.fromRGB(214, 140, 84) }

return {
	icon = "trophy",
	title = function()
		return T("ui_title_boards")
	end,
	tabs = function()
		return { { id = "mine", icon = "chart", label = T("ui_tab_mine") }, { id = "coins", icon = "coin", label = T("ui_tab_coins") }, { id = "plot", icon = "home", label = T("ui_tab_plot") }, { id = "best", icon = "crown", label = T("ui_tab_best") }, { id = "defended", icon = "shield", label = T("ui_tab_defended") } }
	end,
	build = function(ctx)
		if ctx.tab == "mine" then
			Stats(ctx)
			return
		end
		local board = BOARD[ctx.tab]
		Kit.text(ctx.body, T(board.note), 18, { Name = "Note", TextColor3 = Theme.soft, Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 18) })
		local holder = Kit.group(ctx.body, { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30) })
		local empty = Kit.empty(ctx.body, board.icon, T("ui_loading"))
		ctx.maid.add(task.spawn(function()
			local data = Request(nil, "GetBoards")
			if not empty.Parent then
				return -- closed meanwhile
			end
			local rows = if type(data) == "table" then data[ctx.tab] or {} else {}
			if #rows == 0 then
				(empty:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = T("ui_board_empty")
				return
			end
			empty.Visible = false
			local scroll = Kit.scroll(holder, {})
			Kit.list(scroll, 6)
			for i, row in rows do
				local me = row.name == Players.LocalPlayer.DisplayName
				local card = Kit.card(scroll, { Name = "Rank" .. i, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = if me then Theme.next else nil })
				local medal = Kit.box(card, { BackgroundColor3 = MEDAL[i] or Theme.well, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(40, 40), radius = 20 })
				Kit.text(medal, tostring(i), 22, { center = true, outlined = MEDAL[i] ~= nil, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.new(1, -8, 0, 22) })
				Kit.text(card, row.name, 21, { Name = "Name", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 64, 0.5, 0), Size = UDim2.new(1, -64 - 190, 0, 21) })
				Icons.new(card, board.icon, 32, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -124, 0.5, 0) })
				Kit.text(card, Format.number(row.value), 22, { Name = "Value", align = "right", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(100, 22) })
			end
		end))
	end,
}
