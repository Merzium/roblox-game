--!strict
-- What to do next, shown in the world. Tutorial: a big arrow to the target of the current step. Later: a quiet dotted path to
-- the running job. Both step aside near the target, while a panel is open, with full hands, in a chase or in a race.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Quests = require(ReplicatedStorage.Shared.Config.Quests)
local Tasks = require(ReplicatedStorage.Shared.Config.Tasks)

local Client = script.Parent.Parent
local Anim = require(Client.Fx.Anim)
local Arrow = require(Client.Fx.Arrow)
local Carry = require(Client.Controllers.CarryController)
local DropController = require(Client.Controllers.DropController)
local Goals = require(Client.Fx.Goals)
local Path = require(Client.Fx.Path)
local Ring = require(Client.Fx.Ring)
local Store = require(Client.Store)
local UI = require(Client.UI) :: any
local Where = require(Client.Fx.Where)

local GuideController = { target = nil :: Vector3? }
local TICK = 0.3
local NEAR = 16 -- the path to a job ends this close to it
local CIRCLE_SEEN = 140 -- studs from which the circle around a memory is drawn
local FIRST_LOOK, WAIT = 60, 8 -- studs to the first entity; seconds to wait for it
local GREEN, HINT = Color3.fromRGB(126, 232, 96), Color3.fromRGB(255, 226, 160)
local me = Players.LocalPlayer
local arrow: any = nil
local path = Path.new(HINT)
local circle: { ring: Ring.Ring, at: Vector3 }?

-- Target and whether it belongs to the tutorial.
local function goal(from: Vector3): (Goals.Goal?, boolean)
	local quests, job = Store.get("quests"), Store.get("task")
	local step = quests and Quests.tutorial[quests.tutorial]
	if step then
		return Goals.find(step.target, from), true
	end
	local def = if quests and job then Tasks.byId[job.id] else nil
	return if def then Goals.find(def.target, from, def.id) else nil, false
end

local function ring(at: Vector3?, radius: number)
	if circle and circle.at ~= at then
		circle.ring:destroy()
		circle = nil
	end
	if at and not circle then
		circle = { ring = Ring.new(at, radius, HINT, 0.45), at = at }
	end
end

local function update()
	local from = Where.position()
	local busy = UI.isOpen() or Carry.carrying or Carry.chasing ~= nil or (me:GetAttribute("Trial") or "") ~= ""
	local found, tutorial = nil :: Goals.Goal?, false
	if from and not busy then
		found, tutorial = goal(from)
	end
	GuideController.target = if found then found.at else nil
	if tutorial and found then
		arrow = arrow or Arrow.new(GREEN)
		arrow.point(found.at)
	elseif arrow then
		local quests = Store.get("quests")
		arrow.point(nil)
		if quests and not Quests.tutorial[quests.tutorial] then -- finished: it never comes back
			arrow.destroy()
			arrow = nil
		end
	end
	local away = if found and from then (found.at - from).Magnitude else 0
	path.point(if found and not tutorial and away > (found.wide or NEAR) then found.at else nil)
	ring(if found and found.wide and away < CIRCLE_SEEN then found.at else nil, if found then found.wide or 0 else 0)
end

-- The first thing a newcomer sees is an entity a few steps ahead. Once, before they have moved.
local function firstLook()
	local waited = 0
	while waited < WAIT do
		waited += task.wait(0.25)
		local quests, root = Store.get("quests"), Where.root()
		if quests and quests.tutorial ~= 1 then
			return
		end
		local at = if quests and root then DropController.nearest(root.Position) else nil
		local camera, character = workspace.CurrentCamera, me.Character
		if at and root and camera and character and (at - root.Position).Magnitude < FIRST_LOOK then
			local way = (at - root.Position) * Vector3.new(1, 0, 1)
			if way.Magnitude > 2 and camera.CameraType ~= Enum.CameraType.Scriptable then
				character:PivotTo(CFrame.lookAt(root.Position, root.Position + way))
				local eye = root.Position - way.Unit * 13 + Vector3.new(0, 6, 0)
				camera.CFrame = CFrame.lookAt(eye, at + Vector3.new(0, 2, 0)) -- the camera scripts go on from here
			end
			return
		end
	end
end

function GuideController.start()
	Anim.every(TICK, update)
	task.spawn(firstLook)
end

return GuideController
