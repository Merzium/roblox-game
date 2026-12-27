--!strict
-- The three races: the island each one runs through, the medal won, the best time and the three times to beat.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Art = require(UI.Art)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Race = require(UI.Adventure.Race)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local Trials = require(Shared.Config.Trials)
local T = Locale.t

return function(ctx: any)
	local small = ctx.compact
	Kit.text(ctx.body, T("ui_trials_note"), if small then 17 else 19, { Name = "Note", TextColor3 = Theme.soft, Position = UDim2.fromOffset(6, 2), Size = UDim2.new(1, -12, 0, if small then 17 else 19) })
	local cards = {}
	for i, trial in Trials.list do
		local n = #Trials.list
		local card = Kit.card(ctx.body, { Name = "Trial_" .. trial.id, Position = UDim2.new((i - 1) / n, if i == 1 then 2 else 6, 0, 32), Size = UDim2.new(1 / n, -8, 1, -34) })
		local foot = if small then 204 else 262
		local art = Kit.group(card, { Name = "Art", ClipsDescendants = true, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(1, -14, 1, -foot) })
		Art.island(art, Art.scenes[trial.id], if small then 118 else 210)
		local medal = Icons.new(art, "medal", if small then 62 else 96, { ZIndex = 5, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -6, 1, -4), tint = Race.NONE })
		local y = -foot + 12
		Kit.text(card, T("trial_" .. trial.id), if small then 19 else 24, { Name = "Name", center = true, Position = UDim2.new(0, 8, 1, y), Size = UDim2.new(1, -16, 0, if small then 19 else 24) })
		local best = Kit.text(card, "", if small then 24 else 34, { Name = "Best", outlined = true, center = true, Position = UDim2.new(0, 8, 1, y + (if small then 24 else 32)), Size = UDim2.new(1, -16, 0, if small then 24 else 34) })
		local rows: { any } = {}
		local rowH = if small then 23 else 33
		for m = 3, 1, -1 do -- gold on top
			local row = Kit.group(card, { Name = "Row" .. m, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -72 - (m - 1) * rowH), Size = UDim2.new(1, -24, 0, rowH - 2) })
			local pic = Icons.new(row, "medal", rowH - 4, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), tint = Race.NONE })
			local label = Kit.text(row, T("ui_trial_under", { n = trial.times[m] }), if small then 16 else 19, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, rowH + 6, 0.5, 0), Size = UDim2.new(1, -rowH - 64, 0, if small then 16 else 19) })
			local prize = Kit.group(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.new(0, 52, 1, 0) })
			Icons.new(prize, "gem", rowH - 9, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5) })
			local gems = Kit.text(prize, tostring(Trials.GEMS[m]), if small then 16 else 19, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, rowH - 5, 0.5, 0), Size = UDim2.new(1, -rowH + 5, 0, if small then 16 else 19) })
			local done = Icons.new(row, "check", rowH - 9, { Name = "Done", Visible = false, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), tint = Theme.good })
			rows[m] = { pic = pic, label = label, prize = prize, gems = gems, done = done }
		end
		local go: Kit.Button
		go = Kit.button(card, { Name = "Go_" .. trial.id, textSize = 22, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, 56), onClick = function()
			if (Store.get("biomes") or {})[trial.id] ~= true then
				Nav.open("map", { tab = "worlds" })
			elseif Request(go, "Travel", trial.id) then
				Nav.close()
			end
		end })
		cards[trial.id] = { medal = medal, best = best, rows = rows, go = go }
	end
	local function refresh()
		local mine, open = Store.get("trials") or {}, Store.get("biomes") or {}
		for id, c in cards do
			local r = mine[id]
			local won = if r then r.medal or 0 else 0
			Icons.set(c.medal, "medal", Race.MEDAL[won] or Race.NONE)
			c.medal.Visible = won > 0
			local time = r and (r.best or 0) > 0
			c.best.Text = if time then Race.time(r.best) else T("ui_trial_none")
			c.best.TextColor3 = if time then Theme.bone else Theme.soft
			for m, row in c.rows do
				Icons.set(row.pic, "medal", if m <= won then Race.MEDAL[m] else Race.NONE)
				row.label.TextColor3 = if m <= won then Race.MEDAL[m]:Lerp(Theme.white, 0.2) else Theme.soft
				row.prize.Visible, row.done.Visible = m > won, m <= won -- gems are paid once per medal
			end
			local free = open[id] == true
			c.go.setText(T(if free then "ui_go" else "ui_see_map"))
			c.go.setColor(if free then "orange" else "navy")
		end
	end
	for _, key in { "trials", "biomes" } do
		ctx.maid.add(Store.changed(key, refresh))
	end
	refresh()
end
