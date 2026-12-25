--!strict
-- Every texture id used by the effects. Built-in files only, so nothing needs uploading;
-- swap a line for "rbxassetid://..." once custom art exists.
local P = "rbxasset://textures/particles/"
return {
	glow = P .. "explosion01_implosion_main.dds", -- soft round glow
	ring = P .. "explosion01_shockwave_main.dds", -- soft ring
	burst = P .. "explosion01_core_main.dds", -- ragged puff, the body of a hit
	star = P .. "sparkles_main.dds", -- four-point star
	smoke = P .. "smoke_main.dds",
	flame = P .. "fire_main.dds",
}
