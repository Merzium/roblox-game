--!strict
-- Watching: an eye floats over it. Closed, the ring on the ground is green and runs out: walk. Amber, about to open: stop. Open,
-- the ground it sees turns red: do not move. The colours are those of a traffic light on purpose.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tempers = require(ReplicatedStorage.Shared.Config.Tempers)

local Fx = script.Parent.Parent
local Audio = require(Fx.Parent.Controllers.AudioController)
local Creatures = require(Fx.Parent.Controllers.CreatureController) :: any
local Emit = require(Fx.Emit)
local Figure = require(Fx.Figure)
local Ground = require(Fx.Ground)
local Ring = require(Fx.Ring)
local Where = require(Fx.Where)

local rules = Tempers.watching
local GO, SOON, STOP = Color3.fromRGB(126, 232, 96), Color3.fromRGB(255, 190, 60), Color3.fromRGB(255, 62, 78)
local WARNING, HEAR = 0.5, 45 -- seconds before it opens; studs
local LID = math.rad(62) -- how far each lid turns between closed and wide open

return function(d: any)
	local center = d.position
	local ring = Ring.new(center, rules.sees, GO, 0.15)
	local eye = Figure.new("WatchEye", 1.3)
	local open, was = 0, ""
	-- what it sees: a faint red floor, only while it looks
	local floor = Instance.new("Part")
	floor.Name, floor.Shape, floor.Anchored = "EyeFloor", Enum.PartType.Cylinder, true
	floor.CanCollide, floor.CanQuery, floor.CanTouch, floor.CastShadow = false, false, false, false
	floor.Material, floor.Color, floor.Transparency = Enum.Material.Neon, STOP, 1
	floor.Size = Vector3.new(0.1, rules.sees * 2, rules.sees * 2)
	floor.CFrame = CFrame.new(Ground.snap(center) + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
	floor.Parent = Emit.root()
	local look = CFrame.new(center)
	local lids: { [string]: CFrame } = {}
	Creatures.feel(d.id, "calm")

	local function frame(now: number, t: number, dt: number)
		local looking, left = Tempers.looking(now, d.phase, d.tier)
		local shut = rules.cycle - rules.open[d.tier]
		local state = if looking then "open" elseif left < WARNING then "soon" else "shut"
		local from = Where.position()
		local near = from ~= nil and (from - center).Magnitude < HEAR
		if state ~= was then
			if near and state == "soon" then
				Audio.play("warn")
			elseif near and state == "open" then
				Audio.play("eye", { at = center })
				Emit.play("eyeOpen", look, { color = STOP })
			end
			was = state
		end
		-- twitches first, snaps open, falls shut softly
		local want = if state == "open" then 1 elseif state == "soon" then 0.12 + 0.1 * math.sin(t * 40) else 0
		open += (want - open) * math.min(1, dt * (if want > open then 22 else 9))
		lids.LidUp, lids.LidLow = CFrame.Angles(LID * open, 0, 0), CFrame.Angles(-LID * open, 0, 0)
		local at = center + Vector3.new(0, Creatures.height(d.id) + 4.4 + math.sin(t * 1.6) * 0.35, 0)
		local goal = if from and (from - at).Magnitude > 1 then CFrame.lookAt(at, from) else CFrame.new(at)
		look = look.Rotation:Lerp(goal.Rotation, math.min(1, dt * (if looking then 12 else 2))) + at
		eye:pose(look, t, lids, if looking then 1.12 else 1)
		local color = if state == "open" then STOP elseif state == "soon" then SOON else GO
		eye:glow(color)
		ring:set(if looking then 1 else left / shut, color, if looking then 0 else 0.15)
		floor.Transparency = if looking then 0.86 + 0.03 * math.sin(t * 9) else 1
	end
	return {
		frame = frame,
		stop = function()
			ring:destroy()
			eye:destroy()
			floor:Destroy()
			Creatures.feel(d.id, "")
		end,
	}
end
