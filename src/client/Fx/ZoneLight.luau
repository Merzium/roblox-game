--!strict
-- Light, air and grading per zone, blended when the player crosses over. The lobby and the islands use the
-- place's own Lighting as authored; the other zones are differences from it.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

type Look = { clock: number, bright: number, ambient: Color3, outdoor: Color3, air: Color3, decay: Color3, density: number, haze: number, tint: Color3, saturation: number, contrast: number }
local rgb = Color3.fromRGB
local BLEND = 2.6

local looks: { [string]: Look } = {
	forest = { clock = 15.2, bright = 2.3, ambient = rgb(104, 124, 128), outdoor = rgb(124, 146, 136), air = rgb(176, 222, 206), decay = rgb(84, 128, 132), density = 0.34, haze = 1.4, tint = rgb(240, 255, 240), saturation = 0.12, contrast = 0.05 },
	desert = { clock = 16.4, bright = 3, ambient = rgb(148, 120, 110), outdoor = rgb(170, 142, 118), air = rgb(255, 220, 168), decay = rgb(226, 146, 92), density = 0.32, haze = 1.8, tint = rgb(255, 244, 224), saturation = 0.1, contrast = 0.06 },
	frost = { clock = 11, bright = 2.4, ambient = rgb(120, 136, 168), outdoor = rgb(146, 164, 196), air = rgb(206, 232, 255), decay = rgb(132, 170, 224), density = 0.38, haze = 2, tint = rgb(232, 244, 255), saturation = 0.04, contrast = 0.03 },
	arena = { clock = 18.05, bright = 1.9, ambient = rgb(126, 98, 158), outdoor = rgb(140, 108, 172), air = rgb(226, 156, 232), decay = rgb(122, 74, 176), density = 0.36, haze = 2.2, tint = rgb(255, 238, 255), saturation = 0.16, contrast = 0.08 },
	secret = { clock = 13, bright = 2.1, ambient = rgb(92, 138, 150), outdoor = rgb(112, 160, 170), air = rgb(140, 240, 236), decay = rgb(62, 142, 168), density = 0.4, haze = 2, tint = rgb(226, 255, 252), saturation = 0.12, contrast = 0.07 },
}

local ZoneLight = { zone = "" }
local home: Look?
local air: Atmosphere
local grade: ColorCorrectionEffect

local function tween(instance: Instance, seconds: number, goal: { [string]: any })
	TweenService:Create(instance, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), goal):Play()
end

function ZoneLight.set(zone: string)
	local look = looks[zone] or home
	if zone == ZoneLight.zone or not look then
		return
	end
	local seconds = if ZoneLight.zone == "" then 0.05 else BLEND
	ZoneLight.zone = zone
	tween(Lighting, seconds, { ClockTime = look.clock, Brightness = look.bright, Ambient = look.ambient, OutdoorAmbient = look.outdoor })
	tween(air, seconds, { Color = look.air, Decay = look.decay, Density = look.density, Haze = look.haze })
	tween(grade, seconds, { TintColor = look.tint, Saturation = look.saturation, Contrast = look.contrast })
end

function ZoneLight.start()
	air = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	air.Parent = Lighting
	-- a grade of our own on top of the authored one, so both stay intact
	grade = Instance.new("ColorCorrectionEffect")
	grade.Name, grade.Parent = "ZoneGrade", Lighting
	home = {
		clock = Lighting.ClockTime, bright = Lighting.Brightness, ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient,
		air = air.Color, decay = air.Decay, density = air.Density, haze = air.Haze, tint = Color3.new(1, 1, 1), saturation = 0, contrast = 0,
	}
end

return ZoneLight
