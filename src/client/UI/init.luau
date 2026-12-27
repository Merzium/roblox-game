--!strict
-- The whole interface. Main.client calls UI.start(); other controllers use:
--   UI.open(panel, args?)   nest {slot} (one pedestal), bag, codex, quests, shop, cosmetics, robux, upgrades,
--                           map, players, boards, trade, rebirth, settings, growth, trials, gift, album
--   UI.close()  UI.isOpen()  UI.toast(kind, text)  UI.found(species, mutation)  UI.place(name, color, above?)  UI.clicked (signal: a button was pressed)
--   UI.challenge(state?)  UI.trial(state?)  UI.reward{...}  UI.powerPressed(fn)  UI.powerCooldown(id, seconds): types in Adventure/types.luau
-- XP, chain, jobs, levels, powers and ranks are shown from State and Fx: nobody has to call anything.
local GuiService = game:GetService("GuiService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Challenge = require(script.Adventure.Challenge)
local Dialogs = require(script.Dialogs)
local Flights = require(script.Flights)
local Hud = require(script.Hud)
local Alerts = require(script.Alerts)
local Kit = require(script.Kit)
local Locale = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Locale"))
local Moments = require(script.Adventure.Moments)
local Nav = require(script.Nav)
local Powers = require(script.Adventure.Powers)
local Race = require(script.Adventure.Race)
local Remote = require(script.Parent.Remote)
local Reward = require(script.Adventure.Reward)
local Screen = require(script.Screen)
local Store = require(script.Parent.Store)
local Title = require(script.Title)
local Toasts = require(script.Toasts)
local Types = require(script.Adventure.types)
local Unlocks = require(script.Adventure.Unlocks)
local Window = require(script.Window)

export type Context = { body: Frame, maid: Kit.Maid, tab: string, args: { [string]: any }, width: number, height: number, compact: boolean }

local UI = { clicked = Kit.clicked.Event }
local root: Frame
-- Names other systems may use -> panel module and tab.
local ALIAS: { [string]: { string } } = {
	cosmetics = { "shop", "cosmetics" }, robux = { "shop", "robux" }, players = { "map", "players" },
	trials = { "growth", "trials" }, gift = { "quests", "gift" }, album = { "codex", "memories" },
}
local open: { id: string, tab: string, args: { [string]: any }, window: any, maid: Kit.Maid }? = nil

local function draw(id: string, tab: string, args: { [string]: any })
	local current = open :: any
	current.maid.clean()
	current.tab = tab
	local panel = require(script.Panels:FindFirstChild(id)) :: any
	local window = current.window
	window:select(tab)
	panel.build({ body = window:clear(), maid = current.maid, tab = tab, args = args, width = window.width, height = window.height, compact = Screen.compact })
end

local function shut()
	local current = open
	if current then
		open = nil
		current.maid.clean()
		current.window:close()
	end
end

function UI.isOpen(): boolean
	return open ~= nil or Dialogs.isOpen()
end

function UI.close()
	if Dialogs.isOpen() then
		Dialogs.close()
		return
	end
	local was = open
	shut()
	if was then
		if was.id == "trade" and Store.get("trade") then
			task.spawn(Remote.call, "TradeCancel")
		end
		Hud.setVisible(true)
		Alerts.setPanel(false)
		Challenge.setHidden(false)
		GuiService.SelectedObject = nil
	end
end

function UI.open(name: string, args: { [string]: any }?)
	local id, tab = name, nil :: string?
	if ALIAS[name] then
		id, tab = ALIAS[name][1], ALIAS[name][2]
	elseif name == "trade" and not Store.get("trade") then
		id, tab = "map", "players" -- nobody to trade with yet: pick a player
	end
	local module = script.Panels:FindFirstChild(id)
	if not module or not root then
		warn(`[UI] unknown panel {name}`)
		return
	end
	local panel = require(module) :: any
	local tabs = if panel.tabs then (panel.tabs :: any)() else nil
	local first = tab or (args and args.tab) or (if tabs then tabs[1].id else "")
	shut()
	local a = args or {}
	local window = Window.new(root, {
		title = panel.title(a), icon = panel.icon, tabs = tabs, active = first, onClose = UI.close,
		onTab = function(t: string)
			if open and open.tab ~= t then
				draw(id, t, a)
			end
		end,
	})
	open = { id = id, tab = first, args = a, window = window, maid = Kit.maid() }
	Hud.setVisible(false)
	Alerts.setPanel(true)
	Challenge.setHidden(true)
	draw(id, first, a)
	if string.find(UserInputService:GetLastInputType().Name, "Gamepad") then
		GuiService.SelectedObject = window.firstButton
	end
end

function UI.toast(kind: string, text: string)
	Toasts.show(kind, Locale.t(text)) -- plain text passes through, a Locale key is translated
end

function UI.found(species: string, mutation: string)
	Dialogs.found(species, mutation)
end

-- The name of a place: just crossed into, or (above = a line over it) just opened, which also leaves any panel
-- and comes back to the map if it was opened from there, where the button now travels.
function UI.place(name: string, color: Color3, above: string?)
	local map = if above and open and open.id == "map" then open.tab else nil
	if above then
		UI.close()
	end
	if not UI.isOpen() then
		Title(root, name, color, above)
	end
	if map then
		task.delay(3.3, function()
			if not UI.isOpen() then
				UI.open("map", { tab = map })
			end
		end)
	end
end

-- What the motion lane tells the interface (Adventure/types.luau).
UI.powerPressed, UI.powerCooldown = Powers.pressed, Powers.cooldown
function UI.challenge(state: Types.Challenge?)
	Challenge.set(state)
end
function UI.trial(state: Types.Trial?)
	Race.set(state)
end
function UI.reward(reward: Types.Reward)
	Reward(root, reward)
end

-- "auto" follows the Roblox language of the account.
local function language(setting: string?): string
	if setting == "es" or setting == "en" then
		return setting
	end
	return Players.LocalPlayer.LocaleId or LocalizationService.RobloxLocaleId
end

local function redraw()
	Hud.build(root)
	Alerts.build(root)
	Challenge.start(root)
	if open then
		local id, tab, args = open.id, open.tab, open.args
		shut()
		UI.open(id, { tab = tab, slot = args.slot })
	end
end

function UI.start()
	if root then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "GameUI"
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ClipToDeviceSafeArea = false -- the scrim also covers the notch
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 10
	Nav.open, Nav.close, Nav.toast = UI.open, UI.close, UI.toast
	Locale.setLanguage(language(nil))
	root = Screen.start(gui)
	Toasts.start(root)
	Dialogs.start(root)
	Flights.start(root)
	Race.start(root)
	Challenge.start(root)
	Moments.blocked = UI.isOpen
	Hud.build(root)
	Alerts.start(root)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Screen.changed:Connect(redraw)
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false) -- its corner holds the quest card

	local drawn = Locale.lang -- not read back from Locale: Fx/Lang sets it too, in any order
	Store.changed("settings", function(settings)
		Locale.setLanguage(language(settings.lang))
		if Locale.lang ~= drawn then
			drawn = Locale.lang
			redraw()
		end
	end)
	Remote.on("Notify", function(kind: string, key: string, args: { [string]: any }?)
		if key == "toast_trade_request" and args then
			Alerts.tradeRequest(args)
			return
		end
		Toasts.show(kind, Locale.t(key, args))
	end)
	Remote.on("Fx", function(name: string, payload: { [string]: any })
		if name == "Discover" then
			Toasts.show("rare", Locale.t("ui_discovered", { species = "species_" .. payload.species, gems = payload.gems }))
		elseif name == "KeeperLevel" then
			Unlocks.level(root, payload)
		end
	end)
	-- the server opens and closes trades
	local trading = false
	Store.changed("trade", function(session)
		if session and not trading then
			trading = true
			UI.open("trade")
		elseif not session and trading then
			trading = false
			if open and open.id == "trade" then
				UI.close()
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if UI.isOpen() and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) then
			UI.close()
		end
	end)
end

return UI
