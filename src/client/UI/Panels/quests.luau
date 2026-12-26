--!strict
-- Tutorial step, daily and weekly quests, achievements. Finished rows are claimed by hand.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Events = require(UI.Events)
local Format = require(Shared.Format)
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Progress = require(UI.Progress)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local ACHIEVEMENT_ICON = { a_pick = "basket", a_level = "coin", a_rare = "crystal", a_codex = "book", a_steal = "glove", a_defend = "shield", a_event = "firework", a_kudos = "heart", a_rebirth = "evolve" }

local function reward(parent: Instance, icon: string, amount: number, y: number)
	local g = Kit.group(parent, { Position = UDim2.new(1, -262, 0, y), Size = UDim2.fromOffset(92, 26) })
	Icons.new(g, icon, 26, {})
	Kit.text(g, Format.number(amount), 20, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 32, 0.5, 0), Size = UDim2.new(1, -32, 0, 20) })
end

return {
	icon = "scroll",
	title = function()
		return T("ui_title_quests")
	end,
	tabs = function()
		return {
			{ id = "daily", icon = "sun", label = T("ui_tab_daily") }, { id = "weekly", icon = "clock", label = T("ui_tab_weekly") },
			{ id = "achievements", icon = "trophy", label = T("ui_tab_achievements") }, { id = "events", icon = "eclipse", label = T("ui_tab_events") },
		}
	end,
	build = function(ctx)
		if ctx.tab == "events" then
			Events.build(ctx)
			return
		end
		local achievements = ctx.tab == "achievements"
		if not achievements then
			Kit.text(ctx.body, T(if ctx.tab == "daily" then "ui_daily_note" else "ui_weekly_note"), 18, { Name = "Note", TextColor3 = Theme.soft, Position = UDim2.fromOffset(6, 4), Size = UDim2.new(1, -12, 0, 18) })
		end
		local holder = Kit.group(ctx.body, { Position = UDim2.fromOffset(0, if achievements then 0 else 30), Size = UDim2.new(1, 0, 1, if achievements then 0 else -30) })
		local scroll = Kit.scroll(holder, {})
		Kit.list(scroll, 10)
		local render = Kit.keyed(function(q)
			local card = Kit.card(scroll, { Name = "Quest_" .. q.id, Size = UDim2.new(1, 0, 0, 84) })
			local tutorial = string.sub(q.id, 1, 2) == "t_"
			local well = Kit.box(card, { BackgroundColor3 = if tutorial then Theme.ramp.orange.face else Theme.well, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0, 66, 1, -16), radius = 12 })
			Icons.new(well, ACHIEVEMENT_ICON[q.id] or (if tutorial then "home" else "scroll"), 46, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
			local text = Kit.text(card, "", 20, { Name = "Text", Position = UDim2.fromOffset(86, 15), Size = UDim2.new(1, -86 - 272, 0, 20) })
			local _, setBar = Kit.bar(card, Theme.ramp.green.face, { Position = UDim2.fromOffset(86, 46), Size = UDim2.new(1, -86 - 280, 0, 24) })
			if q.coins > 0 then
				reward(card, "coin", q.coins, 13)
			end
			if q.gems > 0 then
				reward(card, "gem", q.gems, if q.coins > 0 then 45 else 29)
			end
			local claim: Kit.Button
			claim = Kit.button(card, { Name = "Claim_" .. q.id, text = T("ui_claim"), textSize = 20, color = "green", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(148, 58), onClick = function()
				Request(claim, if achievements then "ClaimAchievement" else "ClaimQuest", q.id)
			end })
			return { root = card, text = text, setBar = setBar, claim = claim }
		end, function(row, q)
			row.text.Text = if achievements then `{T("achievement_" .. q.id)}: {q.text}` else q.text
			row.setBar(q.have / q.goal, `{Format.number(q.have)} / {Format.number(q.goal)}`)
			row.claim.setText(T(if q.claimed then "ui_claimed" elseif q.done then "ui_claim" else "ui_in_progress"))
			row.claim.setEnabled(q.done and not q.claimed)
		end)
		local empty = Kit.empty(ctx.body, "scroll", T("ui_no_quests"))
		local function refresh()
			if not (Store.get("stats") and Store.get("quests")) then
				return
			end
			local items: { any } = {}
			if achievements then
				for _, a in Progress.achievements() do
					a.key ..= tostring(a.tier) -- a new tier is a new row: its reward differs
					table.insert(items, a)
				end
			else
				local step = Progress.tutorial()
				if step and ctx.tab == "daily" then
					table.insert(items, step)
				end
				for _, q in Progress.list(ctx.tab) do
					table.insert(items, q)
				end
			end
			render(items)
			empty.Visible = #items == 0
		end
		for _, key in { "quests", "stats", "achievements" } do
			ctx.maid.add(Store.changed(key, refresh))
		end
	end,
}
