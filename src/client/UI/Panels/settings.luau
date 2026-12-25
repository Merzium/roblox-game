--!strict
-- Sound, camera shake, trades and language. Everything applies at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local UI = script.Parent.Parent
local Icons = require(UI.Icons)
local Kit = require(UI.Kit)
local Locale = require(Shared.Locale)
local Request = require(UI.Request)
local Store = require(UI.Parent.Store)
local Theme = require(UI.Theme)
local T = Locale.t

local ROWS: { { key: string, icon: string, kind: string, options: { string }? } } = {
	{ key = "music", icon = "music", kind = "level" }, { key = "sfx", icon = "speaker", kind = "level" },
	{ key = "shake", icon = "shake", kind = "switch" }, { key = "trades", icon = "swap", kind = "switch" },
	{ key = "lang", icon = "globe", kind = "choice", options = { "auto", "es", "en" } },
}

local function value(key: string): string
	return (Store.get("settings") or {})[key] or ""
end

-- 0-10 with - and +, ten pips between them.
local function level(row: Frame, key: string): () -> ()
	local buttons = {}
	local function step(name: string, icon: string, delta: number, x: number)
		buttons[delta] = Kit.button(row, { Name = name .. key, icon = icon, iconSize = 24, color = "navy", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, x, 0.5, 0), Size = UDim2.fromOffset(56, 54), onClick = function()
			Request(buttons[delta], "SetSetting", key, tostring(math.clamp((tonumber(value(key)) or 0) + delta, 0, 10)))
		end })
	end
	step("Less_", "minus", -1, -10 - 56 - 206)
	step("More_", "plus", 1, -10)
	local pips = {}
	for i = 1, 10 do
		pips[i] = Kit.box(row, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -261 + (i - 1) * 18.4, 0.5, 0), Size = UDim2.fromOffset(13, 12 + i * 2), radius = 5 })
	end
	return function()
		local v = tonumber(value(key)) or 0
		for i, pip in pips do
			pip.BackgroundColor3 = if i <= v then Theme.ramp.orange.face else Theme.well
		end
		buttons[-1].setEnabled(v > 0)
		buttons[1].setEnabled(v < 10)
	end
end

local function switch(row: Frame, key: string): () -> ()
	local b: Kit.Button
	b = Kit.button(row, { Name = "Switch_" .. key, textSize = 21, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(140, 54), onClick = function()
		Request(b, "SetSetting", key, if value(key) == "on" then "off" else "on")
	end })
	return function()
		b.setText(T(if value(key) == "on" then "ui_on" else "ui_off"))
		b.setColor(if value(key) == "on" then "green" else "navy")
	end
end

local function choice(row: Frame, key: string, options: { string }): () -> ()
	local buttons = {}
	for i, option in options do
		buttons[option] = Kit.button(row, { Name = "Lang_" .. option, text = T("ui_lang_" .. option), textSize = 19, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10 - (#options - i) * 130, 0.5, 0), Size = UDim2.fromOffset(120, 54), onClick = function()
			Request(buttons[option], "SetSetting", key, option)
		end })
	end
	return function()
		for option, b in buttons do
			b.setColor(if value(key) == option then "green" else "navy")
		end
	end
end

return {
	icon = "gear",
	title = function()
		return T("ui_title_settings")
	end,
	build = function(ctx)
		local scroll = Kit.scroll(ctx.body, {})
		Kit.list(scroll, 10)
		local updates = {}
		for i, r in ROWS do
			local card = Kit.card(scroll, { Name = "Setting_" .. r.key, LayoutOrder = i, Size = UDim2.new(1, 0, 0, if ctx.compact then 70 else 84) })
			Icons.new(card, r.icon, 42, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
			local wide = if r.kind == "choice" then 406 elseif r.kind == "level" then 330 else 160
			Kit.text(card, T("ui_set_" .. r.key), 22, { Position = UDim2.new(0, 70, 0.5, -21), Size = UDim2.new(1, -70 - wide, 0, 22) })
			Kit.text(card, T("ui_set_" .. r.key .. "_note"), 16, { TextColor3 = Theme.soft, Position = UDim2.new(0, 70, 0.5, 5), Size = UDim2.new(1, -70 - wide, 0, 16) })
			table.insert(updates, if r.kind == "level" then level(card, r.key) elseif r.kind == "switch" then switch(card, r.key) else choice(card, r.key, r.options :: any))
		end
		ctx.maid.add(Store.changed("settings", function()
			for _, update in updates do
				update()
			end
		end))
	end,
}
