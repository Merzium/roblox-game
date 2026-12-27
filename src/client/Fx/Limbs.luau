--!strict
-- The movement of one limb, from the text the models are built with: "sway,x,y,z,speed,amount,phase;bob,...".
-- Shared by entities (CreatureController) and by sculpted props and player looks (Fx/Figure).
export type Move = { kind: string, axis: Vector3, speed: number, amount: number, phase: number }

local Limbs = {}
local sin, floor = math.sin, math.floor
local parsed: { [string]: { Move } } = {}

function Limbs.parse(spec: string): { Move }
	local out = parsed[spec]
	if not out then
		out = {}
		for _, one in string.split(spec, ";") do
			local f = string.split(one, ",")
			local n = {}
			for i = 2, 7 do
				n[i - 1] = tonumber(f[i]) or 0
			end
			local axis = Vector3.new(n[1], n[2], n[3])
			if f[1] ~= "bob" and f[1] ~= "glitch" and f[1] ~= "blink" and axis.Magnitude > 0 then
				axis = axis.Unit
			end
			table.insert(out, { kind = f[1], axis = axis, speed = n[4], amount = n[5], phase = n[6] })
		end
		parsed[spec] = out
	end
	return out
end

function Limbs.backOut(t: number): number -- 0 -> 1 with overshoot
	local u = math.clamp(t, 0, 1) - 1
	return 1 + 2.7 * u ^ 3 + 1.7 * u ^ 2
end
local backOut = Limbs.backOut

function Limbs.noise(n: number): number -- repeatable, -1 .. 1
	local x = sin(n * 127.1) * 43758.5453
	return (x - floor(x)) * 2 - 1
end
local noise = Limbs.noise

-- In the space of the model; `scale` = its studs per stud of template. Movements that turn do it about the pivot.
-- Second result: how much the limb swells (beat).
function Limbs.frame(moves: { Move }, pivot: Vector3, scale: number, t: number, energy: number, yaw: number, pitch: number, blink: boolean): (CFrame, number)
	local turn, shift, breathe = CFrame.identity, Vector3.zero, 0
	for _, m in moves do
		local kind, amount = m.kind, m.amount
		if kind == "sway" then
			turn *= CFrame.fromAxisAngle(m.axis, sin(t * m.speed + m.phase) * amount * energy)
		elseif kind == "spin" then
			turn *= CFrame.fromAxisAngle(m.axis, t * m.speed)
		elseif kind == "gaze" then
			turn *= CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		elseif kind == "bob" then
			shift += m.axis * (sin(t * m.speed + m.phase) * amount * energy * scale)
		elseif kind == "tick" then
			local u = t * math.abs(m.speed) + m.phase
			turn *= CFrame.fromAxisAngle(m.axis, math.sign(m.speed) * amount * (floor(u) + backOut((u - floor(u)) * 4)))
		elseif kind == "beat" then -- two quick pulses, like a heart
			breathe = math.max(0, sin(t * m.speed)) ^ 6 * amount * 2 * energy
			turn *= CFrame.Angles(0, breathe, 0)
		elseif kind == "glitch" then
			local step = floor(t * m.speed * 3 + m.phase)
			if noise(step) > 0.45 then
				shift += m.axis * (noise(step + 0.5) * amount * energy * scale)
			end
		elseif kind == "blink" and blink then
			shift += m.axis * (amount * scale)
		end
	end
	return CFrame.new(pivot + shift) * turn * CFrame.new(-pivot), breathe
end

return Limbs
