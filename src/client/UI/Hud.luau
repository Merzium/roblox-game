--!strict
-- What stays on screen while playing: money, menu, current goal, coin pot and shield.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Balance = require(Shared.Config.Balance)
local Economy = require(Shared.Logic.Economy)
local Format = require(Shared.Format)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Locale = require(Shared.Locale)
local Nav = require(script.Parent.Nav)
local Parts = require(script.Parent.Parts)
local Progress = require(script.Parent.Progress)
local Request = require(script.Parent.Request)
local Roster = require(script.Parent.Roster)
local Screen = require(script.Parent.Screen)
local Store = require(script.Parent.Parent.Store)
local Theme = require(script.Parent.Theme)
local Upgrades = require(Shared.Config.Upgrades)
local Where = require(script.Parent.Parent.Fx.Where)
local World = require(Shared.Config.World)
local T = Locale.t

local Hud = {}
local maid = Kit.maid()
local frame: Frame? = nil
local visible = true

-- Big buttons on the left, square ones with a badge on the right.
local LEFT = { { id = "shop", icon = "cart", color = "red" }, { id = "codex", icon = "book", color = "purple" }, { id = "upgrades", icon = "tree", color = "orange" } }
local RIGHT = { { id = "bag", icon = "den", color = "navy" }, { id = "map", icon = "map", color = "navy" }, { id = "quests", icon = "scroll", color = "navy" } }

-- Rolls a number towards its new value.
local function counter(label: TextLabel, key: string)
	local shown, run = nil :: number?, 0
	local pop = Kit.new("UIScale", {}, label)
	maid.add(Store.changed(key, function(value: number)
		run += 1
		local mine, from = run, shown
		if not from or not visible then
			shown = value
			label.Text = Format.number(value)
			return
		end
		if value > from then
			pop.Scale = 1.18
			Kit.tween(pop, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		local start = os.clock()
		while mine == run and label.Parent do
			local a = math.min(1, (os.clock() - start) / 0.4)
			local now = from + (value - from) * (1 - (1 - a) ^ 2)
			shown = now
			label.Text = Format.number(now)
			if a >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end))
end

-- Straight on the world, no plate: gems, coins, income at the bottom left; on phones, where the thumb goes there,
-- one row next to the Roblox buttons.
local function wallet(f: Frame)
	local small = Screen.compact
	local big, x, y = if small then 42 else 60, if small then 50 else 68, if small then 0 else 40
	local g = Kit.group(f, { Name = "Wallet", AnchorPoint = Vector2.new(0, if small then 0 else 1), Position = if small then UDim2.fromOffset(Screen.left + 12, 12) else UDim2.new(0, 14, 1, -14), Size = UDim2.fromOffset(if small then 430 else 380, if small then 44 else 142) })
	Icons.new(g, "coin", big + 2, { Position = UDim2.fromOffset(0, y) })
	counter(Kit.text(g, "0", big, { Name = "CoinsText", outlined = true, TextColor3 = Theme.coin, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(if small then 150 else 312, big) }), "coins")
	local income = Kit.text(g, "", 28, { Name = "Income", outlined = true, TextColor3 = Theme.money, Position = if small then UDim2.fromOffset(204, 10) else UDim2.fromOffset(x, 110), Size = UDim2.fromOffset(if small then 116 else 312, if small then 25 else 28) })
	maid.add(Store.changed("income", function(v: number)
		income.Text = Parts.rate(v)
	end))
	Icons.new(g, "gem", 32, { Position = if small then UDim2.fromOffset(326, 7) else UDim2.fromOffset(18, 0) })
	counter(Kit.text(g, "0", 28, { Name = "GemsText", outlined = true, TextColor3 = Theme.gem, Position = if small then UDim2.fromOffset(362, 10) else UDim2.fromOffset(x, 2), Size = UDim2.fromOffset(if small then 68 else 312, if small then 25 else 28) }), "gems")
end

local function corner(f: Frame)
	for i, item in { { id = "settings", icon = "gear" }, { id = "boards", icon = "trophy" } } do
		Kit.button(f, { Name = "Open_" .. item.id, icon = item.icon, iconSize = 30, color = "navy", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(Screen.right - 12 - (i - 1) * 62, 4), Size = UDim2.fromOffset(54, 54), onClick = function()
			Nav.open(item.id)
		end })
	end
end

local function badge(button: GuiObject): (string?) -> ()
	local dot = Kit.box(button, { Name = "Badge", Visible = false, ZIndex = 5, BackgroundColor3 = Theme.ramp.red.face, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 8, 0, -8), Size = UDim2.fromOffset(28, 28), radius = 14, line = 3 })
	local label = Kit.text(dot, "", 18, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 18) })
	return function(text: string?)
		dot.Visible = text ~= nil
		label.Text = text or ""
	end
end

local function menu(f: Frame)
	local small = Screen.compact
	local w, h, gap = if small then 140 else 186, if small then 56 else 68, if small then 12 else 14
	local setBadge = {}
	for i, item in LEFT do
		local y = (i - 2) * (h + gap) - (if small then 32 else 40)
		local b = Kit.button(f, { Name = "Open_" .. item.id, icon = item.icon, iconSize = if small then 38 else 48, text = T("ui_nav_" .. item.id), textSize = if small then 24 else 32, color = item.color, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, y), Size = UDim2.fromOffset(w, h), onClick = function()
			Nav.open(item.id)
		end })
		setBadge[item.id] = badge(b.root)
	end
	local side = if small then 62 else 78
	for i, item in RIGHT do
		local column = if small and i == 3 then 1 else 0 -- phones keep the corner of the jump button free
		local b = Kit.button(f, { Name = "Open_" .. item.id, icon = item.icon, iconSize = if small then 44 else 56, color = item.color, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(Screen.w - 16 - column * (side + gap), Screen.top + (if small then 82 else 104) + (if column == 1 then 0 else i - 1) * (side + gap)), Size = UDim2.fromOffset(side, side), onClick = function()
			Nav.open(item.id)
		end })
		setBadge[item.id] = badge(b.root)
	end
	-- stored objects could be earning: say so while there is a free pedestal
	local function bag()
		local n = if Store.get("creatures") and Store.get("slots") and Roster.freeSlot() then #Roster.stored() else 0
		setBadge.bag(if n > 0 then tostring(n) else nil)
	end
	for _, key in { "creatures", "slots", "upgrades" } do
		maid.add(Store.changed(key, bag))
	end
	local function upgrades()
		local levels, coins, n = Store.get("upgrades"), Store.get("coins") or 0, 0
		local rebirths = (Store.get("stats") or {}).rebirths or 0
		for _, u in if levels then Upgrades.list else {} do
			local cost = Economy.upgradeCost(u.id, levels[u.id] or 0)
			n += if cost and coins >= cost and rebirths >= (u.rebirth or 0) then 1 else 0
		end
		setBadge.upgrades(if n > 0 then tostring(n) else nil)
	end
	for _, key in { "coins", "upgrades" } do
		maid.add(Store.changed(key, upgrades))
	end
	local function quests()
		local n = Progress.claimable()
		setBadge.quests(if n > 0 then tostring(n) else nil)
	end
	for _, key in { "quests", "stats", "achievements" } do
		maid.add(Store.changed(key, quests))
	end
end

-- One goal at a time: the tutorial step, then the quest closest to done.
local function goal(f: Frame)
	local w = if Screen.compact then 236 else 300
	local g = Kit.plate(f, { Name = "Goal", Visible = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(Screen.w - 16, Screen.top + (if Screen.compact then 6 else 16)), Size = UDim2.fromOffset(w, 60), radius = 9 })
	local text = Kit.text(g, "", 17, { Name = "GoalText", wrap = true, TextColor3 = Theme.white, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(12, 2), Size = UDim2.new(1, -24, 0, 34) })
	local bar, setBar = Kit.bar(g, Theme.ramp.green.face, { dark = true, Name = "GoalBar", Position = UDim2.new(0, 12, 1, -23), Size = UDim2.new(1, -24, 0, 17) })
	local claim: Kit.Button
	local goalId = ""
	claim = Kit.button(g, { Name = "GoalClaim", text = T("ui_claim"), color = "green", textSize = 26, Visible = false, Size = UDim2.fromScale(1, 1), onClick = function()
		Request(claim, "ClaimQuest", goalId)
	end })
	local function refresh()
		local q = Progress.current()
		g.Visible = q ~= nil
		if not q then
			return
		end
		goalId = q.id
		text.Text = q.text
		bar.Visible, text.Visible, claim.root.Visible = not q.done, not q.done, q.done
		setBar(q.have / q.goal, `{Format.number(q.have)} / {Format.number(q.goal)}`)
	end
	maid.add(Store.changed("quests", refresh))
	maid.add(Store.changed("stats", refresh))
end

local function pot(f: Frame)
	local w, h = if Screen.compact then 230 else 300, if Screen.compact then 66 else 78
	local g = Kit.group(f, { Name = "Pot", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if Screen.compact then -12 else -20), Size = UDim2.fromOffset(w + 12 + h, h) })
	local button: Kit.Button
	button = Kit.button(g, { Name = "Collect", color = "green", Size = UDim2.new(0, w, 1, 0), onClick = function()
		Request(button, "Collect")
	end })
	local face = button.face
	Icons.new(face, "coin", h - 14, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
	local amount = Kit.text(face, "0", if Screen.compact then 30 else 36, { Name = "PotText", outlined = true, center = true, TextColor3 = Theme.coin, Position = UDim2.fromOffset(h, if Screen.compact then 1 else 3), Size = UDim2.new(1, -h - 10, 0, if Screen.compact then 30 else 36) })
	Kit.text(face, T("ui_collect"), if Screen.compact then 15 else 20, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, h, 1, -11), Size = UDim2.new(1, -h - 10, 0, if Screen.compact then 15 else 20) })
	local _, setBar = Kit.bar(face, Theme.coin, { dark = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, h, 1, -3), Size = UDim2.new(1, -h - 12, 0, 7) })
	local function refresh()
		local coins, cap = Store.get("pot") or 0, (Store.get("income") or 0) * Balance.POT_SECONDS
		amount.Text = Format.number(coins)
		setBar(if cap > 0 then coins / cap else 0)
		button.setColor(if coins >= 1 then "green" else "grey")
	end
	maid.add(Store.changed("pot", refresh))
	maid.add(Store.changed("income", refresh))

	local shield: Kit.Button
	shield = Kit.button(g, { Name = "Shield", color = "blue", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, h, 1, 0), onClick = function()
		Request(shield, "RaiseShield")
	end })
	local sface = shield.face
	Icons.new(sface, "shield", h - 36, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 7) })
	local state = Kit.text(sface, "", 18, { Name = "ShieldText", outlined = true, center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -4), Size = UDim2.new(1, -8, 0, 18) })
	local function draw()
		local s, now = Store.get("shield"), workspace:GetServerTimeNow()
		if s then
			local active, waiting = s["until"] > now, s.ready > now
			local safe = Players.LocalPlayer:GetAttribute("Protected") == true -- beginners cannot be robbed
			state.Text = if safe then T("ui_protected") elseif active then Format.time(s["until"] - now) elseif waiting then Format.time(s.ready - now) else T("ui_shield_ready")
			shield.setColor(if active or safe then "green" else "blue")
			shield.setEnabled(active or safe or not waiting)
		end
	end
	maid.add(Store.changed("shield", draw))
	maid.add(task.spawn(function()
		while true do
			draw()
			task.wait(0.5)
		end
	end))
end

local function atHome(): boolean
	local island, character = Where.myIsland(), Players.LocalPlayer.Character
	return island ~= nil and character ~= nil and World.onPlot(island:GetPivot(), character:GetPivot().Position)
end

-- With found objects in the arms and home around: one big button puts everything down.
local function put(f: Frame)
	local w, h = if Screen.compact then 300 else 380, if Screen.compact then 66 else 78
	local button: Kit.Button
	button = Kit.button(f, { Name = "PutDown", Visible = false, text = T("ui_put_down"), textSize = if Screen.compact then 28 else 34, icon = "home", iconSize = h - 24, color = "green", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if Screen.compact then -12 else -20), Size = UDim2.fromOffset(w, h), onClick = function()
		Request(button, "StoreCarried")
	end })
	local pop = Kit.new("UIScale", {}, button.root)
	local player = Players.LocalPlayer
	maid.add(task.spawn(function()
		while true do
			local hands = (player:GetAttribute("Carrying") or "") ~= ""
			local stolen = (player:GetAttribute("StolenFrom") or 0) ~= 0
			local at = button.root.Visible
			button.root.Visible = hands and not stolen and atHome();
			(f :: any).Pot.Visible = not hands -- hands full: only the way home matters
			if button.root.Visible and not at then
				pop.Scale = 0.6
				Kit.tween(pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			end
			task.wait(0.15)
		end
	end))
end

function Hud.build(root: Frame)
	maid.clean()
	if frame then
		frame:Destroy()
	end
	local f = Kit.group(root, { Name = "HUD", Size = UDim2.fromScale(1, 1), Visible = visible, ZIndex = 1 })
	frame = f
	wallet(f)
	corner(f)
	menu(f)
	goal(f)
	pot(f)
	put(f)
end

function Hud.setVisible(on: boolean)
	visible = on
	if frame then
		frame.Visible = on
	end
end

return Hud
