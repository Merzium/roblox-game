--!strict
-- Ancient altar: Mythic seeds made from materials, and the one Secret seed the runes awaken.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Parts = require(UI.Parts)
local Portrait = require(UI.Portrait)
local Request = require(UI.Request)
local Species = require(Shared.Config.Species)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local PRIMORDIA_TREE, PRIMORDIA_FORMS = 20, 12 -- as in BiomeService, which decides

return {
	icon = "altar",
	title = function()
		return T("ui_title_altar")
	end,
	build = function(ctx)
		local scroll = Kit.scroll(ctx.body, {})
		Kit.grid(scroll, 2, if ctx.compact then 202 else 236, 10)
		local checks = {}
		for i, s in Species.list do
			if s.source == "craft" or s.source == "rune" then
				local card = Kit.card(scroll, { Name = "Craft_" .. s.id, LayoutOrder = i })
				local pic, view = Parts.picture(card, s.id, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(0.38, -8, 1, -16) })
				Portrait.set(view, s.id, 3, "base", "none", not (Store.get("codex") or {})[s.id .. ":base"])
				Parts.rarity(pic, s.rarity, { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(94, 22), ZIndex = 3 })
				local side = Kit.group(card, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.new(0.62, -20, 1, -16) })
				Kit.text(side, T("species_" .. s.id), 23, { Position = UDim2.fromOffset(2, 4), Size = UDim2.new(1, -4, 0, 23) })
				local craft: Kit.Button
				craft = Kit.button(side, { Name = "Make_" .. s.id, text = T("ui_craft"), textSize = 21, color = "green", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 56), onClick = function()
					Request(craft, "Craft", s.id)
				end })
				if s.craft then
					local a, b = {}, {}
					for k, id in { "amberSap", "sunstone", "frostCore", "starShard" } do
						(if k <= 2 then a else b)[id] = s.craft[id]
					end
					local _, first = Parts.costs(side, nil, a, { Position = UDim2.fromOffset(0, if ctx.compact then 34 else 46), Size = UDim2.new(1, 0, 0, 34) })
					local _, second = Parts.costs(side, nil, b, { Position = UDim2.fromOffset(0, if ctx.compact then 74 else 88), Size = UDim2.new(1, 0, 0, 34) })
					table.insert(checks, function()
						local one, two = first(), second()
						craft.setEnabled(one and two)
					end)
				else
					Kit.text(side, T("ui_rune_seed"), 17, { wrap = true, TextColor3 = Theme.soft, Position = UDim2.fromOffset(2, 36), Size = UDim2.new(1, -4, 0, 40) })
					local need = Kit.text(side, "", 17, { Name = "RuneNeed", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -68), Size = UDim2.new(1, -4, 0, 17) })
					table.insert(checks, function()
						local tree, forms = (Store.get("upgrades") or {}).tree or 0, (Store.get("stats") or {}).discovered or 0
						local taken = (Store.get("runes") or {}).secret == true
						need.Text = if taken then T("ui_claimed") else T("ui_rune_need", { tree = tree, treeGoal = PRIMORDIA_TREE, n = forms, goal = PRIMORDIA_FORMS })
						craft.setEnabled(not taken and tree >= PRIMORDIA_TREE and forms >= PRIMORDIA_FORMS)
					end)
				end
			end
		end
		for _, key in { "items", "runes" } do
			ctx.maid.add(Store.changed(key, function()
				for _, check in checks do
					check()
				end
			end))
		end
	end,
}
