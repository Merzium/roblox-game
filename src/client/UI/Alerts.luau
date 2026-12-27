--!strict
-- Banners that matter right now, stacked under the topbar: robbery alarm, what the hands carry,
-- world event, trade request, and the clock of a race. (The lift itself shows its bar over the nest: Fx/StealHold.)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Balance = require(Shared.Config.Balance)
local Economy = require(Shared.Logic.Economy)
local Events = require(script.Parent.Events)
local Format = require(Shared.Format)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Locale = require(Shared.Locale)
local Race = require(script.Parent.Adventure.Race)
local Remote = require(script.Parent.Parent.Remote)
local Request = require(script.Parent.Request)
local Screen = require(script.Parent.Screen)
local Store = require(script.Parent.Parent.Store)
local Theme = require(script.Parent.Theme)
local Toasts = require(script.Parent.Toasts)
local T = Locale.t

local Alerts = {}
local maid = Kit.maid()
local frame: Frame? = nil
local panelOpen = false
-- live state, kept across rebuilds (language or size changes)
local alarm: { thief: string, slot: number, seenCarrying: boolean, at: number }? = nil
local request: { name: string, userId: number, ends: number }? = nil

local function banner(parent: Instance, name: string, color: Color3, icon: string, height: number, order: number): (Frame, Frame)
	local f = Kit.plate(parent, { Name = name, Visible = false, LayoutOrder = order, Size = UDim2.new(1, 0, 0, height), gems = true })
	local side = Kit.box(f, { BackgroundColor3 = color, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(0, 56, 1, -14), radius = 7, line = 2 })
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Theme.white, Color3.fromRGB(150, 140, 170)) }, side)
	local i = Icons.new(side, icon, 42, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	return f, i
end

-- Turns an arrow icon towards a world position (0 = straight ahead of the camera).
local function point(arrow: Frame, target: Vector3)
	local camera = workspace.CurrentCamera
	if camera then
		local rel = camera.CFrame:PointToObjectSpace(target)
		arrow.Rotation = math.deg(math.atan2(rel.X, -rel.Z)) - 90
	end
end

local function rootOf(player: Player?): BasePart?
	local character = player and player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function thiefPlayer(): Player?
	for _, p in Players:GetPlayers() do
		local a = alarm
		if a and p.DisplayName == a.thief and p ~= Players.LocalPlayer then
			return p
		end
	end
	return nil
end

local function onMyIsland(name: string): BasePart?
	local islands = workspace:FindFirstChild("Islands")
	local island = islands and islands:FindFirstChild("Island" .. tostring(Players.LocalPlayer:GetAttribute("Island")))
	return island and island:FindFirstChild(name, true) :: BasePart?
end

local function alarmBanner(stack: Frame): () -> ()
	local f, arrow = banner(stack, "Alarm", Theme.ramp.red.face, "arrow", 76, 1)
	f.BackgroundColor3 = Color3.fromRGB(112, 22, 48)
	local text = Kit.text(f, "", 20, { Name = "AlarmText", wrap = true, TextColor3 = Theme.white, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(76, 6), Size = UDim2.new(1, -226, 1, -12) })
	local tag: Kit.Button
	tag = Kit.button(f, { Name = "Tag", text = T("ui_catch"), textSize = 22, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(132, 56), onClick = function()
		local thief = thiefPlayer()
		if thief and Request(tag, "TagThief", thief) then
			alarm = nil
		end
	end })
	return function()
		local thief, mine = thiefPlayer(), rootOf(Players.LocalPlayer)
		if alarm then
			local carrying = thief ~= nil and (thief:GetAttribute("Carrying") or "") ~= ""
			alarm.seenCarrying = alarm.seenCarrying or carrying
			-- over when the thief let go: the pedestal says "home" again
			local slot = onMyIsland("Slot" .. alarm.slot)
			local home = slot ~= nil and slot:GetAttribute("Status") == "home" and os.clock() - alarm.at > 1
			if not thief or home or (not carrying and (alarm.seenCarrying or os.clock() - alarm.at > 20)) then
				alarm = nil
			end
		end
		f.Visible = alarm ~= nil
		if not alarm then
			return
		end
		text.Text = T("ui_alarm", { name = alarm.thief })
		local target = rootOf(thief)
		if target and mine then
			point(arrow, target.Position)
			tag.setEnabled((target.Position - mine.Position).Magnitude <= Balance.STEAL_TAG_RANGE)
		end
	end
end

-- Something stolen has a clock; something found only has to get home.
local function carryBanner(stack: Frame): () -> ()
	local f, arrow = banner(stack, "Carry", Theme.ramp.orange.face, "arrow", 76, 2)
	local text = Kit.text(f, "", 20, { Name = "CarryText", Position = UDim2.fromOffset(76, 10), Size = UDim2.new(1, -176, 0, 22), outlined = true })
	local right = Kit.text(f, "", 32, { Name = "CarryTime", outlined = true, align = "right", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(84, 32) })
	local bar, setBar = Kit.bar(f, Theme.ramp.orange.face, { dark = true, Position = UDim2.fromOffset(78, 42), Size = UDim2.new(1, -190, 0, 18) })
	local hint = Kit.text(f, "", 17, { Name = "CarryHint", TextColor3 = Theme.mist, Position = UDim2.fromOffset(76, 43), Size = UDim2.new(1, -176, 0, 17) })
	return function()
		local player = Players.LocalPlayer
		local what = player:GetAttribute("Carrying") :: string? or ""
		f.Visible = what ~= ""
		if what == "" then
			return
		end
		local items = string.split(what, ";")
		local first = string.split(items[1], "|")
		local stolen = (player:GetAttribute("StolenFrom") :: number? or 0) ~= 0
		bar.Visible, hint.Visible = stolen, not stolen
		if stolen then
			local left = math.max(0, (player:GetAttribute("CarryUntil") :: number? or 0) - workspace:GetServerTimeNow())
			text.Text = T("ui_carry", { species = "species_" .. first[1] })
			right.Text = Format.time(left)
			setBar(left / Balance.STEAL_CARRY_SECONDS)
		else
			local hands = Economy.upgradeValue("hands", (Store.get("upgrades") or {}).hands or 0)
			text.Text = if #items == 1 then T("ui_take_home", { species = "species_" .. first[1] }) else T("ui_take_home_all", { n = #items })
			right.Text = `{#items}/{hands}`
			hint.Text = T(if player:GetAttribute("Protected") then "ui_take_home_hint" else "ui_take_home_risk")
		end
		local gate = onMyIsland("Gate")
		if gate then
			point(arrow, gate.Position)
		end
	end
end

local function eventBanner(stack: Frame): () -> ()
	local f, icon = banner(stack, "Event", Theme.ramp.blue.lip, "star", 76, 3)
	local title = Kit.text(f, "", 22, { Name = "EventTitle", outlined = true, Position = UDim2.fromOffset(76, 9), Size = UDim2.new(1, -196, 0, 22) })
	local line = Kit.text(f, "", 18, { Name = "EventLine", TextColor3 = Theme.mist, Position = UDim2.fromOffset(76, 42), Size = UDim2.new(1, if Screen.compact then -172 else -196, 0, 18) })
	local calm, setCalm = Kit.bar(f, Theme.ramp.green.face, { dark = true, Position = UDim2.fromOffset(76, 40), Size = UDim2.new(1, -196, 0, 24) })
	local go: Kit.Button
	go = Kit.button(f, { Name = "EventGo", text = T("ui_go"), textSize = 22, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(if Screen.compact then 76 else 98, 56), onClick = function()
		local e = Store.get("event")
		if e then
			Request(go, "Travel", e.zone)
		end
	end })
	return function()
		local e = Store.get("event")
		f.Visible = e ~= nil and not Race.running()
		if not f.Visible then
			return
		end
		Icons.set(icon, Events.ICON[e.id] or "star")
		local left = Format.time(e.endsAt - workspace:GetServerTimeNow())
		title.Text = T("event_" .. e.id)
		local shared = e.phase == "active" and e.maxHp ~= nil and (e.hp or 0) > 0 -- the whole server fills one bar
		calm.Visible, line.Visible = shared, not shared
		if shared then
			setCalm(1 - (e.hp or 0) / e.maxHp, if e.id == "hunt" then T("ui_event_hunt", { n = e.maxHp - (e.hp or 0), goal = e.maxHp, time = left }) else T("ui_event_calm", { n = math.floor(100 * (1 - (e.hp or 0) / e.maxHp)), time = left }))
		elseif e.phase == "warning" then
			line.Text = T("ui_event_soon", { time = left, zone = T("biome_" .. e.zone) })
		else
			line.Text = if e.id == "double" then T("ui_event_double", { time = left }) else T("ui_event_active", { time = left, n = e.points or 0 })
		end
	end
end

local function tradeBanner(stack: Frame): () -> ()
	local f = banner(stack, "TradeRequest", Theme.ramp.blue.lip, "swap", 76, 4)
	local text = Kit.text(f, "", if Screen.compact then 17 else 20, { Name = "TradeText", wrap = true, TextColor3 = Theme.white, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(76, 6), Size = UDim2.new(1, -220, 1, -12) })
	local function answer(button: Kit.Button, accept: boolean)
		local from = request and Players:GetPlayerByUserId(request.userId)
		request = nil
		if from then
			Request(button, "TradeRespond", from, accept)
		end
	end
	local yes: Kit.Button, no: Kit.Button
	no = Kit.button(f, { Name = "TradeNo", icon = "close", color = "red", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -74, 0.5, 0), Size = UDim2.fromOffset(58, 56), onClick = function()
		answer(no, false)
	end })
	yes = Kit.button(f, { Name = "TradeYes", icon = "check", color = "green", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(58, 56), onClick = function()
		answer(yes, true)
	end })
	return function()
		if request and os.clock() > request.ends then
			request = nil
		end
		f.Visible = request ~= nil
		if request then
			text.Text = T("toast_trade_request", { name = request.name })
		end
	end
end

-- A banner is drawn the first time it has something to say.
local function lazy(stack: Frame, wanted: () -> boolean, build: (Frame) -> () -> ()): () -> ()
	local update: (() -> ())? = nil
	return function()
		if update == nil and wanted() then
			update = build(stack)
		end
		if update then
			update()
		end
	end
end

function Alerts.build(root: Frame)
	maid.clean()
	if frame then
		frame:Destroy()
	end
	local f = Kit.group(root, { Name = "Alerts", Size = UDim2.fromScale(1, 1), ZIndex = 10 })
	frame = f
	local x, w = Screen.lane()
	local stack = Kit.group(f, { Name = "Stack", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(x, Screen.top + 12), Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y })
	Kit.list(stack, 8)
	local player = Players.LocalPlayer
	local updates = {
		lazy(stack, Race.running, Race.banner),
		lazy(stack, function() return alarm ~= nil end, alarmBanner),
		lazy(stack, function() return (player:GetAttribute("Carrying") or "") ~= "" end, carryBanner),
		lazy(stack, function() return Store.get("event") ~= nil end, eventBanner),
		lazy(stack, function() return request ~= nil end, tradeBanner),
	}
	local below = -1
	maid.add(RunService.RenderStepped:Connect(function()
		for _, update in updates do
			update()
		end
		local height = 0
		for _, b in stack:GetChildren() do
			if b:IsA("GuiObject") then
				if panelOpen and b.Name ~= "Alarm" then
					b.Visible = false -- a panel is open: only a robbery may interrupt
				end
				height += if b.Visible then b.Size.Y.Offset + 8 else 0
			end
		end
		if height ~= below then
			below = height
			Toasts.dock(panelOpen, below)
		end
	end))
	f.ZIndex = if panelOpen then 25 else 10
end

function Alerts.setPanel(on: boolean)
	panelOpen = on
	if frame then
		frame.ZIndex = if on then 25 else 10
		Toasts.dock(on, 0)
	end
end

function Alerts.tradeRequest(args: { [string]: any })
	request = { name = args.name, userId = args.userId, ends = os.clock() + (args.seconds or 20) }
end

function Alerts.start(root: Frame)
	Alerts.build(root)
	Remote.on("Fx", function(name: string, payload: { [string]: any })
		if name == "StealStart" and payload.island == Players.LocalPlayer:GetAttribute("Island") then
			alarm = { thief = payload.thief, slot = payload.slot, seenCarrying = false, at = os.clock() }
		elseif name == "Recovered" or name == "StealDone" then
			alarm = nil
		end
	end)
end

return Alerts
