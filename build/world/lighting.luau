-- assets/Lighting.rbxm: the last light of a violet dusk, filled from below so nothing goes black or clips. The client blends the other zones from these values.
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
		ClockTime = 17.2, GeographicLatitude = 24, Brightness = 1.6, ExposureCompensation = -0.05,
		Ambient = rgb(104, 96, 132), OutdoorAmbient = rgb(120, 110, 150),
		ColorShift_Top = rgb(30, 16, 8), ColorShift_Bottom = rgb(0, 0, 0),
		EnvironmentDiffuseScale = 0.25, EnvironmentSpecularScale = 0, GlobalShadows = true, ShadowSoftness = 0.25,
		LightingStyle = Enum.LightingStyle.Soft, PrioritizeLightingQuality = false, FogEnd = 100000,
	})
	make("Atmosphere", "Atmosphere", { Density = 0.27, Offset = 0, Color = rgb(196, 170, 226), Decay = rgb(126, 92, 172), Glare = 0, Haze = 1.1 }, l)
	make("Sky", "Sky", { CelestialBodiesShown = true, StarCount = 3000, SunAngularSize = 14, MoonAngularSize = 11 }, l)
	make("BloomEffect", "Bloom", { Intensity = 0.22, Size = 18, Threshold = 2 }, l)
	make("ColorCorrectionEffect", "Grade", { Brightness = -0.02, Contrast = 0.08, Saturation = 0.12, TintColor = rgb(255, 250, 248) }, l)
	make("SunRaysEffect", "SunRays", { Intensity = 0.015, Spread = 0.5 }, l)
	return l
end
