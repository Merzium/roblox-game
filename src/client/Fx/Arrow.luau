--!strict
-- A chunky 3D arrow that floats in front of the player and a dotted light path on the ground, both pointing at a target.
-- Used by the tutorial, by thieves (own gate) and by victims (the thief). Arrow.new(color) -> { point(target?), destroy() }
local Anim = require(script.Parent.Anim)
local Emit = require(script.Parent.Emit)
local Textures = require(script.Parent.Textures)
local Where = require(script.Parent.Where)

local Arrow = {}
local NEAR, AHEAD, HEIGHT = 9, 5, 3.4

local function piece(class: string, size: Vector3, offset: CFrame, color: Color3): any
	local p: any = Instance.new(class :: any)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Size = Enum.Material.SmoothPlastic, color, size
	return { part = p, offset = offset }
end

function Arrow.new(color: Color3)
	local dark = color:Lerp(Color3.new(0, 0, 0), 0.35)
	-- built along -Z: shaft, then two wedges that form the head; the dark plate below is the outline
	local flat = CFrame.Angles(0, 0, math.rad(90))
	local pieces = {
		piece("Part", Vector3.new(0.8, 0.5, 1.5), CFrame.new(0, 0, 0.75), color),
		piece("WedgePart", Vector3.new(0.5, 1, 1.3), CFrame.new(0.5, 0, -0.62) * flat:Inverse(), color),
		piece("WedgePart", Vector3.new(0.5, 1, 1.3), CFrame.new(-0.5, 0, -0.62) * flat, color),
		piece("Part", Vector3.new(1.1, 0.3, 1.8), CFrame.new(0, -0.2, 0.78), dark),
		piece("WedgePart", Vector3.new(0.3, 1.35, 1.7), CFrame.new(0.67, -0.2, -0.75) * flat:Inverse(), dark),
		piece("WedgePart", Vector3.new(0.3, 1.35, 1.7), CFrame.new(-0.67, -0.2, -0.75) * flat, dark),
	}
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Texture, beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Textures.star, Enum.TextureMode.Wrap, 3, 1.4
	beam.Width0, beam.Width1, beam.FaceCamera, beam.Segments = 1.6, 1.6, true, 12
	beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.8, 0, 2
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.15), NumberSequenceKeypoint.new(0.85, 0.15), NumberSequenceKeypoint.new(1, 1) })

	local self = { target = nil :: Vector3?, visible = false }
	local stop: (() -> ())?
	local function show(on: boolean)
		if self.visible == on then
			return
		end
		self.visible = on
		for _, p in pieces do
			p.part.Parent = if on then Emit.root() else nil
		end
		a0.Parent = if on then Emit.root() else nil
		a1.Parent = if on then Emit.root() else nil
		beam.Parent = if on then Emit.root() else nil
	end
	local function frame(t: number)
		local from, to = Where.position(), self.target
		if not from or not to or (to - from).Magnitude < NEAR then
			show(false)
			return
		end
		show(true)
		local flatTo = Vector3.new(to.X, from.Y, to.Z)
		local dir = if (flatTo - from).Magnitude > 0.1 then (flatTo - from).Unit else Vector3.zAxis
		local at = from + dir * (AHEAD + math.sin(t * 5) * 0.45) + Vector3.new(0, HEIGHT, 0)
		local cf = CFrame.lookAt(at, at + dir) * CFrame.Angles(math.rad(-14), 0, 0)
		for _, p in pieces do
			p.part.CFrame = cf * p.offset
		end
		a0.CFrame = CFrame.new(from - Vector3.new(0, 2.2, 0))
		a1.CFrame = CFrame.new(to + Vector3.new(0, 0.6, 0))
	end
	-- nil hides it
	function self.point(target: Vector3?)
		self.target = target
		if target and not stop then
			stop = Anim.loop(frame)
		elseif not target and stop then
			stop()
			stop = nil
			show(false)
		end
	end
	function self.destroy()
		self.point(nil)
		for _, p in pieces do
			p.part:Destroy()
		end
		a0:Destroy()
		a1:Destroy()
		beam:Destroy()
	end
	return self
end

return Arrow
