--!strict
-- Collection tab: the six origins, how many of each are on my pedestals and the bonus that gives.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent
local Economy = require(Shared.Logic.Economy)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Origins = require(Shared.Config.Origins)
local Parts = require(UI.Parts)
local Portrait = require(UI.Portrait)
local Roster = require(UI.Roster)
local Species = require(Shared.Config.Species)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

return function(ctx: any)
	Kit.text(ctx.body, T("ui_resonance_note"), 18, { Name = "Note", wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 0, 44) })
	local g = Kit.group(ctx.body, { Position = UDim2.fromOffset(4, 48), Size = UDim2.new(1, -8, 1, -50) })
	local most = Origins.STEPS[#Origins.STEPS].count
	local updates = {}
	for i, origin in Origins.list do
		local card = Kit.card(g, { Name = "Origin_" .. origin.id, Position = UDim2.new((i - 1) % 3 / 3, 4, (i - 1) // 3 / 2, 3), Size = UDim2.new(1 / 3, -8, 0.5, -6) })
		local face = Species.list[1]
		for _, s in Species.list do -- the best known one of this origin
			face = if s.origin == origin.id and (face.origin ~= origin.id or (Store.get("codex") or {})[s.id .. ":none"]) then s else face
		end
		local _, view = Parts.picture(card, face.id, { tint = origin.color, Position = UDim2.fromOffset(7, 7), Size = UDim2.new(0.42, -7, 1, -50) })
		Portrait.set(view, face.id, 1, "none", (Store.get("codex") or {})[face.id .. ":none"] ~= true)
		local side = Kit.group(card, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, -20), Size = UDim2.new(0.58, -18, 0, 84) })
		Kit.text(side, T("origin_" .. origin.id), 22, { center = true, TextColor3 = origin.color:Lerp(Theme.white, 0.25), Size = UDim2.new(1, 0, 0, 22) })
		local bonus = Kit.text(side, "", 32, { Name = "Bonus", center = true, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 32) })
		local next = Kit.text(side, "", 15, { Name = "Next", center = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(0, 66), Size = UDim2.new(1, 0, 0, 15) })
		-- one light per entity, a wider gap after each step
		local lights = {}
		for k = 1, most do
			lights[k] = Kit.box(card, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((k - 1) / most, 9, 1, -10), Size = UDim2.new(1 / most, -10, 0, 22), radius = 5, line = 1.5, lineColor = Theme.ink })
			for _, step in Origins.STEPS do
				if step.count == k then
					Kit.text(lights[k], `{step.bonus * 100}%`, 14, { outlined = true, center = true, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -4, 0.5, 0), Size = UDim2.new(1, 8, 0, 14) })
				end
			end
		end
		table.insert(updates, function(all: any)
			local row = all[origin.id] or { count = 0, bonus = 0 }
			bonus.Text = `+{row.bonus * 100}%`
			bonus.TextColor3 = if row.bonus > 0 then Theme.good else Theme.soft
			next.Text = T("ui_max")
			for j = #Origins.STEPS, 1, -1 do
				local step = Origins.STEPS[j]
				if step.count > row.count then
					next.Text = T("ui_resonance_next", { n = step.count - row.count, bonus = step.bonus * 100 })
				end
			end
			for k, light in lights do
				light.BackgroundColor3 = if k <= row.count then origin.color else Theme.ink
			end
		end)
	end
	local function refresh()
		local all = Economy.resonance(Roster.working())
		for _, update in updates do
			update(all)
		end
	end
	for _, key in { "creatures", "slots", "away" } do
		ctx.maid.add(Store.changed(key, refresh))
	end
end
