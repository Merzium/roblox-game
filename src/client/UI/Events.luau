--!strict
-- Quests tab: the world events, what to do in each one and which one is running.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent
local Events = require(Shared.Config.Events)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Nav = require(UI.Nav)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local Tab = {}
Tab.ICON = { rain = "basket", apparition = "eye", double = "coin", hunt = "glove", meteor = "crystal", invasion = "flame", boss = "mask" } :: { [string]: string }

function Tab.build(ctx: any)
	Kit.text(ctx.body, T("ui_events_note", { n = Events.INTERVAL // 60 }), 18, { Name = "Note", TextColor3 = Theme.soft, Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 18) })
	local holder = Kit.group(ctx.body, { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 1, -30) })
	local scroll = Kit.scroll(holder, {})
	Kit.grid(scroll, 2, 112, 10)
	local rows = {}
	for i, e in Events.list do
		local card = Kit.card(scroll, { Name = "Event_" .. e.id, LayoutOrder = i })
		local bed = Kit.box(card, { BackgroundColor3 = Theme.well, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, 72, 1, -16), radius = 8 })
		Icons.new(bed, Tab.ICON[e.id], 54, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		Kit.text(card, T("event_" .. e.id), 20, { Position = UDim2.fromOffset(92, 10), Size = UDim2.new(1, -92 - 96, 0, 20) })
		Kit.text(card, T("event_desc_" .. e.id), 16, { Name = "What", wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(92, 38), Size = UDim2.new(1, -92 - 96, 1, -44) })
		local go: Kit.Button
		go = Kit.button(card, { Name = "Go_" .. e.id, text = T("ui_go"), textSize = 20, color = "red", Visible = false, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.fromOffset(80, 54), onClick = function()
			if Request(go, "Travel", e.zone) then
				Nav.close()
			end
		end })
		local time = Kit.text(card, "", 17, { Name = "Time", align = "right", TextColor3 = Theme.coin, Position = UDim2.new(1, -96, 0, 14), Size = UDim2.fromOffset(86, 17) })
		rows[e.id] = { bed = bed, go = go, time = time }
	end
	ctx.maid.add(task.spawn(function()
		while true do
			local now = Store.get("event")
			for id, row in rows do
				local on = now ~= nil and now.id == id
				row.bed.BackgroundColor3 = if on then Theme.ramp.red.lip else Theme.well
				row.go.root.Visible = on
				row.time.Text = if on then Format.time(now.endsAt - workspace:GetServerTimeNow()) else ""
			end
			task.wait(0.5)
		end
	end))
end

return Tab
