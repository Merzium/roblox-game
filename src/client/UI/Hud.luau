--!strict
-- What stays on screen while playing: wallet, menu, current goal, coin pot and shield.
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
local Screen = require(script.Parent.Screen)
local Store = require(script.Parent.Parent.Store)
local Theme = require(script.Parent.Theme)
local T = Locale.t

local Hud = {}
local maid = Kit.maid()
local frame: Frame? = nil
local visible = true

local MENU = {
	{ id = "bag", icon = "bag" }, { id = "codex", icon = "book" }, { id = "quests", icon = "scroll" },
	{ id = "seeds", icon = "cart" }, { id = "map", icon = "map" }, { id = "upgrades", icon = "tree" },
}

-- Round icon that overlaps the left end of its plate, like the signs of the world.
local function plate(parent: Instance, name: string, icon: string, width: number, x: number): Frame
	local f = Kit.box(parent, { Name = name, BackgroundColor3 = Theme.navy, BackgroundTransparency = 0.06, Position = UDim2.fromOffset(x, 5), Size = UDim2.fromOffset(width, 42), radius = 16, line = 3 })
	Icons.new(f, icon, 44, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -4, 0.5, 0) })
	return f
end

-- Rolls a number towards its new value.
local function counter(label: TextLabel, key: string)
	local shown, run = nil :: number?, 0
	maid.add(Store.changed(key, function(value: number)
		run += 1
		local mine, from = run, shown
		if not from or not visible then
			shown = value
			label.Text = Format.number(value)
			return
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

local function wallet(f: Frame)
	local x = Screen.left + 14
	local coins = plate(f, "Coins", "coin", if Screen.compact then 216 else 244, x)
	counter(Kit.text(coins, "0", 27, { Name = "CoinsText", outlined = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 46, 0.5, 0), Size = UDim2.new(0.5, -20, 0, 27) }), "coins")
	local income = Kit.text(coins, "", 18, { Name = "Income", align = "right", TextColor3 = Theme.coin, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.new(0.5, -40, 0, 18) })
	maid.add(Store.changed("income", function(v: number)
		income.Text = Parts.rate(v)
	end))
	local gems = plate(f, "Gems", "gem", 116, x + (if Screen.compact then 216 else 244) + 16)
	counter(Kit.text(gems, "0", 27, { Name = "GemsText", outlined = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 46, 0.5, 0), Size = UDim2.new(1, -56, 0, 27) }), "gems")
end

local function corner(f: Frame)
	local right = Screen.right - 12
	for i, item in { { "settings", "gear" }, { "boards", "trophy" } } do
		Kit.button(f, { Name = "Open_" .. item[1], icon = item[2], iconSize = 34, color = "navy", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(right - (i - 1) * 62, 3), Size = UDim2.fromOffset(54, 54), onClick = function()
			Nav.open(item[1])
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
	local size, gap = if Screen.compact then 64 else 78, if Screen.compact then 9 else 10
	local g = Kit.group(f, { Name = "Menu", Position = UDim2.fromOffset(12, Screen.top + (if Screen.compact then 6 else 18)), Size = UDim2.fromOffset(size * 2 + gap, size * 3 + gap * 2) })
	local setBadge = {}
	for i, item in MENU do
		local b = Kit.button(g, {
			Name = "Open_" .. item.id, color = "navy", radius = 18, Position = UDim2.fromOffset((i - 1) % 2 * (size + gap), (i - 1) // 2 * (size + gap)), Size = UDim2.fromOffset(size, size),
			onClick = function()
				Nav.open(item.id)
			end,
		})
		local face = b.face
		Icons.new(face, item.icon, if Screen.compact then 34 else 44, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, if Screen.compact then 5 else 7) })
		Kit.text(face, T("ui_nav_" .. item.id), 16, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 3, 1, -3), Size = UDim2.new(1, -6, 0, 16) })
		setBadge[item.id] = badge(b.root)
	end
	local function bag()
		local items, capacity = Store.get("items"), Store.get("capacity")
		setBadge.bag(if items and capacity and Economy.itemCount(items) >= capacity then "!" else nil)
	end
	maid.add(Store.changed("items", bag))
	maid.add(Store.changed("capacity", bag))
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
	local w = if Screen.compact then 236 else 290
	local g = Kit.box(f, { Name = "Goal", Visible = false, BackgroundColor3 = Theme.navy, BackgroundTransparency = 0.06, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(Screen.w - 12, Screen.top + (if Screen.compact then 8 else 18)), Size = UDim2.fromOffset(w, 104), radius = 18, line = 3 })
	Icons.new(g, "scroll", 34, { Position = UDim2.fromOffset(10, 9) })
	local text = Kit.text(g, "", 19, { Name = "GoalText", wrap = true, TextColor3 = Theme.white, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(52, 6), Size = UDim2.new(1, -62, 0, 40) })
	local bar, setBar = Kit.bar(g, Theme.ramp.green.face, { dark = true, Name = "GoalBar", Position = UDim2.new(0, 14, 1, -40), Size = UDim2.new(1, -28, 0, 24) })
	local claim: Kit.Button
	local goalId = ""
	claim = Kit.button(g, { Name = "GoalClaim", text = T("ui_claim"), color = "green", textSize = 22, Visible = false, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -8), Size = UDim2.new(1, -20, 0, 54), onClick = function()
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
		bar.Visible, claim.root.Visible = not q.done, q.done
		g.Size = UDim2.fromOffset(w, if q.done then 114 else 92)
		setBar(q.have / q.goal, `{Format.number(q.have)} / {Format.number(q.goal)}`)
	end
	maid.add(Store.changed("quests", refresh))
	maid.add(Store.changed("stats", refresh))
end

local function pot(f: Frame)
	local w = if Screen.compact then 268 else 320
	local g = Kit.group(f, { Name = "Pot", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if Screen.compact then -10 else -18), Size = UDim2.fromOffset(w + 12 + 86, 72) })
	local button: Kit.Button
	button = Kit.button(g, { Name = "Collect", color = "navy", radius = 20, Size = UDim2.new(0, w, 1, 0), onClick = function()
		Request(button, "Collect")
	end })
	local face = button.face
	Icons.new(face, "coin", 50, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0) })
	local amount = Kit.text(face, "0", 28, { Name = "PotText", outlined = true, Position = UDim2.fromOffset(66, 6), Size = UDim2.new(1, -66 - 126, 0, 28) })
	local _, setBar = Kit.bar(face, Theme.coin, { dark = true, Position = UDim2.fromOffset(66, 40), Size = UDim2.new(1, -66 - 126, 0, 14) })
	local tag = Kit.box(face, { BackgroundColor3 = Theme.ramp.green.face, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = UDim2.fromOffset(106, 46), radius = 14, line = 2 })
	Kit.text(tag, T("ui_collect"), 21, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, 21) })
	local function refresh()
		local coins, cap = Store.get("pot") or 0, (Store.get("income") or 0) * Balance.POT_SECONDS
		amount.Text = Format.number(coins)
		setBar(if cap > 0 then coins / cap else 0)
		tag.BackgroundColor3 = if coins >= 1 then Theme.ramp.green.face else Theme.ramp.grey.face
	end
	maid.add(Store.changed("pot", refresh))
	maid.add(Store.changed("income", refresh))

	local shield: Kit.Button
	shield = Kit.button(g, { Name = "Shield", color = "navy", radius = 20, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 86, 1, 0), onClick = function()
		Request(shield, "RaiseShield")
	end })
	local sface = shield.face
	Icons.new(sface, "shield", 38, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 7) })
	local state = Kit.text(sface, "", 18, { Name = "ShieldText", outlined = true, center = true, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -4), Size = UDim2.new(1, -8, 0, 18) })
	local function draw()
		local s, now = Store.get("shield"), workspace:GetServerTimeNow()
		if s then
			local active, waiting = s["until"] > now, s.ready > now
			state.Text = if active then Format.time(s["until"] - now) elseif waiting then Format.time(s.ready - now) else T("ui_shield_ready")
			shield.setColor(if active then "green" else "navy")
			shield.setEnabled(active or not waiting)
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
	-- carrying a Wildling: hands full, so only the way home matters
	local player = Players.LocalPlayer
	local function carrying()
		(f :: any).Pot.Visible = (player:GetAttribute("Carrying") or "") == ""
	end
	carrying()
	maid.add(player:GetAttributeChangedSignal("Carrying"):Connect(carrying))
end

function Hud.setVisible(on: boolean)
	visible = on
	if frame then
		frame.Visible = on
	end
end

return Hud
