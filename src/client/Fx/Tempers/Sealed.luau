--!strict
-- Sealed: stones rise around it, chained to it by dull lines. Touch one and its rune lights up with a note, its line turns to
-- light and the ring around everything starts running out. All lit in time = free. Too slow = they sink, and rise again dark.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tempers = require(ReplicatedStorage.Shared.Config.Tempers)

local Fx = script.Parent.Parent
local Audio = require(Fx.Parent.Controllers.AudioController)
local Creatures = require(Fx.Parent.Controllers.CreatureController) :: any
local Emit = require(Fx.Emit)
local Figure = require(Fx.Figure)
local Ground = require(Fx.Ground)
local Limbs = require(Fx.Limbs)
local Ring = require(Fx.Ring)
local Sign = require(Fx.Sign)
local Where = require(Fx.Where)

local rules = Tempers.sealed
local DARK, LIT, HURRY, CHAIN = Color3.fromRGB(64, 78, 96), Color3.fromRGB(110, 255, 204), Color3.fromRGB(255, 96, 82), Color3.fromRGB(116, 98, 160)
local RISE, APART, SINK, DEPTH = 0.55, 0.12, 0.4, 5 -- seconds to come up, between one and the next, to go down; studs
local HURRY_SECONDS = 3
local NOTE = { 1, 1, 1, 1.335, 1.587 } -- after the three recorded notes the chord goes on climbing

type Stone = { figure: Figure.Figure, at: CFrame, beam: Beam, a: Attachment, b: Attachment, lit: boolean, flash: number }

return function(d: any)
	local center = d.position
	local heart = center + Vector3.new(0, Creatures.height(d.id) * 0.5, 0)
	local stones: { Stone } = {}
	local ring = Ring.new(center, rules.radius + 2.5, LIT, 0.4)
	local here = Sign.new(center, { icon = "arrow", turn = 90, px = 46 })
	local born, sinkAt, tick, seconds = os.clock(), nil :: number?, 0, 0
	for i = 1, d.stones do
		local at = Ground.snap(Tempers.stone(center, i, d.stones, d.phase))
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.CFrame, b.CFrame = CFrame.new(at + Vector3.new(0, 2.4, 0)), CFrame.new(heart)
		beam.Attachment0, beam.Attachment1, beam.FaceCamera, beam.Segments = a, b, true, 2
		beam.LightInfluence, beam.Width0, beam.Width1 = 0, 0.3, 0.3
		beam.Color, beam.Transparency = ColorSequence.new(CHAIN), NumberSequence.new(0.45)
		a.Parent, b.Parent, beam.Parent = Emit.root(), Emit.root(), Emit.root()
		local figure = Figure.new("SealStone")
		figure:glow(DARK)
		stones[i] = { figure = figure, at = CFrame.lookAt(at, Vector3.new(center.X, at.Y, center.Z)) * CFrame.Angles(0, math.pi, 0), beam = beam, a = a, b = b, lit = false, flash = 0 }
	end
	Audio.play("stones", { at = center })
	Creatures.feel(d.id, "bound")

	local function light(s: Stone, on: boolean)
		s.lit, s.flash = on, if on then 1 else 0
		s.figure:glow(if on then LIT else DARK)
		s.beam.Color = ColorSequence.new(if on then LIT else CHAIN)
		s.beam.Transparency = NumberSequence.new(if on then 0.05 else 0.45)
		s.beam.LightEmission, s.beam.Brightness = if on then 1 else 0, if on then 3 else 1
		if on then
			Emit.play("seal", s.at * CFrame.new(0, 2.4, 0), { color = LIT })
		end
	end

	local function frame(now: number, t: number, dt: number)
		local count, fresh, lost = 0, false, false
		for i, s in stones do
			local on = bit32.btest(d.lit, bit32.lshift(1, i - 1))
			count += if on then 1 else 0
			fresh, lost = fresh or (on and not s.lit), lost or (s.lit and not on)
			if on ~= s.lit then
				light(s, on)
			end
		end
		if fresh then
			Audio.play("seal" .. math.min(count, 3), { at = center, pitch = NOTE[count] })
		elseif lost and d.won == 0 then
			sinkAt = os.clock()
			Audio.play("lost", { at = center })
			Emit.play("hop", CFrame.new(center), { color = HURRY })
		end
		local sunk = if sinkAt then (os.clock() - sinkAt) / SINK else 0
		if sunk >= 1 then
			sinkAt, born = nil, os.clock()
		end
		local from, nearest, nearestAt = Where.position(), math.huge, nil :: Vector3?
		for i, s in stones do
			local up = if sinkAt then 1 - sunk else Limbs.backOut((os.clock() - born - (i - 1) * APART) / RISE)
			s.flash = math.max(0, s.flash - dt * 3)
			local shake = if sinkAt then math.sin(t * 70 + i) * 0.12 else 0
			s.figure:pose(s.at * CFrame.new(shake, (up - 1) * DEPTH, 0), t, nil, 1 + s.flash * 0.18)
			s.beam.Enabled = up > 0.7
			if s.lit then
				s.beam.Width0 = 0.7 + math.sin(t * 8 + i) * 0.15 + s.flash
			end
			local distance = if from then (s.at.Position - from).Magnitude else math.huge
			if not s.lit and distance < nearest then
				nearest, nearestAt = distance, s.at.Position
			end
		end
		here:show(nearestAt ~= nil and not sinkAt)
		if nearestAt then
			here:move(nearestAt + Vector3.new(0, 6 + math.abs(math.sin(t * 5)) * 1.1, 0))
		end
		local left = if d.sealEnd > 0 then d.sealEnd - now else 0
		if left <= 0 then
			seconds = 0
			ring:set(1, CHAIN, 0.6)
			return
		end
		seconds = math.max(seconds, left) -- what the server gave: talents make it longer
		ring:set(left / seconds, if left < HURRY_SECONDS then HURRY else LIT, 0.1)
		if left < HURRY_SECONDS and math.ceil(left * 2) ~= tick then
			tick = math.ceil(left * 2)
			Audio.play("tick", { pitch = 1.5 - left * 0.1, volume = 0.7 })
		end
	end
	return {
		frame = frame,
		stop = function()
			ring:destroy()
			here:destroy()
			for _, s in stones do
				s.a:Destroy()
				s.b:Destroy()
				s.beam:Destroy()
				s.figure:destroy()
			end
			Creatures.feel(d.id, "")
		end,
	}
end
