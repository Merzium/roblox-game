--!strict
-- A trial while it runs: 3-2-1 in the middle of the screen, then a clock, the rings, and the medal you are still in time for
-- with the time left before it slips away. At the end, a card with the medal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Moments = require(script.Parent.Moments)
local Remote = require(UI.Parent.Remote)
local Screen = require(UI.Screen)
local Theme = require(UI.Theme)
local Trials = require(Shared.Config.Trials)
local Types = require(script.Parent.types)
local T = Locale.t
local rgb = Color3.fromRGB

local Race = {}
Race.MEDAL = { rgb(222, 138, 84), rgb(206, 214, 236), rgb(255, 204, 60) } -- bronze, silver, gold
Race.NONE = rgb(98, 86, 124)
local state: Types.Trial? = nil
local root: Frame
local count = 0 -- the countdown on screen
local MID = Vector2.new(0.5, 0.5)

function Race.start(r: Frame)
	root = r
end
function Race.running(): boolean
	return state ~= nil
end

-- "0:31.4"
function Race.time(seconds: number): string
	return string.format("%d:%04.1f", seconds // 60, math.floor(seconds % 60 * 10) / 10)
end

-- Best medal still possible at `t` seconds, and when it stops being so.
function Race.course(id: string, t: number): (number, number, number)
	local times = Trials.byId[id].times
	for m = 3, 1, -1 do
		if t <= times[m] then
			return m, times[m], if m == 3 then 0 else times[m + 1]
		end
	end
	return 0, 0, 0
end

function Race.banner(stack: Frame): () -> ()
	local small = Screen.compact
	local f = Kit.plate(stack, { Name = "Trial", LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 78), gems = true })
	local medal = Icons.new(f, "medal", 58, { Name = "Icon", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), tint = Race.MEDAL[3] })
	local clock = Kit.text(f, "0:00.0", 36, { Name = "Clock", outlined = true, Position = UDim2.fromOffset(78, 5), Size = UDim2.fromOffset(128, 36) })
	local rings = Kit.text(f, "", 22, { Name = "Rings", outlined = true, align = "right", TextColor3 = Theme.gold, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -80, 0, 13), Size = UDim2.new(1, -290, 0, 22) })
	local bar, setBar = Kit.bar(f, Race.MEDAL[3], { dark = true, Name = "MedalTime", Position = UDim2.fromOffset(78, 47), Size = UDim2.new(1, -78 - 80, 0, 20) })
	local fill = bar:FindFirstChild("Fill") :: Frame
	local leave: Kit.Button
	leave = Kit.button(f, { Name = "LeaveTrial", icon = "close", iconSize = 24, color = "navy", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(56, 56), onClick = function()
		leave.setBusy(true)
		Remote.call("LeaveTrial")
		leave.setBusy(false)
	end })
	local ring, tenth, was = -1, -1, -1
	return function()
		local s = state
		f.Visible = s ~= nil
		if not s then
			ring, tenth, was = -1, -1, -1
			return
		end
		local t = math.max(0, workspace:GetServerTimeNow() - s.start)
		if s.ring ~= ring then
			local first = ring == -1
			ring = s.ring
			rings.Text = T(if small then "ui_ring_short" else "ui_ring_of", { n = math.clamp(ring, 1, s.rings), total = s.rings })
			if not first and ring > 1 then
				Kit.scale(rings, 1.3, 0.05)
				task.delay(0.05, Kit.scale, rings, 1, 0.3, Enum.EasingStyle.Back)
			end
		end
		if math.floor(t * 10) == tenth then
			return
		end
		tenth = math.floor(t * 10)
		clock.Text = Race.time(t)
		local m, ends, from = Race.course(s.id, t)
		if m ~= was then
			if was > 0 then -- it slipped away: the next one jumps in
				Kit.scale(medal, 1.3, 0.06)
				task.delay(0.06, Kit.scale, medal, 1, 0.3, Enum.EasingStyle.Back)
			end
			was = m
			Icons.set(medal, "medal", Race.MEDAL[m] or Race.NONE)
			fill.BackgroundColor3 = Race.MEDAL[m] or Race.NONE
		end
		if m == 0 then
			setBar(0, T("ui_medal_late"))
		else
			setBar((ends - t) / (ends - from), T("ui_medal_in", { medal = T("ui_medal_" .. m), n = math.ceil(ends - t) }))
		end
	end
end

local function countdown(start: number)
	count += 1
	local mine = count
	local size = 96 -- Roblox draws no text over 100
	while mine == count and state do
		local left = start - workspace:GetServerTimeNow()
		if left <= -0.1 then
			break
		end
		local n = math.ceil(left)
		local label = Kit.text(root, if n > 0 then tostring(n) else T("ui_trial_go"), size, { Name = "Countdown", ZIndex = 30, outlined = true, center = true, TextColor3 = if n > 0 then Theme.bone else Theme.money, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(320, size) })
		local scale = Kit.new("UIScale", { Scale = 0.3 }, label)
		Kit.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		task.wait(if n > 0 then left - (n - 1) else 0.6)
		label:Destroy()
		if n <= 0 then
			break
		end
	end
end

local function card(trial: Types.Trial, r: Types.TrialResult): () -> ()
	local small = Screen.compact
	local w, h = if small then 500 else 600, if small then 250 else 330
	local plate = Kit.plate(root, { Name = "TrialResult", ZIndex = 41, gems = true, AnchorPoint = MID, Position = UDim2.fromScale(0.5, if small then 0.52 else 0.46), Size = UDim2.fromOffset(w, h), radius = 16, line = 4 })
	local pop = Kit.new("UIScale", { Scale = 0.5 }, plate)
	Kit.tween(pop, 0.32, { Scale = 1 }, Enum.EasingStyle.Back)
	local px = if small then 130 else 180
	local medal = Icons.new(plate, if r.time then "medal" else "hourglass", px, { AnchorPoint = MID, Position = UDim2.new(0, 28 + px / 2, 0.5, if small then -34 else -40), tint = Race.MEDAL[r.medal] or Race.NONE })
	Kit.scale(medal, 0.2, 0)
	task.delay(0.2, Kit.scale, medal, 1, 0.45, Enum.EasingStyle.Back)
	local x = px + 48
	local function line(name: string, text: string, size: number, y: number, props: { [string]: any })
		props.Name, props.Position, props.Size = name, UDim2.fromOffset(x, y), UDim2.new(1, -x - 24, 0, size)
		return Kit.text(plate, text, size, props)
	end
	local title = if not r.time then "ui_trial_lost" elseif r.medal > 0 then "ui_medal_" .. r.medal else "ui_trial_done"
	line("Title", T(title), if small then 34 else 46, if small then 16 else 24, { title = true, outlined = true, TextColor3 = if r.medal > 0 then Race.MEDAL[r.medal]:Lerp(Theme.white, 0.2) else Theme.bone })
	line("Time", if r.time then Race.time(r.time) else T("ui_trial_again"), if r.time then (if small then 50 else 68) else 22, if small then 58 else 82, { outlined = true })
	local record = r.time ~= nil and r.best ~= nil and r.time <= r.best + 0.001
	if r.best then
		line("Best", if record then T("ui_trial_record") else T("ui_trial_best", { time = Race.time(r.best) }), if small then 20 else 25, if small then 116 else 162, { outlined = true, TextColor3 = if record then Theme.money else Theme.mist })
	end
	-- the three times to beat, with the one that was reached lit
	local foot = Kit.box(plate, { Name = "Times", BackgroundColor3 = Theme.cream, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, -28, 0, if small then 62 else 74), radius = 10, line = 2, lineColor = Theme.edge })
	Race.times(foot, trial.id, r.medal)
	return function()
		Kit.tween(pop, 0.15, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.15, plate.Destroy, plate)
	end
end

-- Bronze, silver and gold with their times, side by side.
function Race.times(parent: Frame, id: string, earned: number)
	for m, seconds in Trials.byId[id].times do
		local cell = Kit.group(parent, { Name = "Medal" .. m, Position = UDim2.fromScale((m - 1) / 3, 0), Size = UDim2.fromScale(1 / 3, 1) })
		local mid = Kit.group(cell, { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 44) })
		Icons.new(mid, "medal", 40, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0.5, -6, 0.5, 0), tint = if m <= earned then Race.MEDAL[m] else Race.NONE })
		Kit.text(mid, `{seconds} s`, 22, { TextColor3 = if m <= earned then Race.MEDAL[m] else Theme.soft, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.5, -4, 0, 22) })
	end
end

function Race.set(s: Types.Trial?)
	local was = state
	if s and s.result then
		state = nil
		local trial, result = s, s.result
		Moments.push({ key = "trial", stay = 5, least = 0.6, show = function()
			return card(trial, result)
		end })
		return
	end
	state = s
	if s and (not was or was.start ~= s.start) and s.start > workspace:GetServerTimeNow() then
		task.spawn(countdown, s.start)
	end
end

return Race
