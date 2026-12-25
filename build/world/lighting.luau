-- assets/Lighting.rbxm: a bright, soft early afternoon. The client blends the other zones from these values.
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
		ClockTime = 14, GeographicLatitude = 30, Brightness = 2.6, ExposureCompensation = 0.05,
		Ambient = rgb(126, 124, 150), OutdoorAmbient = rgb(146, 146, 168),
		ColorShift_Top = rgb(255, 244, 222), ColorShift_Bottom = rgb(0, 0, 0),
		EnvironmentDiffuseScale = 0.5, EnvironmentSpecularScale = 0.25, GlobalShadows = true, ShadowSoftness = 0.25,
		LightingStyle = Enum.LightingStyle.Soft, PrioritizeLightingQuality = false, FogEnd = 100000,
	})
	make("Atmosphere", "Atmosphere", { Density = 0.27, Offset = 0.2, Color = rgb(204, 228, 255), Decay = rgb(122, 164, 224), Glare = 0.1, Haze = 1.1 }, l)
	make("Sky", "Sky", { CelestialBodiesShown = true, StarCount = 1500, SunAngularSize = 14, MoonAngularSize = 11 }, l)
	make("BloomEffect", "Bloom", { Intensity = 0.32, Size = 22, Threshold = 1.7 }, l)
	make("ColorCorrectionEffect", "Grade", { Brightness = 0.02, Contrast = 0.07, Saturation = 0.14, TintColor = rgb(255, 252, 246) }, l)
	make("SunRaysEffect", "SunRays", { Intensity = 0.05, Spread = 0.7 }, l)
	return l
end
