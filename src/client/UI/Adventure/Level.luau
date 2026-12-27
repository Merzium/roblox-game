--!strict
-- The keeper's level at the top of the screen, which is also the door to Growth: emblem, a bar that fills with a bounce,
-- the XP that is arriving, and the chain with the time it has left.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Dial = require(script.Parent.Dial)
local Emblem = require(script.Parent.Emblem)
local Flights = require(UI.Flights)
local Format = require(Shared.Format)
local Keeper = require(Shared.Config.Keeper)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Remote = require(UI.Parent.Remote)
local Screen = require(UI.Screen)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local GATHER = 1.1 -- seconds without new XP before the sum drops into the bar

return function(f: Frame, maid: Kit.Maid, setBadge: (GuiObject) -> (string?) -> ())
	local small = Screen.compact
	local bar, h = if small then 134 else 250, if small then 54 else 56
	local w = h + bar + 6
	local x = if small then 424 else (Screen.w - w) / 2
	local button = Kit.new("TextButton", { Name = "Open_growth", Visible = false, Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, if small then 4 else 5), Size = UDim2.fromOffset(w, h) }, f)
	button.Activated:Connect(function()
		Kit.clicked:Fire()
		local spare = Keeper.points(Keeper.level(Store.get("xp") or 0), Store.get("talents") or {}) > 0
		Nav.open("growth", { tab = if spare then "talents" else "path" })
	end)
	local emblem = Emblem.new(button, h + 4, { Position = UDim2.fromOffset(0, -4), ZIndex = 3 })
	Kit.feel(button, { emblem.root })
	local badge = setBadge(emblem.root);
	(emblem.root :: any).Badge.Position = UDim2.fromOffset(8, 6) -- on the outside: the bar starts at the other side
	local size = if small then 18 else 22
	local frame, setBar = Kit.bar(button, Theme.ramp.purple.face, { dark = true, Name = "XpBar", Position = UDim2.fromOffset(h - 8, if small then 6 else 7), Size = UDim2.fromOffset(bar + 14, size), ZIndex = 2 })
	local fill = frame:FindFirstChild("Fill") :: Frame
	local below = UDim2.fromOffset(h + 2, if small then 31 else 35)
	local rank = Kit.text(button, "", if small then 16 else 17, { Name = "RankName", outlined = true, TextColor3 = Theme.gold, Position = below, Size = UDim2.fromOffset(bar, if small then 16 else 17) })
	local gain = Kit.text(button, "", if small then 18 else 20, { Name = "XpGain", Visible = false, outlined = true, TextColor3 = Theme.money, Position = below - UDim2.fromOffset(0, 1), Size = UDim2.fromOffset(bar, if small then 18 else 20) })
	maid.add(Flights.at("points", emblem.root))

	-- the bar
	local shown: number? = nil
	local level = 0
	local function show(xp: number)
		local now, have, need = Keeper.progress(xp)
		local share = if need > 0 then have / need else 1
		button.Visible = true
		if shown == xp and now == level then
			return
		end
		local first, grew = shown == nil, shown ~= nil and now > level
		shown, level = xp, now
		setBar(fill.Size.X.Scale, if need > 0 then `{Format.number(have)} / {Format.number(need)}` else T("ui_max"))
		fill.Visible = true
		if grew then
			Kit.tween(fill, 0.2, { Size = UDim2.fromScale(1, 1) })
			task.wait(0.22)
			fill.Size = UDim2.fromScale(0, 1)
		end
		emblem.set(now)
		rank.Text = T("rank_" .. Keeper.rank(now))
		if first then
			fill.Size = UDim2.fromScale(share, 1)
			return
		end
		-- the bounce passes the mark by a tenth of the way: only where there is room for it
		Kit.tween(fill, 0.55, { Size = UDim2.fromScale(share, 1) }, if share < 0.88 then Enum.EasingStyle.Back else Enum.EasingStyle.Quint)
	end
	maid.add(Store.changed("xp", show))
	local function points()
		local n = Keeper.points(Keeper.level(Store.get("xp") or 0), Store.get("talents") or {})
		badge(if n > 0 then tostring(n) else nil)
	end
	maid.add(Store.changed("xp", points))
	maid.add(Store.changed("talents", points))

	-- "+24 XP" grows while more comes, then drops into the bar
	local sum, run = 0, 0
	maid.add(Remote.on("Fx", function(name: string, p: { [string]: any })
		if name ~= "Xp" or (p.amount or 0) <= 0 then
			return
		end
		run += 1
		local mine = run
		sum += p.amount
		gain.Text = `+{Format.number(sum)} XP`
		gain.Position, gain.Visible, rank.Visible = below, true, false
		Kit.scale(gain, 1.25, 0.06)
		task.delay(0.06, Kit.scale, gain, 1, 0.25, Enum.EasingStyle.Back)
		task.wait(GATHER)
		if mine == run and gain.Parent then
			sum = 0
			Kit.tween(gain, 0.16, { Position = below - UDim2.fromOffset(0, 26) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.16)
			if mine == run and gain.Parent then
				gain.Visible, rank.Visible = false, true
				Kit.scale(emblem.root, 1.14, 0.06)
				task.delay(0.06, Kit.scale, emblem.root, 1, 0.3, Enum.EasingStyle.Back)
			end
		end
	end))

	-- the chain: only while it lives
	local player = Players.LocalPlayer
	local link: Frame? = nil
	local dial: Dial.Dial, times: TextLabel
	local side = if small then 50 else 54
	local function chain()
		local n, left = player:GetAttribute("Chain") :: number? or 0, (player:GetAttribute("ChainUntil") :: number? or 0) - workspace:GetServerTimeNow()
		if n <= 0 or left <= 0 then
			if link then
				link:Destroy()
				link = nil
			end
			return
		end
		if not link then
			local disc = Kit.box(f, { Name = "Chain", BackgroundColor3 = Theme.navy, Position = UDim2.fromOffset(x + w + 12, if small then 5 else 6), Size = UDim2.fromOffset(side, side), radius = side, line = 3 })
			link = disc
			Kit.box(disc, { BackgroundColor3 = Theme.ramp.orange.face, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -14, 1, -14), radius = side })
			dial = Dial(disc, side, Theme.gold, 5, { ZIndex = 2 })
			times = Kit.text(disc, "", if small then 18 else 20, { Name = "ChainText", ZIndex = 3, outlined = true, center = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -12, 0, if small then 18 else 20) })
		end
		times.Text = string.format("x%.1f", 1 + math.min(n, Keeper.CHAIN_MAX) * Keeper.CHAIN_STEP)
		dial.run(left / Keeper.CHAIN_SECONDS, left)
		Kit.scale(link :: Frame, 1.2, 0.06)
		task.delay(0.06, Kit.scale, link :: Frame, 1, 0.3, Enum.EasingStyle.Back)
		local until_ = player:GetAttribute("ChainUntil")
		task.delay(left + 0.05, function()
			if player:GetAttribute("ChainUntil") == until_ then
				chain()
			end
		end)
	end
	maid.add(player:GetAttributeChangedSignal("ChainUntil"):Connect(chain))
	maid.add(player:GetAttributeChangedSignal("Chain"):Connect(chain))
	maid.add(function()
		player = nil :: any -- timers of a HUD that is gone do nothing
	end)
	chain()
end
