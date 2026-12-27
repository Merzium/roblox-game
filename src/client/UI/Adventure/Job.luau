--!strict
-- The one thing to do now, under the corner buttons: the tutorial step, and after it the current job with its pay and a
-- button to swap it for another. A finished one celebrates for a moment before the next arrives.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Flights = require(UI.Flights)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Progress = require(UI.Progress)
local Remote = require(UI.Parent.Remote)
local Request = require(UI.Request)
local Screen = require(UI.Screen)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local CHEER = 1.5

return function(f: Frame, maid: Kit.Maid)
	local small = Screen.compact
	local w, h = if small then 254 else 316, if small then 72 else 84
	local bed, text = if small then 44 else 54, if small then 16 else 19
	local swapW = 58
	local x, home = Screen.w - 16, Screen.top + (if small then 4 else 12)
	local g = Kit.plate(f, { Name = "Goal", Visible = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(x, home), Size = UDim2.fromOffset(w, h), radius = 12 })
	local well = Kit.box(g, { Name = "Well", BackgroundColor3 = Theme.well, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(bed, bed), radius = 9, line = 2 })
	local icon = Icons.new(well, "home", bed - 10, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	local label = Kit.text(g, "", text, { Name = "GoalText", wrap = true, TextColor3 = Theme.white, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(bed + 18, 5), Size = UDim2.new(1, -bed - 28, 0, math.floor(text * 2.35)) })
	local y = h - (if small then 24 else 27)
	local bar, setBar = Kit.bar(g, Theme.ramp.green.face, { dark = true, Name = "GoalBar", Position = UDim2.fromOffset(bed + 18, y), Size = UDim2.fromOffset(100, if small then 15 else 17) })
	local pay = Kit.group(g, { Name = "Pay", Position = UDim2.fromOffset(0, y - 2), Size = UDim2.fromOffset(if small then 66 else 78, 20) })
	Icons.new(pay, "coin", if small then 17 else 20, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5) })
	local coins = Kit.text(pay, "", if small then 15 else 17, { Name = "PayText", outlined = true, TextColor3 = Theme.coin, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, if small then 21 else 25, 0.5, 0), Size = UDim2.new(1, if small then -21 else -25, 0, if small then 15 else 17) })
	local swap: Kit.Button
	swap = Kit.button(g, { Name = "SwapTask", icon = "swap", iconSize = 28, color = "navy", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -7, 0.5, 0), Size = UDim2.fromOffset(swapW - 2, 54), onClick = function()
		Request(swap, "SwapTask")
	end })
	local edge = (g :: any).Hairline:FindFirstChildOfClass("UIStroke") :: UIStroke
	local cheering = false
	local last = ""

	local function refresh()
		if cheering then
			return
		end
		local q = Progress.current()
		g.Visible = q ~= nil
		if not q then
			return
		end
		local key = `{q.id}:{q.base}`
		if key ~= last then
			if last ~= "" and not Kit.still() then -- the next one slides in from the edge
				g.Position = UDim2.fromOffset(x + w + 30, home)
				Kit.tween(g, 0.4, { Position = UDim2.fromOffset(x, home) }, Enum.EasingStyle.Back)
			end
			last = key
		end
		Icons.set(icon, Progress.icon(q))
		well.BackgroundColor3 = if q.big then Theme.ramp.orange.face else Theme.well
		edge.Color, edge.Transparency = if q.big then Theme.coin else Theme.gold, if q.big then 0 else 0.6
		g.BackgroundColor3 = if q.big then Theme.next else Theme.navy
		label.Text = q.text
		local right = if q.job then swapW + 12 else 12
		label.Size = UDim2.new(1, -bed - 20 - right, 0, label.Size.Y.Offset)
		local room = w - bed - 18 - right
		local payW = pay.Size.X.Offset
		bar.Size = UDim2.fromOffset(room - payW - 6, bar.Size.Y.Offset)
		pay.Position = UDim2.fromOffset(bed + 18 + room - payW, y - 2)
		setBar(q.have / q.goal, `{Format.number(q.have)} / {Format.number(q.goal)}`)
		coins.Text = Format.number(q.coins)
		swap.root.Visible = q.job == true
		well.Size = UDim2.fromOffset(bed, h - 18)
	end
	for _, key in { "quests", "stats", "task", "income", "talents" } do
		maid.add(Store.changed(key, refresh))
	end
	maid.add(Remote.on("Fx", function(name: string, p: { [string]: any })
		if (name ~= "TaskDone" and name ~= "QuestDone") or not g.Visible or cheering or (name == "QuestDone" and string.sub(p.id or "", 1, 2) ~= "t_") then
			return
		end
		cheering = true
		setBar(1, T("ui_done"))
		Icons.set(icon, "check")
		well.BackgroundColor3 = Theme.ramp.green.face
		swap.root.Visible = false
		Kit.scale(well, 1.25, 0.08)
		task.delay(0.08, Kit.scale, well, 1, 0.35, Enum.EasingStyle.Back)
		if name == "TaskDone" then
			Flights.go(well, "coin", 6)
			Flights.go(well, "gem", p.gems or 0)
			Flights.go(well, "points", if (p.xp or 0) > 0 then 2 else 0)
			coins.Text = `+{Format.number(p.coins or 0)}`
		end
		task.wait(CHEER)
		cheering = false
		if g.Parent then
			refresh()
		end
	end))
end
