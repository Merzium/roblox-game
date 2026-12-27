--!strict
-- A line of light from one point to another that arches, stays a moment and fades: where did it go?
local Anim = require(script.Parent.Anim)
local Emit = require(script.Parent.Emit)
local Textures = require(script.Parent.Textures)

return function(from: Vector3, to: Vector3, color: Color3, seconds: number?)
	local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	local up = CFrame.Angles(0, 0, math.rad(90)) -- the curve leaves along the X axis of each end
	a.CFrame, b.CFrame = CFrame.new(from) * up, CFrame.new(to) * up
	beam.Attachment0, beam.Attachment1 = a, b
	local bow = math.min((to - from).Magnitude * 0.3, 14)
	beam.CurveSize0, beam.CurveSize1, beam.Segments = bow, -bow, 16
	beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Textures.star, Enum.TextureMode.Wrap, 2.5, 2.5
	beam.Width0, beam.Width1, beam.FaceCamera = 1.4, 1.4, true
	beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.9, 0, 3
	beam.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.4))
	a.Parent, b.Parent, beam.Parent = Emit.root(), Emit.root(), Emit.root()
	Anim.run(seconds or 2.2, function(u)
		local k = 1 - math.max(0, u - 0.4) / 0.6
		beam.Width0, beam.Width1 = 1.4 * k, 1.4 * k
	end, function()
		a:Destroy()
		b:Destroy()
		beam:Destroy()
	end)
end
