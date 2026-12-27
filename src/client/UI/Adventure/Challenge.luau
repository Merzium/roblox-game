--!strict
-- The entity in front of you that has to be won: how it is, one line of what to do, and how it is going.
--   restless  one footstep per jump it has left     sealed  one stone each, lit or not, and the time left
--   watching  its eye, open or closed, large
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Screen = require(UI.Screen)
local Tempers = require(Shared.Config.Tempers)
local Theme = require(UI.Theme)
local Types = require(script.Parent.types)
local T = Locale.t

local Challenge = {}
local ICON = { restless = "hop", sealed = "seal", watching = "eye" }
local MID = Vector2.new(0.5, 0.5)
local root: Frame
local state: Types.Challenge? = nil
local hidden = false
local card: any = nil -- { root, key, update }

local function build(s: Types.Challenge): any
	local small = Screen.compact
	local w, h = if small then 370 else 520, if small then 72 else 88
	local plate = Kit.plate(root, { Name = "Challenge", ZIndex = 9, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if small then -90 else -112), Size = UDim2.fromOffset(w, h), radius = 14, gems = true })
	local pop = Kit.new("UIScale", { Scale = 0.6 }, plate)
	Kit.tween(pop, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	local bed = h - 16
	local well = Kit.box(plate, { Name = "Well", BackgroundColor3 = Theme.honour, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(bed, bed), radius = 10, line = 2.5 })
	local icon = Icons.new(well, ICON[s.temper], bed - 10, { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5) })
	local n = if s.temper == "watching" then 0 else s.total or 0
	local size = if small then 26 else 34
	local side = if n > 0 then n * (size + 4) + 12 else 14
	local title, line = if small then 19 else 24, if small then 15 else 18
	local name = Kit.text(plate, "", title, { Name = "Name", outlined = true, TextColor3 = Theme.gold, Position = UDim2.fromOffset(h + 2, if small then 7 else 9), Size = UDim2.new(1, -h - 2 - side, 0, title) })
	local what = Kit.text(plate, "", line, { Name = "What", wrap = true, TextColor3 = Theme.white, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(h + 2, if small then 29 else 37), Size = UDim2.new(1, -h - 4 - side, 0, if small then 36 else 43) })
	local dots: { Frame } = {}
	for i = 1, n do
		local dot = Kit.box(plate, { Name = "Dot", AnchorPoint = MID, Position = UDim2.new(1, -side + 2 + (i - 0.5) * (size + 4), 0.5, 0), Size = UDim2.fromOffset(size, size), radius = if s.temper == "sealed" then 8 else size, line = 2.5 })
		dots[i] = dot
	end
	local bar, fill: Frame? = nil, nil
	if s.temper == "sealed" then
		bar = Kit.box(plate, { Name = "SealTime", Visible = false, ZIndex = 5, BackgroundColor3 = Theme.ink, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, -40, 0, 12), radius = 6, line = 2.5 })
		fill = Kit.box(bar, { BackgroundColor3 = Theme.coin, Size = UDim2.fromScale(1, 1), radius = 6 })
	end

	local on: { [number]: boolean? } = {}
	local ends, turn = 0, 0
	local function light(i: number, lit: boolean)
		if on[i] == lit then
			return
		end
		local first = on[i] == nil
		on[i] = lit
		local dot = dots[i]
		dot.BackgroundColor3 = if lit then (if s.temper == "sealed" then Theme.gem else Theme.money) else Theme.well
		for _, child in dot:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		if lit then
			Icons.new(dot, "check", size - 10, { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5) })
			if not first then
				Kit.scale(dot, 1.5, 0.06)
				task.delay(0.06, Kit.scale, dot, 1, 0.35, Enum.EasingStyle.Back)
			end
		end
	end
	-- the eye follows the clock of the server, one task per change
	local function watch(now: Types.Challenge)
		turn += 1
		local mine = turn
		while plate.Parent and mine == turn and not now.won do
			local open, left = Tempers.looking(workspace:GetServerTimeNow(), now.phase or 0, now.tier)
			Icons.set(icon, if open then "eye" else "shut", if open then nil else Theme.ramp.purple.face:Lerp(Theme.white, 0.35))
			well.BackgroundColor3 = if open then Theme.ramp.red.face else Theme.ramp.green.lip
			what.Text = T(if open then "ui_watch_stop" else "ui_watch_go")
			name.TextColor3 = if open then Theme.bad else Theme.money
			Kit.scale(well, 1.15, 0.05)
			task.delay(0.05, Kit.scale, well, 1, 0.25, Enum.EasingStyle.Back)
			task.wait(left + 0.02)
		end
	end
	local function update(now: Types.Challenge)
		local won = now.won == true
		name.Text = T("temper_" .. now.temper) -- whose it is stands in front of you, with its own label
		plate.BackgroundColor3 = if won then Theme.mine else Theme.navy
		if won then
			turn += 1
			name.TextColor3 = Theme.money
			what.Text = T("ui_tamed")
			Icons.set(icon, "check")
			well.BackgroundColor3 = Theme.ramp.green.face
		elseif now.temper == "watching" then
			task.spawn(watch, now)
		else
			what.Text = T("temper_desc_" .. now.temper)
		end
		for i in dots do
			light(i, won or (if now.lit and now.temper == "sealed" then bit32.btest(now.lit, bit32.lshift(1, i - 1)) else i <= (now.done or 0)))
		end
		if bar and fill then
			local till = if won then 0 else now.ends or 0
			if till ~= ends then
				ends = till
				local left = till - workspace:GetServerTimeNow()
				bar.Visible = left > 0
				if left > 0 then
					fill.Size = UDim2.fromScale(math.min(1, left / Tempers.sealed.seconds[now.tier]), 1)
					game:GetService("TweenService"):Create(fill, TweenInfo.new(left, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) }):Play()
				end
			end
		end
	end
	return { root = plate, pop = pop, update = update }
end

local function draw()
	local s = if hidden then nil else state
	local key = if s then `{s.temper}|{s.species}|{s.mutation}|{s.total}` else ""
	if card and card.key ~= key then
		local old = card
		card = nil
		old.root.Name = "ChallengeGone"
		Kit.tween(old.pop, 0.14, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.14, old.root.Destroy, old.root)
	end
	if s then
		if not card then
			card = build(s)
			card.key = key
		end
		card.update(s)
	end
end

function Challenge.set(s: Types.Challenge?)
	state = s
	draw()
end

function Challenge.setHidden(on: boolean)
	hidden = on
	draw()
end

-- Size or language changed.
function Challenge.start(r: Frame)
	root = r
	if card then
		card.root:Destroy()
		card = nil
	end
	draw()
end

return Challenge
