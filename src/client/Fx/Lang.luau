--!strict
-- Current language, in one place: settings.lang ("es" | "en"), or the account's Roblox language when it is "auto".
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Locale = require(ReplicatedStorage.Shared.Locale)
local Store = require(script.Parent.Parent.Store)

local Lang = {}
local listeners: { () -> () } = {}
local told = "" -- compared with this, not with Locale.lang: the UI also sets the language

function Lang.changed(fn: () -> ())
	table.insert(listeners, fn)
end

local function apply(settings: any)
	local chosen = settings and settings.lang
	Locale.setLanguage(if chosen == "es" or chosen == "en" then chosen else Players.LocalPlayer.LocaleId or LocalizationService.RobloxLocaleId)
	if Locale.lang ~= told then
		told = Locale.lang
		for _, fn in listeners do
			fn()
		end
	end
end

function Lang.start()
	apply(nil)
	Store.changed("settings", apply)
end

return Lang
