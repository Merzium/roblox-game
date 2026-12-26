--!strict
-- A running trade. Both offers side by side, my storage below. Any change clears both "ready" marks.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Balance = require(Shared.Config.Balance)
local Economy = require(Shared.Logic.Economy)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Portrait = require(UI.Portrait)
local Request = require(UI.Request)
local Roster = require(UI.Roster)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

-- One side: title, ready mark and six places. set(title, creatures, ready)
local function offer(parent: Frame, x: number, height: number, names: boolean, onTap: ((string) -> ())?): (string, { any }, boolean) -> ()
	local card = Kit.card(parent, { Name = if x == 0 then "MyOffer" else "TheirOffer", Position = UDim2.new(x, if x == 0 then 0 else 5, 0, 0), Size = UDim2.new(0.5, -5, 0, height) })
	local title = Kit.text(card, "", 20, { Name = "Title", Position = UDim2.fromOffset(12, 9), Size = UDim2.new(1, -150, 0, 20) })
	local mark = Kit.box(card, { Name = "Ready", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(122, 26), radius = 13, line = 2 })
	local markText = Kit.text(mark, "", 17, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.new(1, -12, 0, 17) })
	local places = {}
	for i = 1, Balance.TRADE_MAX do
		local cell = Kit.box(card, { Name = "Place" .. i, BackgroundColor3 = Theme.well, Position = UDim2.new((i - 1) / Balance.TRADE_MAX, if i == 1 then 8 else 5, 0, 40), Size = UDim2.new(1 / Balance.TRADE_MAX, -8, 1, -48), radius = 10 })
		local view = Portrait.new(cell, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, if names then -26 else 0), Size = UDim2.new(1, 0, 1, if names then -54 else 0) })
		Kit.new("UIAspectRatioConstraint", {}, view) -- the camera frames a square
		local name = Kit.text(cell, "", 13, { wrap = true, center = true, TextYAlignment = Enum.TextYAlignment.Bottom, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(1, 0, 0, 50) })
		local uid = ""
		if onTap then
			local hit = Kit.new("TextButton", { Name = "Remove" .. i, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, cell)
			hit.Activated:Connect(function()
				if uid ~= "" then
					Kit.clicked:Fire()
					onTap(uid)
				end
			end)
		end
		places[i] = function(c: any?)
			uid = if c then c.uid else ""
			view.Visible, name.Visible = c ~= nil, names
			name.Text = if c then T("species_" .. c.species) .. (if c.mutation ~= "none" then "\n" .. T("mutation_" .. c.mutation) else "") .. "\n" .. T("ui_level", { n = c.level }) else ""
			cell.BackgroundColor3 = if c then Economy.rarityOf(c.species).deep:Lerp(Economy.rarityOf(c.species).color, 0.3) else Theme.well
			if c then
				Portrait.set(view, c.species, c.level, c.mutation)
			end
		end
	end
	return function(who, creatures, ready)
		title.Text = who
		markText.Text = T(if ready then "ui_ready" else "ui_choosing")
		mark.BackgroundColor3 = if ready then Theme.ramp.green.face else Theme.ramp.grey.face
		for i, set in places do
			set(creatures[i])
		end
	end
end

return {
	icon = "swap",
	title = function()
		local s = Store.get("trade")
		return T("ui_title_trade", { name = if s then s.with.name else "" })
	end,
	build = function(ctx: any)
		local height = if ctx.compact then 106 else 190
		local function remove(uid: string)
			Request(nil, "TradeOffer", uid, false)
		end
		local setMine, setTheirs = offer(ctx.body, 0, height, not ctx.compact, remove), offer(ctx.body, 0.5, height, not ctx.compact)
		local list = Kit.group(ctx.body, { Name = "Den", Position = UDim2.fromOffset(0, height + 6), Size = UDim2.new(1, 0, 1, -height - 76) })
		local scroll = Kit.scroll(list, {})
		Kit.grid(scroll, if ctx.width > 800 then 7 else 5, if ctx.compact then 144 else 160, 8)
		local empty = Kit.empty(list, "den", T("ui_trade_empty"))

		local footer = Kit.group(ctx.body, { Name = "Footer", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 60) })
		Kit.button(footer, { Name = "TradeCancel", text = T("ui_cancel"), color = "red", textSize = 21, Size = UDim2.new(0.2, 0, 1, 0), onClick = Nav.close })
		local note = Kit.text(footer, "", 18, { Name = "Note", wrap = true, center = true, TextYAlignment = Enum.TextYAlignment.Center, Position = UDim2.new(0.2, 12, 0, 0), Size = UDim2.new(0.54, -24, 1, 0) })
		local ready: Kit.Button
		ready = Kit.button(footer, { Name = "TradeReady", icon = "check", text = T("ui_ready"), textSize = 22, color = "green", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.26, 0, 1, 0), onClick = function()
			local s = Store.get("trade")
			if s then
				Request(ready, "TradeReady", not s.myReady)
			end
		end })

		local render = Kit.keyed(function(item)
			local row
			row = Roster.card(scroll, item, { select = function(uid)
				Request(nil, "TradeOffer", uid, not row.offered)
			end })
			row.tick = Kit.box(row.root, { ZIndex = 5, BackgroundColor3 = Theme.ramp.green.face, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(30, 30), radius = 15, line = 2 })
			Icons.new(row.tick, "check", 20, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			return row
		end, function(row, item)
			Roster.update(row, item)
			row.offered = item.selected
			row.tick.Visible = item.selected
		end)
		local lastOffer, changedAt = "", 0
		local function refresh()
			local s = Store.get("trade")
			if not s then
				return
			end
			local creatures = Store.get("creatures") or {}
			local mine, offered = {}, {}
			for _, uid in s.mine do
				offered[uid] = true
				table.insert(mine, creatures[uid])
			end
			setMine(T("ui_you"), mine, s.myReady)
			setTheirs(s.with.name, s.theirs, s.theirReady)
			local items = {}
			for _, item in Roster.stored() do
				if not item.object.locked then
					item.selected = offered[item.key] == true
					table.insert(items, item)
				end
			end
			render(items)
			empty.Visible = #items == 0
			ready.setText(T(if s.myReady then "ui_not_ready" else "ui_ready"))
			ready.setColor(if s.myReady then "navy" else "green")
			ready.setEnabled(#s.mine + #s.theirs > 0)
			-- point out when the other side changed something
			local theirs = {}
			for _, c in s.theirs do
				table.insert(theirs, c.uid)
			end
			local key = table.concat(theirs, ",")
			if lastOffer ~= key and lastOffer ~= "" then
				changedAt = os.clock()
			end
			lastOffer = key
		end
		ctx.maid.add(Store.changed("trade", refresh))
		ctx.maid.add(Store.changed("creatures", refresh))
		ctx.maid.add(task.spawn(function()
			while true do
				local s = Store.get("trade")
				if s and s.locksAt then
					note.Text = T("ui_trade_locks", { n = math.max(0, math.ceil(s.locksAt - workspace:GetServerTimeNow())) })
					note.TextColor3 = Theme.good
				elseif changedAt > 0 and os.clock() - changedAt < 5 then
					note.Text = T("ui_trade_changed", { name = if s then s.with.name else "" })
					note.TextColor3 = Theme.bad
				else
					note.Text = T("ui_trade_note")
					note.TextColor3 = Theme.soft
				end
				task.wait(0.2)
			end
		end))
	end,
}
