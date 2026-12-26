--!strict
-- Tutorial guidance: one arrow to the current step's target. Hidden near it, while a panel is open, during a chase,
-- and for good once the tutorial is done.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Quests = require(ReplicatedStorage.Shared.Config.Quests)

local Client = script.Parent.Parent
local Arrow = require(Client.Fx.Arrow)
local Carry = require(Client.Controllers.CarryController)
local DropController = require(Client.Controllers.DropController)
local Route = require(Client.Fx.Route)
local Store = require(Client.Store)
local Tagged = require(Client.Fx.Tagged)
local UI = require(Client.UI) :: any
local Where = require(Client.Fx.Where)

local GuideController = { target = nil :: Vector3? }
local TICK = 0.3
local arrow = Arrow.new(Color3.fromRGB(126, 232, 96))

function GuideController.find(from: Vector3): Vector3?
	local quests = Store.get("quests")
	local step = quests and Quests.tutorial[quests.tutorial]
	if not step then
		return nil
	elseif step.target == "drop" then
		return DropController.nearest(from)
	elseif step.target == "level" then
		return Route.via(from, Route.pedestal(false))
	end
	local place = Where.piece(Where.myIsland(), if step.target == "collect" then "CollectPad" else "UpgradeBoard")
	return Route.via(from, place and Tagged.position(place) or nil)
end

function GuideController.start()
	local elapsed = 0
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < TICK then
			return
		end
		elapsed = 0
		local quests = Store.get("quests")
		if quests and not Quests.tutorial[quests.tutorial] then
			connection:Disconnect() -- finished: never comes back
			GuideController.target = nil
			arrow.destroy()
			return
		end
		local from = Where.position()
		local busy = UI.isOpen() or Carry.carrying or Carry.chasing ~= nil
		GuideController.target = if from and not busy then GuideController.find(from) else nil
		arrow.point(GuideController.target)
	end)
end

return GuideController
