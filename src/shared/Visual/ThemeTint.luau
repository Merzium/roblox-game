--!strict
-- A colour moved to the family of a sanctuary theme (palette of Config/Cosmetics), keeping its own light and shade.
-- Used by the server for Parts (PlotTheme) and by the client for the sculpted meshes over them (Fx/MeshProps).
local MIDDLE: { [string]: number } = { glow = 1, leaf = 0.88, roof = 0.42, ground = 0.5, stone = 0.55 } -- usual brightness of each role

return function(base: Color3, palette: { [string]: Color3 }, role: string): Color3
	local h, s, v = palette[role]:ToHSV()
	local _, _, light = base:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v * light / MIDDLE[role], 0, 1))
end
