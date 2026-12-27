--!strict
-- A dashed ring of light lying on the ground: how far something sees, or a clock (share = how much of it is still lit).
--   local r = Ring.new(center, radius, color)   r:set(share, color?, alpha?)   r:destroy()
local Emit = require(script.Parent.Emit)
local Ground = require(script.Parent.Ground)
local Quality = require(script.Parent.Quality)

local Ring = {}
Ring.__index = Ring
local STUDS, FEWEST, MOST = 4, 10, { 18, 28, 36 } -- length of a dash and its gap; dashes by device tier

export type Ring = typeof(setmetatable({} :: { parts: { Part }, lit: number, alpha: number, color: Color3 }, Ring))

-- flat: every dash at the height of the centre (rings that open and close quickly); otherwise each one lies on the ground.
function Ring.new(center: Vector3, radius: number, color: Color3, alpha: number?, flat: boolean?): Ring
	local n = math.clamp(math.floor(radius * 2 * math.pi / STUDS), FEWEST, MOST[Quality.tier])
	local self = setmetatable({ parts = {}, lit = n, alpha = alpha or 0.25, color = color }, Ring)
	for i = 1, n do
		local a = (i - 0.5) / n * math.pi * 2
		local out = Vector3.new(math.sin(a), 0, -math.cos(a))
		local at = center + out * radius
		local p = Instance.new("Part")
		p.Name, p.Anchored = "RingDash", true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Material, p.Color, p.Transparency = Enum.Material.Neon, color, self.alpha
		p.Size = Vector3.new(radius * 2 * math.pi / n * 0.62, 0.16, 0.42)
		local lying = (if flat then at else Ground.snap(at)) + Vector3.new(0, 0.12, 0)
		p.CFrame = CFrame.lookAt(lying, lying + out)
		p.Parent = Emit.root()
		self.parts[i] = p
	end
	return self
end

-- Only touches the dashes that change: safe to call every frame.
function Ring.set(self: Ring, share: number, color: Color3?, alpha: number?)
	local c, t = color or self.color, alpha or self.alpha
	local lit = math.ceil(math.clamp(share, 0, 1) * #self.parts)
	if lit == self.lit and c == self.color and t == self.alpha then
		return
	end
	self.lit, self.color, self.alpha = lit, c, t
	for i, p in self.parts do
		p.Color = c
		p.Transparency = if i <= lit then t else 1
	end
end

function Ring.destroy(self: Ring)
	for _, p in self.parts do
		p:Destroy()
	end
end

return Ring
