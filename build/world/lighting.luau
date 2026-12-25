-- assets/Lighting.rbxm: a soft early afternoon that never clips: bright plastic already glares with little light. The client blends the other zones from these values.
local roblox = require("@lune/roblox")
local Instance, Color3, Enum = roblox.Instance, roblox.Color3, roblox.Enum
local rgb = Color3.fromRGB

local function make(class, name, props, parent)
	local i = Instance.new(class)
	i.Name = name
	for k, v in props do i[k] = v end
	i.Parent = parent
	return i
end

return function()
	local l = make("Lighting", "Lighting", {
		ClockTime = 14, GeographicLatitude = 30, Brightness = 1.7, ExposureCompensation = -0.15,
		Ambient = rgb(84, 84, 102), OutdoorAmbient = rgb(100, 100, 118),
		ColorShift_Top = rgb(24, 20, 10), ColorShift_Bottom = rgb(0, 0, 0),
		EnvironmentDiffuseScale = 0.25, EnvironmentSpecularScale = 0, GlobalShadows = true, ShadowSoftness = 0.25,
		LightingStyle = Enum.LightingStyle.Soft, PrioritizeLightingQuality = false, FogEnd = 100000,
	})
	make("Atmosphere", "Atmosphere", { Density = 0.24, Offset = 0, Color = rgb(204, 228, 255), Decay = rgb(122, 164, 224), Glare = 0, Haze = 0.5 }, l)
	make("Sky", "Sky", { CelestialBodiesShown = true, StarCount = 1500, SunAngularSize = 14, MoonAngularSize = 11 }, l)
	make("BloomEffect", "Bloom", { Intensity = 0.1, Size = 14, Threshold = 2.4 }, l)
	make("ColorCorrectionEffect", "Grade", { Brightness = -0.02, Contrast = 0.08, Saturation = 0.12, TintColor = rgb(255, 252, 246) }, l)
	make("SunRaysEffect", "SunRays", { Intensity = 0.015, Spread = 0.5 }, l)
	return l
end
