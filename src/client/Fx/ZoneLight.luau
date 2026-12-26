--!strict
-- Light, air and grading per zone, blended when the player crosses over. The lobby and the islands use the
-- place's own Lighting as authored; the other zones are differences from it.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

type Look = { clock: number, bright: number, ambient: Color3, outdoor: Color3, air: Color3, decay: Color3, density: number, haze: number, tint: Color3, saturation: number, contrast: number }
local rgb = Color3.fromRGB
local BLEND = 2.6

local looks: { [string]: Look } = {
	forest = { clock = 16.6, bright = 1.5, ambient = rgb(84, 104, 104), outdoor = rgb(98, 118, 112), air = rgb(150, 206, 190), decay = rgb(60, 104, 110), density = 0.31, haze = 1, tint = rgb(238, 255, 247), saturation = 0.1, contrast = 0.05 },
	desert = { clock = 17.7, bright = 1.5, ambient = rgb(124, 90, 90), outdoor = rgb(138, 100, 96), air = rgb(232, 134, 98), decay = rgb(150, 54, 52), density = 0.31, haze = 1.5, tint = rgb(255, 240, 228), saturation = 0.12, contrast = 0.06 },
	frost = { clock = 8.4, bright = 1.45, ambient = rgb(106, 104, 134), outdoor = rgb(120, 118, 148), air = rgb(226, 220, 255), decay = rgb(188, 172, 224), density = 0.29, haze = 0.9, tint = rgb(252, 249, 255), saturation = 0.06, contrast = 0.03 },
	arena = { clock = 18.05, bright = 1.4, ambient = rgb(112, 80, 104), outdoor = rgb(126, 90, 114), air = rgb(222, 112, 116), decay = rgb(112, 34, 74), density = 0.3, haze = 1.3, tint = rgb(255, 242, 240), saturation = 0.14, contrast = 0.08 },
	secret = { clock = 23.4, bright = 1.3, ambient = rgb(104, 96, 158), outdoor = rgb(118, 108, 172), air = rgb(112, 92, 196), decay = rgb(48, 30, 108), density = 0.28, haze = 0.8, tint = rgb(244, 242, 255), saturation = 0.12, contrast = 0.07 },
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
