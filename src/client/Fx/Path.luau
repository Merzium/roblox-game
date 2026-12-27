--!strict
-- A quiet dotted line on the ground from my feet to a place: a suggestion, not an order. It hangs from the character, so it
-- costs nothing per frame.   Path.new(color) -> { point(target?), destroy() }
local Emit = require(script.Parent.Emit)
local Textures = require(script.Parent.Textures)
local Where = require(script.Parent.Where)

return {
	new = function(color: Color3)
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Textures.star, Enum.TextureMode.Wrap, 4.5, 0.9
		beam.Width0, beam.Width1, beam.FaceCamera, beam.Segments = 1, 1, true, 2
		beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.7, 0, 1.5
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.45), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
		local function point(target: Vector3?)
			local root = if target then Where.root() else nil
			if target then
				b.CFrame = CFrame.new(target + Vector3.new(0, 0.6, 0))
			end
			local home = if root then Emit.root() else nil
			if beam.Parent ~= home then
				b.Parent, beam.Parent = home, home
			end
			if a.Parent ~= root then
				a:Destroy() -- the last one went away with its character
				a = Instance.new("Attachment")
				a.Name, a.CFrame, a.Parent = "PathStart", CFrame.new(0, -2.4, 0), root
				beam.Attachment0 = a
			end
		end
		return {
			point = point,
			destroy = function()
				a:Destroy()
				b:Destroy()
				beam:Destroy()
			end,
		}
	end,
}
