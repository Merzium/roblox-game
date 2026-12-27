--!strict
-- Talents as three trees on a hill: each fruit is one talent, its seeds are the points inside. Tap a fruit, spend a point.
-- Taking every point back is free.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Dialogs = require(UI.Dialogs)
local Icons = require(UI.Icons)
local Keeper = require(Shared.Config.Keeper)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t
local rgb = Color3.fromRGB

local MID = Vector2.new(0.5, 0.5)
local ICON = {
	insight = "book", fortune = "clover", patience = "hourglass", tracker = "lens", yield = "coin", haggle = "chest_gilded", thrift = "evolve", slumber = "moon",
	swift = "boot", burden = "bag", nimble = "clock", ward = "shield",
} :: { [string]: string }
local LEAF = { hunter = rgb(56, 170, 108), merchant = rgb(240, 158, 44), shadow = rgb(140, 84, 226) } :: { [string]: Color3 }
local TRUNK = rgb(136, 84, 62)

return function(ctx: any)
	local small = ctx.compact
	local share = if small then 0.6 else 0.64
	local hill = Kit.box(ctx.body, { Name = "Tree", BackgroundColor3 = Theme.white, ClipsDescendants = true, Size = UDim2.new(share, 0, 1, 0), radius = 12, line = 2, lineColor = Theme.edge })
	Kit.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(74, 58, 128), rgb(196, 120, 158)) }, hill)
	Kit.box(hill, { Name = "Ground", BackgroundColor3 = rgb(70, 132, 104), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, if small then -40 else -56), Size = UDim2.new(1.5, 0, 0, 300), radius = 150, line = 3 })
	local side = Kit.card(ctx.body, { Name = "Side", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(1 - share, -10, 1, 0) })

	local fruits: { [string]: any } = {}
	local chosen = Keeper.talents[1].id
	local size = if small then 54 else 72
	local step = (ctx.height - (if small then 44 else 66)) / 4
	local col: { [string]: number } = {}
	for b, branch in Keeper.BRANCHES do
		local x = (b - 0.5) / #Keeper.BRANCHES
		local leaf = LEAF[branch]
		Kit.box(hill, { Name = "Trunk", BackgroundColor3 = TRUNK, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(x, 0, 0, step * 0.5), Size = UDim2.new(0, if small then 16 else 22, 1, -step * 0.5 - (if small then 20 else 30)), radius = 8, line = 3 })
		for i = 1, 4 do -- a crown that opens towards the ground
			local wide = size * (1.35 + i * 0.16)
			Kit.box(hill, { Name = "Leaves", ZIndex = 2, BackgroundColor3 = leaf:Lerp(Theme.ink, 0.1 + i * 0.07), AnchorPoint = MID, Position = UDim2.new(x, 0, 0, (i - 0.5) * step + 6), Size = UDim2.fromOffset(wide, size * 0.92), radius = size, line = 3 })
		end
		local tag = Kit.box(hill, { Name = "Branch_" .. branch, ZIndex = 5, BackgroundColor3 = Theme.navy, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(x, 0, 1, if small then -7 else -12), Size = UDim2.new(1 / 3, -16, 0, if small then 26 else 34), radius = 8, line = 2.5, lineColor = leaf })
		Kit.text(tag, T("branch_" .. branch), if small then 17 else 21, { center = true, TextColor3 = leaf:Lerp(Theme.white, 0.45), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, if small then 17 else 21) })
	end

	-- what the chosen one does, before and after the next point
	local pad, big = if small then 10 else 16, if small then 52 else 84
	local icon = Icons.new(side, "book", big, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, pad) })
	local name = Kit.text(side, "", if small then 28 else 36, { Name = "Name", title = true, center = true, TextColor3 = Theme.gold, Position = UDim2.fromOffset(pad, pad + big + 2), Size = UDim2.new(1, -2 * pad, 0, if small then 28 else 36) })
	local top = pad + big + (if small then 34 else 46)
	local seeds = Kit.group(side, { Name = "Seeds", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top), Size = UDim2.fromOffset(4 * 26 - 8, 18) })
	local seed: { Frame } = {}
	for i = 1, 4 do
		seed[i] = Kit.box(seeds, { Position = UDim2.fromOffset((i - 1) * 26, 0), Size = UDim2.fromOffset(18, 18), radius = 9, line = 2.5 })
	end
	local text = if small then 16 else 20
	local what = Kit.text(side, "", text, { Name = "What", wrap = true, center = true, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.fromOffset(pad, top + 26), Size = UDim2.new(1, -2 * pad, 0, if small then 58 else 78) })
	local after = Kit.text(side, "", text + 8, { Name = "After", center = true, TextColor3 = Theme.good, Position = UDim2.fromOffset(pad, top + (if small then 84 else 112)), Size = UDim2.new(1, -2 * pad, 0, text + 8) })
	local left = Kit.group(side, { Name = "Points", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, if small then -66 else -148), Size = UDim2.fromOffset(if small then 170 else 220, if small then 30 else 40) })
	Icons.new(left, "points", if small then 30 else 40, {})
	local points = Kit.text(left, "", if small then 18 else 23, { Name = "PointsText", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, if small then 36 else 48, 0.5, 0), Size = UDim2.new(1, if small then -36 else -48, 0, if small then 18 else 23) })
	local spend: Kit.Button, reset: Kit.Button
	spend = Kit.button(side, { Name = "Spend", text = T("ui_talent_up"), textSize = if small then 21 else 26, color = "green", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, pad, 1, if small then -8 else -76), Size = UDim2.new(if small then 0.62 else 1, if small then -pad - 4 else -2 * pad, 0, if small then 56 else 64), onClick = function()
		local id = chosen
		if Request(spend, "SpendTalent", id) then
			local fruit = fruits[id]
			Kit.scale(fruit.root, 1.3, 0.07)
			task.delay(0.07, Kit.scale, fruit.root, 1, 0.4, Enum.EasingStyle.Back)
			Kit.scale(icon, 1.3, 0.07)
			task.delay(0.07, Kit.scale, icon, 1, 0.4, Enum.EasingStyle.Back)
		end
	end })
	reset = Kit.button(side, { Name = "Reset", text = T("ui_talent_reset"), textSize = if small then 16 else 20, color = "navy", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -pad, 1, if small then -8 else -14), Size = UDim2.new(if small then 0.38 else 1, if small then -pad - 4 else -2 * pad, 0, if small then 56 else 54), onClick = function()
		Dialogs.confirm({ title = T("ui_talent_reset_ask"), text = T("ui_talent_reset_text"), yes = T("ui_talent_reset"), onYes = function()
			Request(reset, "ResetTalents")
		end })
	end })

	local function refresh()
		local level = Keeper.level(Store.get("xp") or 0)
		local talents = Store.get("talents") or {}
		local free, spent = Keeper.points(level, talents), 0
		for id, f in fruits do
			local n, max = talents[id] or 0, Keeper.talentById[id].max
			spent += n
			f.ring.Color = if id == chosen then Theme.gold else Theme.ink
			f.ring.Thickness = if id == chosen then 5 else 3
			f.face.BackgroundColor3 = if n > 0 then f.color else Theme.navyUp
			for i, dot in f.seeds do
				dot.BackgroundColor3 = if i <= n then Theme.coin else Theme.ink
			end
			f.plus.Visible = free > 0 and n < max
		end
		local t = Keeper.talentById[chosen]
		local n = talents[chosen] or 0
		local function percent(k: number): number
			return math.floor(k * t.step * 100 + 0.5)
		end
		Icons.set(icon, ICON[chosen])
		name.Text = T("talent_" .. chosen)
		for i, dot in seed do
			dot.BackgroundColor3 = if i <= n then Theme.coin else Theme.ink
		end
		what.Text = T("talent_desc_" .. chosen, { n = percent(math.max(n, 1)) })
		after.Text = if n == 0 then "" elseif n < t.max then T("ui_talent_next", { from = percent(n), to = percent(n + 1) }) else T("ui_max")
		points.Text = T("ui_talent_points", { n = free })
		points.TextColor3 = if free > 0 then Theme.money else Theme.soft
		spend.setEnabled(free > 0 and n < t.max)
		reset.setEnabled(spent > 0)
	end
	for _, t in Keeper.talents do
		local b = table.find(Keeper.BRANCHES, t.branch) :: number
		col[t.branch] = (col[t.branch] or 0) + 1
		local root = Kit.new("TextButton", { Name = "Talent_" .. t.id, Text = "", BackgroundTransparency = 1, ZIndex = 4, AnchorPoint = MID, Position = UDim2.new((b - 0.5) / #Keeper.BRANCHES, 0, 0, (col[t.branch] - 0.5) * step), Size = UDim2.fromOffset(size, size) }, hill)
		local inner = size - (if small then 8 else 14)
		local face = Kit.box(root, { Name = "Face", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(inner, inner), radius = inner, line = 3 })
		Icons.new(face, ICON[t.id], math.floor(inner * 0.7), { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.48) })
		local dots, gap = {}, if small then 13 else 17
		for i = 1, t.max do
			dots[i] = Kit.box(root, { Name = "Seed", ZIndex = 3, AnchorPoint = MID, Position = UDim2.new(0.5, (i - (t.max + 1) / 2) * gap, 0, inner), Size = UDim2.fromOffset(gap - 3, gap - 3), radius = gap, line = 2 })
		end
		local plus = Kit.box(root, { Name = "Plus", Visible = false, ZIndex = 4, BackgroundColor3 = Theme.ramp.green.face, AnchorPoint = MID, Position = UDim2.new(1, -6, 0, 8), Size = UDim2.fromOffset(22, 22), radius = 11, line = 2.5 })
		Icons.new(plus, "plus", 13, { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5) })
		fruits[t.id] = { root = root, face = face, ring = face:FindFirstChildOfClass("UIStroke"), seeds = dots, plus = plus, color = LEAF[t.branch]:Lerp(Theme.white, 0.18) }
		Kit.feel(root, { face })
		root.Activated:Connect(function()
			Kit.clicked:Fire()
			chosen = t.id
			refresh()
			Kit.scale(icon, 0.7, 0)
			Kit.scale(icon, 1, 0.3, Enum.EasingStyle.Back)
		end)
	end
	ctx.maid.add(Store.changed("xp", refresh))
	ctx.maid.add(Store.changed("talents", refresh))
	refresh()
end
